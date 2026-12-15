// Guards the private web preview (sidequest-preview, wrangler.preview.toml).
// The preview is deployed only to its staging hostname, which is already an
// exact Workers Custom Domain that Cloudflare Access protects. This file checks
// that Access answers there, and that the Wrangler config targets only that
// hostname. Pure functions are exported for tests; the CLI at the bottom does
// the network and file work. It never prints a token, an account id or a
// response body.
//
// Usage (from backend/):
//   node scripts/preview-access.ts check [path ...]   default paths: / and /v1/health
//   node scripts/preview-access.ts target              checks wrangler.preview.toml
// PREVIEW_HOSTNAME and ACCESS_TEAM_DOMAIN may override the checked-in staging
// values below; the target check refuses a hostname the config does not deploy to.

/** Checked-in staging preview settings. Not secrets: they appear in every run summary. */
export const STAGING_PREVIEW = {
  host: 'sidequest-preview.lucasgomes.dev',
  team: 'lucasggomees.cloudflareaccess.com',
} as const;
export const PREVIEW_CONFIG = 'wrangler.preview.toml';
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
    problems.push('PREVIEW_HOSTNAME is not set. Set it to the Access-protected preview hostname.');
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

/**
 * Checks that the Wrangler config can deploy only the preview Worker, only to
 * the exact Custom Domain `host`, with the staging API as its only binding and
 * no public address. Returns the problems; empty means safe to deploy.
 */
export function checkTarget(toml: string, host: string): string[] {
  const settings = toml
    .split('\n')
    .filter((line) => !line.trim().startsWith('#'))
    .join('\n');
  const problems: string[] = [];
  const need = (ok: boolean, problem: string) => {
    if (!ok) problems.push(problem);
  };
  need(/^name = "sidequest-preview"$/m.test(settings), 'the Worker name must be sidequest-preview');
  need(/^workers_dev = false$/m.test(settings), 'workers_dev must be false');
  need(/^preview_urls = false$/m.test(settings), 'preview_urls must be false');
  need(!/^\s*\[+\s*env\b/m.test(settings) && !/^\s*env\s*=/m.test(settings), 'there must be no [env.*] sections');
  need(!/^\s*(route|zone_id|zone_name)\s*=/m.test(settings), 'there must be no single route, zone_id or zone_name');
  const routes = /^routes = \[\n([\s\S]*?)\n\]$/m.exec(settings);
  const entries = routes ? routes[1]!.split('\n').map((l) => l.trim()).filter(Boolean) : [];
  need(
    entries.length === 1 && entries[0] === `{ pattern = "${host}", custom_domain = true }`,
    `routes must be exactly one Custom Domain: { pattern = "${host}", custom_domain = true }`,
  );
  need((settings.match(/pattern\s*=/g) ?? []).length === 1, 'there must be exactly one route pattern');
  need(!/\*/.test(settings.replace('run_worker_first = ["/v1/*"]', '')), 'there must be no wildcard other than run_worker_first');
  const services = [...settings.matchAll(/service = "([^"]+)"/g)].map((m) => m[1]);
  need(services.length === 1 && services[0] === 'sidequest-api-staging', 'the only service binding must be sidequest-api-staging');
  need(!/kv_namespaces|d1_databases|r2_buckets|\bvars\b|secrets/.test(settings), 'there must be no KV, D1, R2, vars or secrets');
  return problems;
}

async function main(argv: string[]): Promise<number> {
  const [command, ...rest] = argv;
  const { config, problems } = validateConfig({
    PREVIEW_HOSTNAME: process.env.PREVIEW_HOSTNAME || STAGING_PREVIEW.host,
    ACCESS_TEAM_DOMAIN: process.env.ACCESS_TEAM_DOMAIN || STAGING_PREVIEW.team,
  });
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
  if (command === 'target') {
    const { readFileSync } = await import('node:fs');
    const targetProblems = checkTarget(readFileSync(PREVIEW_CONFIG, 'utf8'), config.host);
    if (targetProblems.length > 0) {
      for (const p of targetProblems) console.error(`::error::${PREVIEW_CONFIG}: ${p}.`);
      return 1;
    }
    console.log(`${PREVIEW_CONFIG} deploys sidequest-preview only to the Custom Domain https://${config.host}, with the staging API only.`);
    return 0;
  }
  console.error('Usage: preview-access.ts <check [path ...]|target>');
  return 2;
}

if (process.argv[1]?.endsWith('preview-access.ts')) {
  process.exitCode = await main(process.argv.slice(2));
}
