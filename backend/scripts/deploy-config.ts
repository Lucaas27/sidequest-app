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
  const out = render(readFileSync('wrangler.toml', 'utf8'), target, process.env[PLACEHOLDERS[target]] as string);
  writeFileSync('wrangler.generated.toml', out);
  console.log(`Wrote wrangler.generated.toml for ${target} (git-ignored).`);
  return 0;
}

if (process.argv[1]?.endsWith('deploy-config.ts')) {
  process.exitCode = await main(process.argv.slice(2));
}
