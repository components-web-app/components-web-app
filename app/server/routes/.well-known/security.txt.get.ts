// RFC 9116 (#250): a 404 until a site sets NUXT_SECURITY_TXT_CONTACT; Expires is always 180 days ahead.
export default defineEventHandler((event) => {
  const { contact, policy, preferredLanguages } = useRuntimeConfig(event).securityTxt as Record<string, string>
  const contacts = contact.split(/[\s,]+/).filter(Boolean).map(c => (/^[a-z]+:/i.test(c) ? c : `mailto:${c}`))
  if (!contacts.length) {
    throw createError({ statusCode: 404 })
  }
  const url = getRequestURL(event, { xForwardedHost: true, xForwardedProto: true })
  const expires = new Date(Date.now() + 180 * 24 * 3600 * 1000).toISOString().replace(/\.\d{3}Z$/, 'Z')
  const lines = [
    ...contacts.map(c => `Contact: ${c}`),
    `Expires: ${expires}`,
    ...(policy ? [`Policy: ${policy}`] : []),
    ...(preferredLanguages ? [`Preferred-Languages: ${preferredLanguages}`] : []),
    `Canonical: ${url.origin}/.well-known/security.txt`,
  ]
  setResponseHeaders(event, { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'public, max-age=86400' })
  return `${lines.join('\n')}\n`
})
