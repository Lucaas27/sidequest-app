// Builds the deploy config for one environment without storing any account id in Git.
// wrangler.toml holds placeholder KV ids; this swaps in the real one from the environment.
// Pure functions are exported for tests; the CLI at the bottom does the file work.
// Usage: node scripts/deploy-config.ts <staging|production> [--check]
export const TARGETS = ['staging', 'production'] as const;
export type Target = (typeof TARGETS)[number];

export const PLACEHOLDERS: Record<Target, string> = {
  staging: 'KV_NAMESPACE_ID_STAGING',
  production: 'KV_NAMESPACE_ID_PRODUCTION',
};

export const PROVIDER_SECRETS = ['GEOAPIFY_API_KEY', 'VIATOR_API_KEY', 'TICKETMASTER_API_KEY', 'SKIDDLE_API_KEY'] as const;

// A Cloudflare KV namespace id is 32 lowercase hex characters.
const KV_ID = /^[0-9a-f]{32}$/;

export function isTarget(value: string | undefined): value is Target {
  return (TARGETS as readonly string[]).includes(value ?? '');
}

/** Returns the list of problems; empty means ready. Never echoes a value. */
export function validate(target: Target, env: Record<string, string | undefined>): string[] {
  const problems: string[] = [];
  for (const name of ['CLOUDFLARE_API_TOKEN', 'CLOUDFLARE_ACCOUNT_ID']) {
    if (!env[name]) problems.push(`${name} is not set.`);
  }
  const kvName = PLACEHOLDERS[target];
  const kv = env[kvName];
  if (!kv) problems.push(`${kvName} is not set. Create the KV namespace and save its id (see backend/README.md).`);
  else if (!KV_ID.test(kv)) problems.push(`${kvName} is not a 32-character hex namespace id.`);
  return problems;
}

export const SUPABASE_URL_NAMES: Record<Target, string> = {
  staging: 'SUPABASE_URL_STAGING',
  production: 'SUPABASE_URL_PRODUCTION',
};

/** The project address for this environment, or null with a reason when it is missing or not an https address. Never echoes the value. */
export function supabaseUrl(target: Target, env: Record<string, string | undefined>): { url: string | null; warning?: string } {
  const name = SUPABASE_URL_NAMES[target];
  const raw = env[name]?.trim();
  if (!raw) return { url: null, warning: `${name} is not set. The Worker will answer 503 on /v1/me until it is (see docs/setup/SUPABASE.md).` };
  try {
    const parsed = new URL(raw);
    if (parsed.protocol !== 'https:' || parsed.search || parsed.hash || parsed.pathname.replace(/\/+$/, '') !== '') throw new Error('shape');
    return { url: parsed.origin };
  } catch {
    return { url: null, warning: `${name} is not a plain https address, so it was left out. The Worker will answer 503 on /v1/me.` };
  }
}

export const SUPABASE_KEY_NAMES: Record<Target, string> = {
  staging: 'SUPABASE_PUBLISHABLE_KEY_STAGING',
  production: 'SUPABASE_PUBLISHABLE_KEY_PRODUCTION',
};

/** The public (publishable) key for this environment, or null with a reason. A secret or service-role key is refused. Never echoes the value. */
export function supabasePublishableKey(target: Target, env: Record<string, string | undefined>): { key: string | null; warning?: string } {
  const name = SUPABASE_KEY_NAMES[target];
  const raw = env[name]?.trim();
  if (!raw) return { key: null, warning: `${name} is not set. Saved spots will answer 503 until it is.` };
  if (raw.startsWith('sb_secret_') || !/^[A-Za-z0-9._-]+$/.test(raw)) {
    return { key: null, warning: `${name} is not a publishable key, so it was left out. Saved spots will answer 503.` };
  }
  return { key: raw };
}

/** Puts the publishable key into this environment's vars. Null leaves the empty default. */
export function renderPublishableKey(toml: string, target: Target, key: string | null): string {
  if (!key) return toml;
  const start = toml.indexOf(`[env.${target}]\n`);
  const empty = 'SUPABASE_PUBLISHABLE_KEY = ""';
  const at = start < 0 ? -1 : toml.indexOf(empty, start);
  if (at < 0) throw new Error(`wrangler.toml has no SUPABASE_PUBLISHABLE_KEY for ${target}.`);
  return toml.slice(0, at) + `SUPABASE_PUBLISHABLE_KEY = "${key}"` + toml.slice(at + empty.length);
}

/** Puts the Supabase address into this environment's vars. Empty or null leaves the empty default. */
export function renderSupabase(toml: string, target: Target, url: string | null): string {
  if (!url) return toml;
  const start = toml.indexOf(`[env.${target}]\n`);
  const empty = 'SUPABASE_URL = ""';
  const at = start < 0 ? -1 : toml.indexOf(empty, start);
  if (at < 0) throw new Error(`wrangler.toml has no SUPABASE_URL for ${target}.`);
  return toml.slice(0, at) + `SUPABASE_URL = "${url}"` + toml.slice(at + empty.length);
}

/** Swaps this environment's placeholder for its id. The other environment's placeholder stays. */
export function render(toml: string, target: Target, kvId: string): string {
  const placeholder = PLACEHOLDERS[target];
  if (!toml.includes(`"${placeholder}"`)) throw new Error(`wrangler.toml has no ${placeholder} placeholder.`);
  return toml.replaceAll(`"${placeholder}"`, `"${kvId}"`);
}

async function main(argv: string[]): Promise<number> {
  const target = argv[0];
  if (!isTarget(target)) {
    console.error(`Usage: deploy-config.ts <${TARGETS.join('|')}> [--check]`);
    return 2;
  }
  const problems = validate(target, process.env);
  if (problems.length > 0) {
    for (const p of problems) console.error(`::error::${p}`);
    console.error(`Deploy of ${target} cannot run: setup is incomplete.`);
    return 1;
  }
  if (argv.includes('--check')) {
    console.log(`Setup for ${target} is complete.`);
    return 0;
  }
  const { readFileSync, writeFileSync } = await import('node:fs');
  const supabase = supabaseUrl(target, process.env);
  if (supabase.warning) console.warn(`::warning::${supabase.warning}`);
  const publishable = supabasePublishableKey(target, process.env);
  if (publishable.warning) console.warn(`::warning::${publishable.warning}`);
  const out = renderPublishableKey(
    renderSupabase(render(readFileSync('wrangler.toml', 'utf8'), target, process.env[PLACEHOLDERS[target]] as string), target, supabase.url),
    target,
    publishable.key,
  );
  writeFileSync('wrangler.generated.toml', out);
  console.log(`Wrote wrangler.generated.toml for ${target} (git-ignored).`);
  return 0;
}

if (process.argv[1]?.endsWith('deploy-config.ts')) {
  process.exitCode = await main(process.argv.slice(2));
}
