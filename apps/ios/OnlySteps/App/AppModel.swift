import Foundation
import Observation
import Supabase

enum AppTab: Hashable {
    case groups, you
}

/// App-wide state: who is signed in, their profile, and navigation that can
/// be triggered from outside (invite links).
@MainActor
@Observable
final class AppModel {
    enum AuthState: Equatable {
        case loading
        case signedOut
        case signedIn(UUID)
    }

    private(set) var authState: AuthState = .loading
    private(set) var profile: Profile?
    var signInError: String?
    var selectedTab: AppTab = .groups
    /// Set when an invite link is opened; the Groups screen consumes it.
    var pendingInviteCode: String?

    /// The link in the sign-in email comes back to the app at this address.
    static let authCallbackURL = URL(string: "onlysteps://auth-callback")!

    private var preparedUserID: UUID?
    private static let profileColumns = "id, display_name, avatar_url, time_zone"

    var userID: UUID? {
        if case .signedIn(let id) = authState { id } else { nil }
    }

    /// Follows the Supabase session for the life of the app.
    func observeAuth() async {
        for await change in supabase.auth.authStateChanges {
            if let session = change.session {
                authState = .signedIn(session.user.id)
                prepare(for: session.user.id)
            } else {
                authState = .signedOut
                profile = nil
                preparedUserID = nil
            }
        }
    }

    func signInWithApple(idToken: String, nonce: String, fullName: PersonNameComponents?) async {
        signInError = nil
        do {
            let session = try await supabase.auth.signInWithIdToken(
                credentials: OpenIDConnectCredentials(provider: .apple, idToken: idToken, nonce: nonce)
            )
            // Apple only shares the name on the very first sign-in.
            let name = [fullName?.givenName, fullName?.familyName]
                .compactMap { $0 }
                .joined(separator: " ")
                .trimmingCharacters(in: .whitespaces)
            if !name.isEmpty {
                await updateProfile(userID: session.user.id, ProfileUpdate(displayName: String(name.prefix(40))))
                // prepare(for:) loads the profile concurrently and may have read
                // the row before this write; reload so the new name sticks.
                await loadProfile(userID: session.user.id)
            }
        } catch {
            signInError = error.localizedDescription
        }
    }

    /// Emails a sign-in link that opens the app (and a one-time code, if the
    /// Supabase email template includes one). Returns false and sets
    /// `signInError` if the email could not be sent.
    func sendSignInCode(to email: String) async -> Bool {
        signInError = nil
        do {
            try await supabase.auth.signInWithOTP(email: email, redirectTo: Self.authCallbackURL)
            return true
        } catch {
            signInError = error.localizedDescription
            return false
        }
    }

    func signIn(email: String, code: String) async {
        signInError = nil
        do {
            _ = try await supabase.auth.verifyOTP(email: email, token: code, type: .email)
        } catch {
            signInError = error.localizedDescription
        }
    }

    func signOut() async {
        do {
            try await supabase.auth.signOut()
        } catch {
            signInError = error.localizedDescription
        }
    }

    /// Deletes the account and everything stored for it, then signs out.
    /// Returns a message to show if it failed.
    func deleteAccount() async -> String? {
        do {
            try await Self.callDeleteAccount()
        } catch {
            return error.localizedDescription
        }
        // The account is gone, so only this phone's session is left to clear.
        try? await supabase.auth.signOut(scope: .local)
        return nil
    }

    /// Runs off the main actor: the SDK's response type isn't Sendable, so it
    /// must not cross back into actor isolation.
    private nonisolated static func callDeleteAccount() async throws {
        _ = try await supabase.rpc("delete_account").execute()
    }

    func handle(url: URL) {
        if url.scheme == Self.authCallbackURL.scheme, url.host() == Self.authCallbackURL.host() {
            // The link in the sign-in email was tapped.
            Task {
                do {
                    _ = try await supabase.auth.session(from: url)
                } catch {
                    signInError = error.localizedDescription
                }
            }
            return
        }
        guard let code = InviteLink.code(from: url) else { return }
        pendingInviteCode = code
        selectedTab = .groups
    }

    func syncStepsIfSignedIn() {
        guard userID != nil else { return }
        Task { await StepSync.shared.syncRecentDays() }
    }

    // MARK: - Private

    /// One-time work after sign-in: load the profile, record the time zone,
    /// and start step syncing.
    private func prepare(for userID: UUID) {
        guard preparedUserID != userID else { return }
        preparedUserID = userID
        Task {
            await loadProfile(userID: userID)
            let zone = TimeZone.current.identifier
            if profile?.timeZone != zone {
                await updateProfile(userID: userID, ProfileUpdate(timeZone: zone))
            }
            await StepSync.shared.activate()
        }
    }

    private func loadProfile(userID: UUID) async {
        do {
            let loaded: Profile = try await supabase
                .from("profiles")
                .select(Self.profileColumns)
                .eq("id", value: userID.uuidString)
                .single()
                .fetchValue()
            profile = loaded
        } catch {
            print("Loading profile failed: \(error)")
        }
    }

    private func updateProfile(userID: UUID, _ update: ProfileUpdate) async {
        do {
            let updated: Profile = try await supabase
                .from("profiles")
                .update(update)
                .eq("id", value: userID.uuidString)
                .select(Self.profileColumns)
                .single()
                .fetchValue()
            profile = updated
        } catch {
            print("Updating profile failed: \(error)")
        }
    }
}
