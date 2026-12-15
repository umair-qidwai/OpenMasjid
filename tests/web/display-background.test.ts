import { expect, it } from 'vitest';
import { displayBackgroundStyle } from '../../apps/web/src/lib/display-background';

it('resolves bundled and custom display images safely for SSR and runtime', () => {
  expect(displayBackgroundStyle(undefined, '/mosque/')).toEqual({ mode: 'arches', image: 'none' });
  expect(displayBackgroundStyle({ type: 'preset', preset: 'dunes' }, '/mosque/')).toEqual({ mode: 'image', image: 'url("/mosque/assets/display-dunes.svg")' });
  expect(displayBackgroundStyle({ type: 'custom', image: 'assets/uploads/test.png' }, '/mosque/').image).toBe('url("/mosque/assets/uploads/test.png")');
  expect(displayBackgroundStyle({ type: 'custom', image: 'HTTPS://example.org/image.png' }).image).toBe('url("HTTPS://example.org/image.png")');
  expect(displayBackgroundStyle({ type: 'custom', image: 'javascript:alert(1)' })).toEqual({ mode: 'arches', image: 'none' });
});
