// Version order for the `cwa` checks: 2.0.0-alpha.70 < 2.0.0-beta.1 < 2.0.0-rc.1 < 2.0.0. Ranges and a leading v are ignored.
const PRE_RELEASES = ['alpha', 'beta', 'rc']

function parse(text) {
  const match = String(text).match(/(\d+)(?:\.(\d+))?(?:\.(\d+))?(?:-([a-z]+)\.?(\d+)?)?/i)
  if (!match) return { release: [0, 0, 0], pre: null }
  const [, major, minor = '0', patch = '0', label, number = '0'] = match
  return {
    release: [major, minor, patch].map(Number),
    // An unknown label ranks below alpha, as the earliest pre-release.
    pre: label ? [PRE_RELEASES.indexOf(label.toLowerCase()), Number(number)] : null,
  }
}

// A spec that names no version (latest, next, *, a file:, link: or git source) can't be compared, so no check stops it.
const NOT_A_VERSION = /^\s*(?:[a-z][a-z+]*:|[^\d]*$)/i

/** Whether `version` is older than `than`. False when `version` names no version, such as `latest` or `file:../x-1.0.0.tgz`. */
export function isOlder(version, than) {
  if (NOT_A_VERSION.test(String(version))) return false
  const [have, need] = [parse(version), parse(than)]
  for (let i = 0; i < 3; i++) {
    if (have.release[i] !== need.release[i]) return have.release[i] < need.release[i]
  }
  if (!have.pre || !need.pre) return !!have.pre && !need.pre
  return have.pre[0] !== need.pre[0] ? have.pre[0] < need.pre[0] : have.pre[1] < need.pre[1]
}

/** The version pnpm-lock.yaml resolved for one of the project's own dependencies, e.g. 2.0.0-beta.1. Undefined when the lock doesn't have it or it isn't a registry version (a link or a tarball). */
export function lockedVersion(lockText, name) {
  const lines = lockText.split('\n')
  const start = lines.findIndex(line => line.trimEnd() === `      '${name}':` || line.trimEnd() === `      ${name}:`)
  if (start === -1) return undefined
  for (const line of lines.slice(start + 1, start + 4)) {
    const version = line.match(/^ {8}version: '?(\d[^\s('"]*)/)?.[1]
    if (version) return version
  }
  return undefined
}
