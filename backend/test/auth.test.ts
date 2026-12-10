import { describe, expect, it } from 'vitest';
import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT } from 'jose';
import { verifySupabaseToken } from '../src/auth';

const project = 'https://sample-project.supabase.co';

describe('Supabase access token verification', () => {
  it('accepts a correctly signed, current token from the configured project', async () => {
    const { privateKey, publicKey } = await generateKeyPair('ES256');
    const jwk = await exportJWK(publicKey);
    jwk.kid = 'test-key';
    jwk.alg = 'ES256';
    const keys = createLocalJWKSet({ keys: [jwk] });
    const token = await new SignJWT({ sub: 'guest-1' }).setProtectedHeader({ alg: 'ES256', kid: 'test-key' })
      .setIssuer(`${project}/auth/v1`).setAudience('authenticated').setIssuedAt().setExpirationTime('5m').sign(privateKey);
    expect(await verifySupabaseToken(token, { SUPABASE_URL: project }, keys)).toBe(true);
    expect(await verifySupabaseToken(token, { SUPABASE_URL: 'https://other-project.supabase.co' }, keys)).toBe(false);
  });

  it('rejects invalid signatures, expired tokens, and tokens for another project', async () => {
    const { privateKey, publicKey } = await generateKeyPair('ES256');
    const { privateKey: foreignPrivate } = await generateKeyPair('ES256');
    const jwk = await exportJWK(publicKey);
    jwk.kid = 'test-key'; jwk.alg = 'ES256';
    const keys = createLocalJWKSet({ keys: [jwk] });
    const sign = (key: typeof privateKey, issuer = `${project}/auth/v1`, exp = '-1m') => new SignJWT({ sub: 'guest-1' })
      .setProtectedHeader({ alg: 'ES256', kid: 'test-key' }).setIssuer(issuer).setAudience('authenticated')
      .setIssuedAt().setExpirationTime(exp).sign(key);
    expect(await verifySupabaseToken(await sign(privateKey), { SUPABASE_URL: project }, keys)).toBe(false);
    expect(await verifySupabaseToken(await sign(foreignPrivate, `${project}/auth/v1`, '5m'), { SUPABASE_URL: project }, keys)).toBe(false);
    expect(await verifySupabaseToken(await sign(privateKey, 'https://other-project.supabase.co/auth/v1', '5m'), { SUPABASE_URL: project }, keys)).toBe(false);
  });

  it('fails closed when project configuration is missing', async () => {
    expect(await verifySupabaseToken('not.a.token', {})).toBe(false);
  });
});
