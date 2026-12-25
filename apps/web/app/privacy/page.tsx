import type { Metadata } from "next"
import Link from "next/link"
import { APP_NAME, CONTACT_EMAIL } from "@/lib/brand"

export const metadata: Metadata = { title: "Privacy policy" }

// Keep this in step with what the apps actually store: the tables in
// supabase/migrations and the Health access in apps/ios (StepSync).
const UPDATED = "December 25, 2026"

function Section({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <section className="flex flex-col gap-3">
      <h2 className="text-xl font-semibold">{title}</h2>
      {children}
    </section>
  )
}

export default function PrivacyPage() {
  return (
    <main className="mx-auto flex max-w-2xl flex-col gap-8 px-6 py-16 leading-relaxed">
      <div className="flex flex-col gap-1">
        <Link href="/" className="text-muted-foreground text-sm underline underline-offset-4">
          {APP_NAME}
        </Link>
        <h1 className="text-4xl font-semibold">Privacy policy</h1>
        <p className="text-muted-foreground text-sm">Last updated {UPDATED}</p>
      </div>

      <p>
        {APP_NAME} is a step competition for groups of friends. It has no ads, does not sell your information, and does
        not track you across other apps or websites.
      </p>

      <Section title="What we store">
        <ul className="list-disc space-y-2 pl-5">
          <li>
            <strong>Your account:</strong> the email address you sign in with, or the identifier Apple gives us when you
            use Sign in with Apple, plus your display name and time zone.
          </li>
          <li>
            <strong>Your steps:</strong> one total per day. On iPhone, with your permission, the app reads step counts
            from Apple Health and uploads the daily total for the last 14 days. It reads nothing else from Apple Health
            and writes nothing to it. On the website you can type a total in yourself.
          </li>
          <li>
            <strong>Your groups:</strong> the groups you create or join, and requests to rejoin a group.
          </li>
          <li>
            <strong>Your Slack member ID,</strong> only if you add it so that Slack posts can tag you.
          </li>
        </ul>
      </Section>

      <Section title="Who can see it">
        <ul className="list-disc space-y-2 pl-5">
          <li>People in a group with you see your display name, picture and daily step totals.</li>
          <li>
            If a group’s owner connects Slack, the weekly results, with names and step totals, are posted to the Slack
            channel the owner chose.
          </li>
          <li>
            If a group’s owner removes you, that owner can still see your display name and picture in the group’s list of
            removed members.
          </li>
          <li>Nobody else. Step data is never used for advertising or shared with data brokers.</li>
        </ul>
      </Section>

      <Section title="Where it lives">
        <p>
          Accounts and data are stored with Supabase, which also sends the sign-in emails. The website is hosted by
          Vercel. They process the data only to run {APP_NAME}.
        </p>
      </Section>

      <Section title="Deleting your data">
        <p>
          You can delete your account at any time: in the iPhone app under You, or on the website under{" "}
          <Link href="/account" className="underline underline-offset-4">
            Account
          </Link>
          . That removes your profile, your step totals and your group memberships. Messages already posted to Slack
          stay in Slack. To stop sharing steps without deleting your account, turn off access in the iPhone’s Settings
          under Health, Data Access &amp; Devices.
        </p>
      </Section>

      {CONTACT_EMAIL ? (
        <Section title="Questions">
          <p>
            Write to{" "}
            <a href={`mailto:${CONTACT_EMAIL}`} className="underline underline-offset-4">
              {CONTACT_EMAIL}
            </a>
            .
          </p>
        </Section>
      ) : null}
    </main>
  )
}
