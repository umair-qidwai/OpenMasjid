import { describe, expect, it } from 'vitest';
import { validateSite } from '../../packages/core/src/index';
import { site } from '../publisher/fixture';

describe('display background contract', () => {
  it('accepts safe durable custom image locations, rejecting malformed choices', () => {
    for (const image of ['assets/uploads/display-background-abc.png', '/assets/image.webp', 'https://example.org/image', 'HTTPS://example.org/image.png']) {
      expect(validateSite({ ...site, displayBackground: { type: 'custom', image } }).displayBackground).toEqual({ type: 'custom', image });
    }
    for (const image of ['blob:test', 'data:image/png;base64,abc', 'file:///image.png', '//example.org/a.png', '../a.png', 'https://user:pass@example.org/a.png', 'https://example.org/a b.png', 'https://example.org/\\a.png', 'assets/a.exe', 'assets/%2e%2e/a.png']) {
      expect(() => validateSite({ ...site, displayBackground: { type: 'custom', image } })).toThrow();
    }
    for (const displayBackground of [null, {}, { type: 'preset' }, { type: 'custom' }, { type: 'custom', image: null }, { type: 'preset', preset: 'unknown' }, { type: 'preset', preset: 'arches', image: 'assets/a.png' }]) {
      expect(() => validateSite({ ...site, displayBackground })).toThrow();
    }
  });
  it('defaults old documents to the approved arches and persists preset choices', () => {
    expect(validateSite(site).displayBackground).toEqual({ type: 'preset', preset: 'arches' });
    for (const preset of ['arches', 'dunes', 'mountains']) {
      const parsed = validateSite({ ...site, displayBackground: { type: 'preset', preset } });
      expect(validateSite(JSON.parse(JSON.stringify(parsed))).displayBackground).toEqual({ type: 'preset', preset });
    }
  });
});
