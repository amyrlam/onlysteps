"use client"

import { useActionState } from "react"
import { Button } from "@onlysteps/ui/components/button"
import {
  Dialog,
  DialogClose,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@onlysteps/ui/components/dialog"
import { deleteAccount } from "../../actions"

export function DeleteAccountDialog({ userId }: { userId: string }) {
  const [state, action, pending] = useActionState(deleteAccount, undefined)

  return (
    <Dialog>
      <DialogTrigger render={<Button variant="destructive" />}>Delete account</DialogTrigger>
      <DialogContent>
        <form action={action} className="flex flex-col gap-4">
          <input type="hidden" name="userId" value={userId} />
          <DialogHeader>
            <DialogTitle>Delete your account?</DialogTitle>
            <DialogDescription>Your profile, steps and group memberships are removed for good.</DialogDescription>
          </DialogHeader>
          {state?.error ? <p className="text-destructive text-sm">{state.error}</p> : null}
          <DialogFooter>
            <DialogClose render={<Button variant="outline" type="button" />}>Cancel</DialogClose>
            <Button variant="destructive" type="submit" disabled={pending}>
              {pending ? "Deleting…" : "Delete account"}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  )
}
