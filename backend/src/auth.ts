import { createLocalJWKSet, createRemoteJWKSet, jwtVerify } from 'jose';

export interface AuthEnv {
  SUPABASE_URL?: string;
}

const keySets = new Map<string, ReturnType<typeof createRemoteJWKSet>>();

/** Verify Supabase access tokens using only the configured project's public JWKS. */
export async function verifySupabaseToken(token: string, env: AuthEnv, localJwks?: ReturnType<typeof createLocalJWKSet>): Promise<boolean> {
  const projectUrl = env.SUPABASE_URL;
  if (!projectUrl) return false;
  let origin: URL;
  try {
    origin = new URL(projectUrl);
    if (origin.protocol !== 'https:' || origin.pathname !== '/' || origin.search || origin.hash) return false;
  } catch {
    return false;
  }
  const issuer = `${origin.origin}/auth/v1`;
  const jwksUrl = `${issuer}/.well-known/jwks.json`;
  let keys = localJwks ?? keySets.get(jwksUrl);
  if (!keys) {
    try {
      keys = createRemoteJWKSet(new URL(jwksUrl));
      keySets.set(jwksUrl, keys);
    } catch {
      return false;
    }
  }
  try {
    await jwtVerify(token, keys, { issuer, audience: 'authenticated', algorithms: ['ES256', 'RS256'], requiredClaims: ['sub', 'iat', 'exp'] });
    return true;
  } catch {
    return false;
  }
}

export async function isAuthorized(request: Request, env: AuthEnv): Promise<boolean> {
  const value = request.headers.get('Authorization');
  if (!value?.startsWith('Bearer ')) return false;
  return verifySupabaseToken(value.slice(7), env);
}
