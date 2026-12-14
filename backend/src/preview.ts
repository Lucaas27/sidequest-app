// Preview Worker (sidequest-preview, wrangler.preview.toml).
// Serves the Flutter web build and forwards API calls to the staging Worker
// through a service binding. It is never bound to production.

export interface PreviewEnv {
  // Static files from ../build/web.
  ASSETS: Fetcher;
  // Service binding to sidequest-api-staging.
  API: Fetcher;
}

export function isApiPath(pathname: string): boolean {
  return pathname.startsWith('/v1/');
}

export default {
  async fetch(request: Request, env: PreviewEnv): Promise<Response> {
    const { pathname } = new URL(request.url);
    if (isApiPath(pathname)) {
      return env.API.fetch(request);
    }
    return env.ASSETS.fetch(request);
  },
} satisfies ExportedHandler<PreviewEnv>;
