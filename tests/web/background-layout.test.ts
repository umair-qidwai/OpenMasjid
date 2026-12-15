import { it, expect } from 'vitest';
import { readFileSync } from 'node:fs';
it('admin CSS explicitly stacks preset cards and honors hidden controls over button display',()=>{
 const css=readFileSync('apps/web/src/pages/admin/index.astro','utf8');
 expect(css).toMatch(/#background-presets\s+\.button\s*\{[^}]*flex-direction:\s*column/);
 expect(css).toMatch(/#editor\s+\[hidden\]\s*\{\s*display:\s*none\s*!important/);
});
