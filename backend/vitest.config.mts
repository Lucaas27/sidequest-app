import { cloudflareTest } from '@cloudflare/vitest-pool-workers';
import { defineConfig } from 'vitest/config';

// Tests run inside the Workers runtime (workerd), offline. Nothing here reads a
// secret or calls a provider. Bindings come from wrangler.toml.
export default defineConfig({
  plugins: [
    cloudflareTest({
      wrangler: { configPath: './wrangler.toml' },
      miniflare: { bindings: { API_VERSION: '1.0.0-test' } },
    }),
  ],
  test: {
    include: ['test/**/*.test.ts'],
  },
});
