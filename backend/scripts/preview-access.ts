// Guards the private web preview (sidequest-preview, wrangler.preview.toml).
// The preview is only deployed to a dedicated hostname that Cloudflare Access
// already protects. This file checks that, and writes the deploy config.
// Pure functions are exported for tests; the CLI at the bottom does the network
// and file work. It never prints a token, an account id or a response body.
//
// Usage (from backend/):
//   node scripts/preview-access.ts check [path ...]   default paths: / and /v1/health
//   node scripts/preview-access.ts render              writes wrangler.preview.generated.toml
// Both read PREVIEW_HOSTNAME and ACCESS_TEAM_DOMAIN from the environment.

export const HOST_PLACEHOLDER = 'PREVIEW_HOSTNAME';
export const GENERATED_CONFIG = 'wrangler.preview.generated.toml';
export const DEFAULT_PATHS = ['/', '/v1/health'] as const;

// Hostnames that are public by design. The preview must never be served there.
const PUBLIC_SUFFIXES = ['workers.dev', 'pages.dev', 'cloudflareaccess.com'];

const HOSTNAME = /^(?=.{1,253}$)(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$/;
const TEAM = /^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.cloudflareaccess\.com$/;

export type PreviewConfig = { host: string; team: string };

/** Checks the two preview settings. Returns the problems; empty means ready. Never echoes a secret. */
export function validateConfig(env: Record<string, string | undefined>): { config: PreviewConfig | null; problems: string[] } {
  const problems: string[] = [];
  const host = env.PREVIEW_HOSTNAME?.trim().toLowerCase() ?? '';
  const team = env.ACCESS_TEAM_DOMAIN?.trim().toLowerCase() ?? '';
  if (!host) {
    problems.push('PREVIEW_HOSTNAME is not set. Set it to the Access-protected preview hostname (see docs/setup/PREVIEW.md).');
  } else if (!HOSTNAME.test(host)) {
    problems.push('PREVIEW_HOSTNAME must be a plain hostname like preview.example.com, with no https:// or path.');
  } else if (PUBLIC_SUFFIXES.some((s) => host === s || host.endsWith(`.${s}`))) {
    problems.push('PREVIEW_HOSTNAME must be your own domain, not a workers.dev, pages.dev or cloudflareaccess.com address.');
  }
  if (!team) {
    problems.push('ACCESS_TEAM_DOMAIN is not set. Set it to your Zero Trust team domain, like myteam.cloudflareaccess.com.');
  } else if (!TEAM.test(team)) {
    problems.push('ACCESS_TEAM_DOMAIN must look like myteam.cloudflareaccess.com.');
  }
  return { config: problems.length === 0 ? { host, team } : null, problems };
}

/** What one unauthenticated request got back. */
export type Probe = { status: number; location: string | null } | { error: 'timeout' | 'network' };

export type Verdict = { protected: boolean; retry: boolean; reason: string };

/**
 * Only one answer counts as protected: a redirect to the Access login page of
 * our own team for this exact hostname. Everything else fails closed.
 */
export function classify(probe: Probe, config: PreviewConfig): Verdict {
  if ('error' in probe) {
    return { protected: false, retry: true, reason: probe.error === 'timeout' ? 'no answer in time (timeout)' : 'could not connect' };
  }
  const { status, location } = probe;
  if ([301, 302, 303, 307, 308].includes(status)) {
    if (!location) return { protected: false, retry: false, reason: `HTTP ${status} redirect with no address` };
    let target: URL;
    try {
      target = new URL(location);
    } catch {
      return { protected: false, retry: false, reason: `HTTP ${status} redirect to an address that is not absolute` };
    }
    if (target.protocol !== 'https:' || target.hostname !== config.team) {
      return { protected: false, retry: false, reason: `HTTP ${status} redirect to ${target.hostname || 'an unknown host'}, not to the Access team ${config.team}` };
    }
    const path = target.pathname.replace(/\/+$/, '');
    if (path !== `/cdn-cgi/access/login/${config.host}`) {
      return { protected: false, retry: false, reason: `HTTP ${status} redirect to ${config.team}, but not to the login page for ${config.host}` };
    }
    return { protected: true, retry: false, reason: `HTTP ${status} redirect to the Access login of ${config.team}` };
  }
  if (status === 200) return { protected: false, retry: false, reason: 'HTTP 200: the hostname is open to everyone' };
  if (status === 401 || status === 403) {
    return { protected: false, retry: false, reason: `HTTP ${status} without an Access login redirect, so Access cannot be confirmed` };
  }
  if (status === 404) return { protected: false, retry: false, reason: 'HTTP 404: the hostname is not set up behind Access' };
  if (status >= 500) return { protected: false, retry: true, reason: `HTTP ${status}: server error` };
  return { protected: false, retry: false, reason: `HTTP ${status}: unexpected answer` };
}

export type Fetch = (input: string, init: RequestInit) => Promise<Response>;

/** One request with no cookies, no token and no redirect following. */
export async function probe(url: string, fetchFn: Fetch, timeoutMs = 15000): Promise<Probe> {
  try {
    const response = await fetchFn(url, {
      method: 'GET',
      redirect: 'manual',
      headers: { accept: 'text/html', 'user-agent': 'sidequest-preview-access-check' },
      signal: AbortSignal.timeout(timeoutMs),
    });
    await response.body?.cancel();
    return { status: response.status, location: response.headers.get('location') };
  } catch (error) {
    const name = (error as { name?: string } | null)?.name;
    return { error: name === 'TimeoutError' || name === 'AbortError' ? 'timeout' : 'network' };
  }
}

export type PathResult = { path: string; verdict: Verdict };

/** Checks each path. Timeouts and 5xx get a few tries, then fail. */
export async function checkPaths(
  config: PreviewConfig,
  paths: readonly string[],
  fetchFn: Fetch,
  options: { attempts?: number; waitMs?: number; timeoutMs?: number } = {},
): Promise<PathResult[]> {
  const attempts = options.attempts ?? 3;
  const waitMs = options.waitMs ?? 5000;
  const results: PathResult[] = [];
  for (const path of paths) {
    const url = `https://${config.host}${path.startsWith('/') ? path : `/${path}`}`;
    let verdict = classify({ error: 'network' }, config);
    for (let attempt = 1; attempt <= attempts; attempt++) {
      verdict = classify(await probe(url, fetchFn, options.timeoutMs), config);
      if (!verdict.retry || attempt === attempts) break;
      await new Promise((resolve) => setTimeout(resolve, waitMs));
    }
    results.push({ path, verdict });
  }
  return results;
}

/** Puts the hostname into the route. Fails if the placeholder route is missing. */
export function renderConfig(toml: string, host: string): string {
  const placeholder = `"${HOST_PLACEHOLDER}/*"`;
  const count = toml.split(placeholder).length - 1;
  if (count !== 1) throw new Error(`wrangler.preview.toml must have exactly one ${placeholder} route.`);
  return toml.replace(placeholder, `"${host}/*"`);
}

async function main(argv: string[]): Promise<number> {
  const [command, ...rest] = argv;
  const { config, problems } = validateConfig(process.env);
  if (!config) {
    for (const p of problems) console.error(`::error::${p}`);
    return 1;
  }
  if (command === 'check') {
    const paths = rest.length > 0 ? rest : [...DEFAULT_PATHS];
    const results = await checkPaths(config, paths, fetch);
    for (const { path, verdict } of results) {
      console.log(`${verdict.protected ? 'protected' : 'NOT PROTECTED'}  https://${config.host}${path}  ${verdict.reason}`);
    }
    const failed = results.filter((r) => !r.verdict.protected);
    if (failed.length > 0) {
      console.error(`::error::Cloudflare Access did not answer with its login redirect for ${failed.map((r) => r.path).join(', ')}.`);
      return 1;
    }
    return 0;
  }
  if (command === 'render') {
    const { readFileSync, writeFileSync } = await import('node:fs');
    writeFileSync(GENERATED_CONFIG, renderConfig(readFileSync('wrangler.preview.toml', 'utf8'), config.host));
    console.log(`Wrote ${GENERATED_CONFIG} for https://${config.host} (git-ignored).`);
    return 0;
  }
  console.error('Usage: preview-access.ts <check [path ...]|render>');
  return 2;
}

if (process.argv[1]?.endsWith('preview-access.ts')) {
  process.exitCode = await main(process.argv.slice(2));
}
