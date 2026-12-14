// Opt-in anonymous usage stats: one POST per run, fixed choices only, nothing stored on the machine.
// The payload is documented on cwa.rocks ("Usage statistics"): change both together.

export const USAGE_URL = 'https://cwa.rocks/api/usage'

export type FailedStep = 'download' | 'configure' | 'install-deps' | 'start'

export interface UsageOptions {
  ci: string
  deploy: string
  content: string
  template: 'release' | 'ref' | 'local'
  start: boolean
  installDeps: boolean
  // Only these values: a private theme's name or a folder is never sent.
  theme?: 'none' | 'essentials' | 'cheese-shop' | 'playground' | 'other'
  components?: '0' | '1' | '2-3' | '4+'
}

export interface UsagePayload {
  v: 1
  event: 'create'
  cli: string
  node: string
  os: string
  arch: string
  dockerMemory: '<3' | '3-4' | '4-8' | '8+' | 'unknown'
  options: UsageOptions
  ok: boolean
  failedStep: FailedStep | null
  seconds: number
}

// Whether the question may be asked at all: never under CI, without a terminal, or when tracking is refused.
export function canAsk(noTelemetry: boolean, yes: boolean, env: NodeJS.ProcessEnv = process.env): boolean {
  const doNotTrack = env.DO_NOT_TRACK !== undefined && env.DO_NOT_TRACK !== '' && env.DO_NOT_TRACK !== '0'
  return !noTelemetry && !yes && !doNotTrack && !env.CI && process.stdin.isTTY === true && process.stdout.isTTY === true
}

// Docker Desktop reports a little under the VM's allocation, so each band's edge allows for it.
export function dockerMemoryBand(bytes: number | null): UsagePayload['dockerMemory'] {
  if (bytes === null || !(bytes > 0)) return 'unknown'
  const gib = bytes / 1024 ** 3
  if (gib < 2.8) return '<3'
  if (gib < 3.8) return '3-4'
  if (gib < 7.6) return '4-8'
  return '8+'
}

// Sends the payload within 3 seconds; every error is ignored. True when the endpoint accepted it.
export async function sendUsage(payload: UsagePayload): Promise<boolean> {
  try {
    const res = await fetch(USAGE_URL, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(payload),
      signal: AbortSignal.timeout(3000),
    })
    return res.ok
  } catch {
    return false
  }
}

const THEMES = ['essentials', 'cheese-shop', 'playground'] as const

/** The theme as the stats send it: none, a theme of the themes repository, or other. */
export function themeBand(theme: string | null): NonNullable<UsageOptions['theme']> {
  if (!theme) return 'none'
  return (THEMES as readonly string[]).includes(theme) ? (theme as NonNullable<UsageOptions['theme']>) : 'other'
}

/** How many components cwa adds beyond the theme's own, as a band. */
export function componentsBand(count: number): NonNullable<UsageOptions['components']> {
  return count === 0 ? '0' : count === 1 ? '1' : count <= 3 ? '2-3' : '4+'
}
