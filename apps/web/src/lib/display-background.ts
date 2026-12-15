import { DisplayBackgroundSchema } from '@openmasjid/core';

export const displayPresets = [
  { id: 'arches', label: 'Forest arches · default', image: 'assets/display-arches.svg' },
  { id: 'dunes', label: 'Quiet dunes', image: 'assets/display-dunes.svg' },
  { id: 'mountains', label: 'Mountain dusk', image: 'assets/display-mountains.svg' },
] as const;

/** One validated resolver for the build-time page and refreshed public JSON. */
export function displayBackgroundStyle(value: unknown, basePath = '/') {
  const parsed = DisplayBackgroundSchema.safeParse(value);
  const background = parsed.success ? parsed.data : { type: 'preset', preset: 'arches' } as const;
  if (background.type === 'preset' && background.preset === 'arches') return { mode: 'arches', image: 'none' };
  const source = background.type === 'custom' ? background.image : `assets/display-${background.preset}.svg`;
  const url = /^https:\/\//i.test(source) ? source : `${basePath.replace(/\/?$/, '/')}${source.replace(/^\//, '')}`;
  return { mode: 'image', image: `url(${JSON.stringify(url)})` };
}
