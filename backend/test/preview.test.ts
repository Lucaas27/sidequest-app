import { describe, expect, it } from 'vitest';
import preview, { isApiPath } from '../src/preview';
import type { PreviewEnv } from '../src/preview';
import config from '../wrangler.preview.toml?raw';
import source from '../src/preview.ts?raw';
import workflow from '../../.github/workflows/deploy-backend.yml?raw';

type Seen = { name: 'API' | 'ASSETS'; request: Request };

function fakeEnv(seen: Seen[]): PreviewEnv {
  const binding = (name: Seen['name']) =>
    ({
      fetch: async (input: RequestInfo | URL, init?: RequestInit) => {
        const request = input instanceof Request && init === undefined ? input : new Request(input, init);
        seen.push({ name, request });
        return new Response(name);
      },
      connect: () => {
        throw new Error('not used');
      },
    }) as unknown as Fetcher;
  return { API: binding('API'), ASSETS: binding('ASSETS') };
}

async function send(request: Request): Promise<Seen> {
  const seen: Seen[] = [];
  const response = await preview.fetch(request, fakeEnv(seen));
  expect(seen).toHaveLength(1);
  expect(await response.text()).toBe(seen[0]!.name);
  return seen[0]!;
}

describe('preview Worker', () => {
  it('forwards /v1/activities to the API with method, query and headers kept', async () => {
    const url = 'https://preview.example.test/v1/activities?lat=51.5&lng=-0.12&mood=chill';
    const request = new Request(url, {
      method: 'POST',
      headers: { 'x-test': 'kept', accept: 'application/json' },
      body: '{"a":1}',
    });
    const { name, request: forwarded } = await send(request);
    expect(name).toBe('API');
    expect(forwarded.method).toBe('POST');
    expect(forwarded.url).toBe(url);
    expect(new URL(forwarded.url).search).toBe('?lat=51.5&lng=-0.12&mood=chill');
    expect(forwarded.headers.get('x-test')).toBe('kept');
    expect(forwarded.headers.get('accept')).toBe('application/json');
    expect(await forwarded.text()).toBe('{"a":1}');
  });

  it('serves / and unknown paths from the web build', async () => {
    expect((await send(new Request('https://preview.example.test/'))).name).toBe('ASSETS');
    expect((await send(new Request('https://preview.example.test/saved/unknown'))).name).toBe('ASSETS');
  });

  it('makes no requests of its own, only through its two bindings', () => {
    // Every fetch( call except the handler's own `async fetch(` definition.
    const calls = [...source.matchAll(/(async )?([\w.]*)fetch\(/g)].filter((m) => !m[1]).map((m) => m[2]);
    expect(calls.sort()).toEqual(['env.API.', 'env.ASSETS.']);
    expect(source).not.toMatch(/https?:\/\//);
  });

  it('only treats paths under /v1/ as API calls', () => {
    expect(isApiPath('/v1/health')).toBe(true);
    expect(isApiPath('/v1')).toBe(false);
    expect(isApiPath('/v10/x')).toBe(false);
    expect(isApiPath('/main.dart.js')).toBe(false);
  });
});

describe('wrangler.preview.toml', () => {
  // Strip comments so the guard reads only real settings.
  const settings = config
    .split('\n')
    .map((line) => line.replace(/#.*$/, ''))
    .join('\n');

  it('binds only to the staging API, never production', () => {
    const services = [...settings.matchAll(/service\s*=\s*"([^"]*)"/g)].map((m) => m[1]);
    expect(services).toEqual(['sidequest-api-staging']);
    const bindings = [...settings.matchAll(/binding\s*=\s*"([^"]*)"/g)].map((m) => m[1]);
    expect(bindings.sort()).toEqual(['API', 'ASSETS']);
    expect(settings).not.toMatch(/"sidequest-api"/);
    expect(settings).not.toMatch(/\[\[?services|\[env\./);
  });

  it('serves the web build and has no KV, secrets or vars', () => {
    expect(settings).toMatch(/name\s*=\s*"sidequest-preview"/);
    expect(settings).toMatch(/main\s*=\s*"src\/preview\.ts"/);
    expect(settings).toContain('directory = "../build/web"');
    expect(settings).toContain('not_found_handling = "single-page-application"');
    expect(settings).toContain('run_worker_first = ["/v1/*"]');
    expect(settings).not.toMatch(/kv_namespaces|vars|secrets|d1_databases/);
  });

  it('has no public address: workers.dev and preview URLs off, only the exact staging Custom Domain', () => {
    expect(settings).toMatch(/^workers_dev = false$/m);
    expect(settings).toMatch(/^preview_urls = false$/m);
    expect(settings).toMatch(/^routes = \[\n {2}\{ pattern = "sidequest-preview\.lucasgomes\.dev", custom_domain = true \}\n\]$/m);
    expect(settings.match(/\/\*"/g)).toHaveLength(1); // run_worker_first only, no wildcard route
    expect(settings).not.toMatch(/zone_id|zone_name|workers\.dev|\[env/);
    expect(settings).not.toMatch(/kv_namespaces|vars|secrets|d1_databases/);
  });

  it('is left out of the API deploy trigger', () => {
    for (const path of [
      'backend/src/preview.ts',
      'backend/wrangler.preview.toml',
      'backend/test/preview.test.ts',
      'backend/scripts/preview-access.ts',
      'backend/test/preview_access.test.ts',
    ]) {
      expect(workflow).toContain(`- '!${path}'`);
    }
  });
});
