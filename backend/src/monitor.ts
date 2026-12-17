import { readProviderState } from './activities';
import type { ProviderId } from './types';

export const DEGRADED_MINUTES = 30;
export const QUOTA_SHARE = 0.8;
const ALERT_TTL_SECONDS = 3600;

interface MonitorEnv {
  CACHE: KVNamespace;
  ALERT_WEBHOOK_URL?: string;
  VIATOR_API_KEY?: string;
  TICKETMASTER_API_KEY?: string;
  SKIDDLE_API_KEY?: string;
  GEOAPIFY_API_KEY?: string;
}

interface Alert { id: ProviderId; kind: 'degraded' | 'quota'; line: string }

// Checks provider health and posts new alerts. Never throws and never logs the webhook address.
export async function runMonitor(env: MonitorEnv, now: Date, fetcher: typeof fetch = fetch): Promise<void> {
  const url = env.ALERT_WEBHOOK_URL;
  if (!url) {
    console.log('alerts not configured');
    return;
  }
  try {
    const keys: Record<ProviderId, string | undefined> = {
      viator: env.VIATOR_API_KEY,
      ticketmaster: env.TICKETMASTER_API_KEY,
      skiddle: env.SKIDDLE_API_KEY,
      geoapify: env.GEOAPIFY_API_KEY,
    };
    const ids = (Object.keys(keys) as ProviderId[]).filter((id) => keys[id]);
    const states = await readProviderState(env.CACHE, ids, now);
    const found: Alert[] = [];
    for (const state of states) {
      if (state.degradedSince !== null && now.getTime() - new Date(state.degradedSince).getTime() >= DEGRADED_MINUTES * 60_000) {
        const minutes = Math.floor((now.getTime() - new Date(state.degradedSince).getTime()) / 60_000);
        found.push({ id: state.id, kind: 'degraded', line: `${state.id} has been failing for ${minutes} minutes` });
      }
      if (state.quota.limit > 0 && state.quota.used > state.quota.limit * QUOTA_SHARE) {
        found.push({ id: state.id, kind: 'quota', line: `${state.id} has used ${state.quota.used} of ${state.quota.limit} requests today` });
      }
    }
    const fresh: Alert[] = [];
    for (const alert of found) {
      if (await env.CACHE.get(`monitor:alerted:${alert.id}:${alert.kind}`) === null) fresh.push(alert);
    }
    if (fresh.length === 0) return;

    const message = `Sidequest API alerts:\n${fresh.map((a) => `- ${a.line}`).join('\n')}`;
    const response = await fetcher(url, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ text: message, content: message }),
    });
    if (!response.ok) {
      console.log(`alert webhook failed with status ${response.status}`);
      return;
    }
    for (const alert of fresh) {
      await env.CACHE.put(`monitor:alerted:${alert.id}:${alert.kind}`, now.toISOString(), { expirationTtl: ALERT_TTL_SECONDS });
    }
  } catch {
    console.log('alert check failed');
  }
}
