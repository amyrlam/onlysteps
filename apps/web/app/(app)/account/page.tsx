import type { Metadata } from "next"
import Link from "next/link"
import { redirect } from "next/navigation"
import { getUser } from "@/lib/supabase/server"
import { DeleteAccountDialog } from "./delete-account-dialog"

export const metadata: Metadata = { title: "Account" }

export default async function AccountPage() {
  const { user } = await getUser()
  if (!user) redirect("/login")

  return (
    <div className="flex flex-col gap-8">
      <div className="flex flex-col gap-1">
        <h1 className="text-2xl font-semibold">Account</h1>
        {user.email ? <p className="text-muted-foreground text-sm">Signed in as {user.email}</p> : null}
      </div>
      <section className="flex flex-col items-start gap-3">
        <h2 className="text-lg font-semibold">Delete account</h2>
        <p className="text-muted-foreground max-w-prose text-sm">
          This removes your profile, your step totals and your place in every group. A group you own passes to the member
          who joined first, or is deleted if you are the only one in it. It can’t be undone.
        </p>
        <DeleteAccountDialog userId={user.id} />
      </section>
      <Link href="/privacy" className="text-muted-foreground text-sm underline underline-offset-4">
        Privacy policy
      </Link>
    </div>
  )
}
