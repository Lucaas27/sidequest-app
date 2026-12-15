import { describe, expect, it } from 'vitest';
import config from '../wrangler.preview.toml?raw';
import workflow from '../../.github/workflows/web-preview.yml?raw';
import { checkPaths, checkTarget, classify, STAGING_PREVIEW, validateConfig } from '../scripts/preview-access';
import type { Fetch, PreviewConfig, Probe } from '../scripts/preview-access';

const cfg: PreviewConfig = { host: 'preview.example.test', team: 'myteam.cloudflareaccess.com' };
const LOGIN = `https://${cfg.team}/cdn-cgi/access/login/${cfg.host}?kid=abc&redirect_url=%2F`;
const redirect = (location: string | null, status = 302): Probe => ({ status, location });

describe('preview Access settings', () => {
  it('needs both settings and never falls back to workers.dev', () => {
    expect(validateConfig({}).problems).toHaveLength(2);
    expect(validateConfig({}).config).toBeNull();
    expect(validateConfig({ PREVIEW_HOSTNAME: cfg.host, ACCESS_TEAM_DOMAIN: cfg.team })).toEqual({ config: cfg, problems: [] });
    expect(validateConfig({ PREVIEW_HOSTNAME: ' Preview.Example.TEST ', ACCESS_TEAM_DOMAIN: 'MyTeam.cloudflareaccess.com' }).config).toEqual(cfg);
  });

  it('refuses public or malformed hostnames and team domains', () => {
    for (const host of [
      'sidequest-preview.me.workers.dev',
      'x.pages.dev',
      'workers.dev',
      'myteam.cloudflareaccess.com',
      'https://preview.example.test',
      'preview.example.test/path',
      'localhost',
    ]) {
      expect(validateConfig({ PREVIEW_HOSTNAME: host, ACCESS_TEAM_DOMAIN: cfg.team }).config, host).toBeNull();
    }
    for (const team of ['myteam', 'myteam.example.com', 'https://myteam.cloudflareaccess.com', 'a.b.cloudflareaccess.com']) {
      expect(validateConfig({ PREVIEW_HOSTNAME: cfg.host, ACCESS_TEAM_DOMAIN: team }).config, team).toBeNull();
    }
  });
});

describe('classify', () => {
  it('passes only the Access login redirect of our team for this hostname', () => {
    expect(classify(redirect(LOGIN), cfg)).toMatchObject({ protected: true });
    expect(classify(redirect(LOGIN, 303), cfg)).toMatchObject({ protected: true });
  });

  it('fails closed on every other answer', () => {
    const failing: Probe[] = [
      { status: 200, location: null },
      { status: 404, location: null },
      { status: 401, location: null },
      { status: 403, location: null },
      { status: 500, location: null },
      { status: 503, location: null },
      { status: 204, location: null },
      { error: 'timeout' },
      { error: 'network' },
      redirect(null),
      redirect('/cdn-cgi/access/login/preview.example.test'),
      redirect(`https://other.cloudflareaccess.com/cdn-cgi/access/login/${cfg.host}`),
      redirect(`https://evil.example/cdn-cgi/access/login/${cfg.host}`),
      redirect(`https://${cfg.team}.evil.example/cdn-cgi/access/login/${cfg.host}`),
      redirect(`http://${cfg.team}/cdn-cgi/access/login/${cfg.host}`),
      redirect(`https://${cfg.team}/cdn-cgi/access/login/other.example.test`),
      redirect(`https://${cfg.team}/`),
      redirect('https://sidequest-preview.me.workers.dev/'),
    ];
    for (const probe of failing) {
      expect(classify(probe, cfg).protected, JSON.stringify(probe)).toBe(false);
    }
  });

  it('retries only timeouts, connection errors and 5xx', () => {
    expect(classify({ error: 'timeout' }, cfg).retry).toBe(true);
    expect(classify({ status: 502, location: null }, cfg).retry).toBe(true);
    expect(classify({ status: 200, location: null }, cfg).retry).toBe(false);
    expect(classify({ status: 403, location: null }, cfg).retry).toBe(false);
  });
});

describe('checkPaths', () => {
  function fakeFetch(answer: (url: string) => Response | Error): { fetchFn: Fetch; seen: { url: string; init: RequestInit }[] } {
    const seen: { url: string; init: RequestInit }[] = [];
    const fetchFn: Fetch = async (url, init) => {
      seen.push({ url, init });
      const result = answer(url);
      if (result instanceof Error) throw result;
      return result;
    };
    return { fetchFn, seen };
  }

  it('asks the exact hostname without following redirects or sending credentials', async () => {
    const { fetchFn, seen } = fakeFetch(() => new Response(null, { status: 302, headers: { location: LOGIN } }));
    const results = await checkPaths(cfg, ['/', '/v1/health'], fetchFn, { waitMs: 0 });
    expect(results.every((r) => r.verdict.protected)).toBe(true);
    expect(seen.map((s) => s.url)).toEqual(['https://preview.example.test/', 'https://preview.example.test/v1/health']);
    for (const { init } of seen) {
      expect(init.redirect).toBe('manual');
      const headers = new Headers(init.headers);
      expect(headers.has('authorization')).toBe(false);
      expect(headers.has('cookie')).toBe(false);
      expect(headers.has('cf-access-client-id')).toBe(false);
    }
  });

  it('fails a path that is open even when another is protected', async () => {
    const { fetchFn } = fakeFetch((url) =>
      url.endsWith('/v1/health') ? new Response('ok', { status: 200 }) : new Response(null, { status: 302, headers: { location: LOGIN } }),
    );
    const results = await checkPaths(cfg, ['/', '/v1/health'], fetchFn, { waitMs: 0 });
    expect(results.map((r) => r.verdict.protected)).toEqual([true, false]);
  });

  it('gives up after the retries on timeouts and 5xx', async () => {
    const timeout = new DOMException('timed out', 'TimeoutError');
    const t = fakeFetch(() => timeout);
    const [r1] = await checkPaths(cfg, ['/'], t.fetchFn, { attempts: 3, waitMs: 0 });
    expect(r1!.verdict).toMatchObject({ protected: false, reason: expect.stringContaining('timeout') });
    expect(t.seen).toHaveLength(3);

    const s = fakeFetch(() => new Response('down', { status: 503 }));
    const [r2] = await checkPaths(cfg, ['/'], s.fetchFn, { attempts: 3, waitMs: 0 });
    expect(r2!.verdict.protected).toBe(false);
    expect(s.seen).toHaveLength(3);
  });

  it('does not retry an open or wrongly redirected hostname', async () => {
    const f = fakeFetch(() => new Response('ok', { status: 200 }));
    await checkPaths(cfg, ['/'], f.fetchFn, { attempts: 3, waitMs: 0 });
    expect(f.seen).toHaveLength(1);
  });
});

describe('checkTarget', () => {
  const host = STAGING_PREVIEW.host;

  it('passes the checked-in config for the staging preview hostname', () => {
    expect(checkTarget(config, host)).toEqual([]);
    expect(validateConfig({ PREVIEW_HOSTNAME: STAGING_PREVIEW.host, ACCESS_TEAM_DOMAIN: STAGING_PREVIEW.team }).problems).toEqual([]);
  });

  it('refuses any other hostname, including production-looking ones', () => {
    for (const other of ['sidequest.lucasgomes.dev', 'lucasgomes.dev', 'preview.example.test', 'sidequest-preview.lucasgomes.dev.evil.example']) {
      expect(checkTarget(config, other), other).not.toEqual([]);
    }
  });

  it('refuses configs that could publish anywhere else', () => {
    const exact = `{ pattern = "${host}", custom_domain = true }`;
    const variants: Record<string, string> = {
      'wildcard route': config.replace(exact, `"${host}/*"`),
      'route without custom_domain': config.replace(exact, `{ pattern = "${host}" }`),
      'custom domain with path': config.replace(exact, `{ pattern = "${host}/*", custom_domain = true }`),
      'zone override': config.replace(exact, `{ pattern = "${host}", custom_domain = true, zone_name = "lucasgomes.dev" }`),
      'second route': config.replace(exact, `${exact},\n  { pattern = "other.lucasgomes.dev", custom_domain = true }`),
      'single route key': `${config}\nroute = "${host}/*"`,
      'workers.dev on': config.replace('workers_dev = false', 'workers_dev = true'),
      'preview urls on': config.replace('preview_urls = false', 'preview_urls = true'),
      'production binding': config.replace('sidequest-api-staging', 'sidequest-api'),
      'other worker name': config.replace('name = "sidequest-preview"', 'name = "sidequest-api"'),
      'env section': `${config}\n[env.production]\nname = "sidequest-api"`,
      vars: `${config}\n[vars]\nX = "1"`,
    };
    for (const [label, toml] of Object.entries(variants)) {
      expect(toml, label).not.toBe(config);
      expect(checkTarget(toml, host), label).not.toEqual([]);
    }
  });
});

describe('web-preview.yml', () => {
  const settings = workflow
    .split('\n')
    .filter((line) => !line.trim().startsWith('#'))
    .join('\n');
  const deployJob = settings.slice(settings.indexOf('\n  deploy:'));
  const steps = deployJob.split(/\n      - /).slice(1);
  const step = (name: string) => {
    const found = steps.find((s) => s.includes(`name: ${name}\n`));
    expect(found, name).toBeDefined();
    return found!;
  };

  it('runs on push to main and by hand, never on pull requests', () => {
    expect(settings).toMatch(/on:\n {2}push:\n {4}branches: \[main\]\n {2}workflow_dispatch:/);
    expect(settings).not.toMatch(/pull_request/);
    expect(settings).toMatch(/group: web-preview\n {2}cancel-in-progress: true/);
  });

  it('uses the checked-in staging hostname and Access team, with no GitHub variables', () => {
    expect(settings).toContain(`env:\n  PREVIEW_HOSTNAME: ${STAGING_PREVIEW.host}\n  ACCESS_TEAM_DOMAIN: ${STAGING_PREVIEW.team}\n`);
    expect(settings).not.toMatch(/vars\./);
    expect(config).toContain(`{ pattern = "${STAGING_PREVIEW.host}", custom_domain = true }`);
  });

  it('checks the target and Access before anything is downloaded or deployed', () => {
    const order = [
      'Check the deploy target',
      'Check Access before deploy',
      'Check the build matches the hostname',
      'Install backend tools',
      'Deploy preview Worker',
      'Check Access after deploy',
    ].map((name) => deployJob.indexOf(`name: ${name}\n`));
    expect(order.every((i) => i > 0)).toBe(true);
    expect([...order].sort((a, b) => a - b)).toEqual(order);
    expect(deployJob.indexOf('actions/download-artifact')).toBeGreaterThan(order[1]!);
    expect(step('Check the deploy target')).toContain('node scripts/preview-access.ts target');
    expect(step('Check Access before deploy')).toContain('node scripts/preview-access.ts check / /v1/health');
    expect(step('Check Access after deploy')).toContain('node scripts/preview-access.ts check / /v1/health /v1/activities');
  });

  it('lets no failed check reach the deploy', () => {
    // A failed step skips every later step unless one opts out. None of the
    // steps up to and including the deploy may opt out.
    expect(settings).not.toMatch(/continue-on-error/);
    const upToDeploy = deployJob.slice(0, deployJob.indexOf('name: Deploy preview Worker'));
    expect(upToDeploy).not.toMatch(/always\(\)|failure\(\)|\|\| true/);
    expect(step('Deploy preview Worker')).toContain("if: steps.setup.outputs.ready == 'true'");
    expect(step('Check Access before deploy')).toContain('set -o pipefail');
  });

  it('gives the Cloudflare secrets only to the setup check and the deploy', () => {
    const withSecrets = steps.filter((s) => s.includes('secrets.')).map((s) => /name: (.*)\n/.exec(s)?.[1]);
    expect(withSecrets).toEqual(['Check setup', 'Deploy preview Worker']);
    const buildJob = settings.slice(settings.indexOf('\n  build:'), settings.indexOf('\n  deploy:'));
    expect(buildJob).not.toContain('secrets.');
  });

  it('deploys the checked config as it is, with no overrides and never workers.dev', () => {
    const deploy = step('Deploy preview Worker');
    expect(deploy).toMatch(/run: npx wrangler deploy --config wrangler\.preview\.toml\n/);
    expect(deploy).not.toMatch(/--env|--name|--route|--domain|--var/);
    expect(settings).not.toMatch(/workers\.dev|workers\/subdomain|PREVIEW_URL\b|generated\.toml/);
  });

  it('builds on staging data for the preview hostname only, with no Supabase config', () => {
    expect(settings).toContain('echo "api_base_url=https://$PREVIEW_HOSTNAME"');
    expect(settings).toContain('run: flutter build web --release --dart-define=ACTIVITY_SOURCE=api "--dart-define=API_BASE_URL=$API_BASE_URL"');
    expect(settings).not.toMatch(/SUPABASE|dart-define-from-file|sidequest-api\b(?!-staging)/);
    expect(step('Check the build matches the hostname')).toContain('"$BUILT_FOR" != "https://$host"');
  });

  it('removes the unused icon fonts after the build and checks they are gone, before the upload', () => {
    expect(settings).toMatch(/name: Remove unused icon fonts\n\s+run: \|\n\s+node scripts\/web\/prune_unused_fonts\.mjs build\/web\n\s+node scripts\/web\/prune_unused_fonts\.mjs --check build\/web\n/);
    expect(settings.indexOf('Remove unused icon fonts')).toBeGreaterThan(settings.indexOf('flutter build web'));
    expect(settings.indexOf('Remove unused icon fonts')).toBeLessThan(settings.indexOf('actions/upload-artifact'));
  });

  it('keeps the 3-day artifact and writes address, commit and result to the summary', () => {
    expect(settings).toMatch(/name: web-preview\n {10}path: build\/web\n {10}if-no-files-found: error\n {10}retention-days: 3/);
    const setup = step('Check setup');
    expect(setup).toContain('::warning::Web preview skipped');
    expect(setup).toContain('Address: https://$PREVIEW_HOSTNAME');
    expect(setup).not.toMatch(/exit 1/);
    const summary = step('Write summary');
    expect(summary).toContain('Address: https://$PREVIEW_HOSTNAME');
    expect(summary).toContain('Commit: \\`$GITHUB_SHA\\`');
    expect(summary).toMatch(/title="deployed"/);
    expect(summary).toMatch(/title="blocked, not deployed"/);
  });
});
