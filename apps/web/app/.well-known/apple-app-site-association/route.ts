// iOS fetches this file to check that the app may open this site's invite
// links (https://<host>/join/<code>). The host must match WEB_HOST in
// apps/ios/Config/Base.xcconfig, and Apple caches the answer for a day or so.

export function GET() {
  const appIDs = (process.env.APPLE_APP_IDS ?? "")
    .split(",")
    .map((id) => id.trim())
    .filter(Boolean)
  if (appIDs.length === 0) return new Response("Not found", { status: 404 })

  return Response.json({
    applinks: {
      details: [{ appIDs, components: [{ "/": "/join/*", comment: "Group invite links" }] }],
    },
  })
}
