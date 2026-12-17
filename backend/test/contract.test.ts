import { describe, expect, it } from 'vitest';
import { fixtures } from './fixtures/activities';
import { validate, validateAgainstContract } from './support/contract';

describe('contract validator', () => {
  it('accepts a well-formed health response', () => {
    expect(validateAgainstContract('Health', { status: 'ok', version: '1.0.0', providers: [] })).toEqual([]);
  });

  it('rejects a health response with a missing field and an unknown field', () => {
    const errors = validateAgainstContract('Health', { status: 'ok', providers: [], extra: true });
    expect(errors).toContain('$.version is required');
    expect(errors).toContain('$.extra is not allowed');
  });

  it('rejects a provider status outside the enum', () => {
    const errors = validateAgainstContract('ProviderHealth', { id: 'viator', status: 'down', breaker: 'closed', quota: { used: 0, limit: 10 } });
    expect(errors).toEqual(['$.status must be one of ok, cached, degraded, off']);
  });

  it('checks ActivityDetail fixtures against ActivityDetail, including the summary fields it composes', () => {
    for (const fixture of fixtures) {
      expect(validateAgainstContract('ActivityDetail', fixture)).toEqual([]);
    }
  });

  it('flags a summary field with the wrong type in a detail object', () => {
    const broken = { ...fixtures[0], title: 42 };
    expect(validateAgainstContract('ActivityDetail', broken)).toEqual(['$.title must be string']);
  });

  it('treats a price with an out-of-range currency code as invalid', () => {
    const errors = validate({ $ref: '#/components/schemas/Price' }, { kind: 'free', from: null, to: null, currency: 'gbp' }, '$');
    expect(errors).toEqual(['$.currency does not match ^[A-Z]{3}$']);
  });
});

describe('ProviderHealth breaker and quota', () => {
  it('rejects a bad breaker and a non-integer quota', () => {
    const errors = validateAgainstContract('ProviderHealth', { id: 'viator', status: 'ok', breaker: 'half', quota: { used: 1.5, limit: 10 } });
    expect(errors.length).toBeGreaterThan(0);
  });
});
