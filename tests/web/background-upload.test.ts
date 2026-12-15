import { it, expect, vi, afterEach } from 'vitest';
import { publishDraft } from '../../apps/web/src/lib/admin.js';
import { prepareBackgroundAssetForTest } from '../../services/publisher/src/index';
import { site } from '../publisher/fixture';
const content = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgaGD4DwAChAGA+gVWHQAAAABJRU5ErkJggg==';
afterEach(() => vi.unstubAllGlobals());
it('validates and names immutable background assets', async () => {
 const asset = await prepareBackgroundAssetForTest({ mediaType:'image/png', content });
 expect(asset.publicPath).toMatch(/^assets\/uploads\/display-background-[a-f0-9]{16}\.png$/);
 await expect(prepareBackgroundAssetForTest({mediaType:'image/svg+xml',content})).rejects.toThrow();
});
it('publishes background bytes separately and adopts durable path', async () => {
 let payload:any;
 vi.stubGlobal('fetch', vi.fn(async (url:string, init?:RequestInit) => {
  if(url.endsWith('/session')) return Response.json({authenticated:true,csrfToken:'csrf'});
  if(url.endsWith('/content')) return Response.json({sha:'sha'});
  payload=JSON.parse(String(init?.body));
  return Response.json({backgroundAssetPath:'assets/uploads/display-background-abc.png'});
 }));
 const state:any={content:structuredClone(site),dirty:true};
 await publishDraft(state,{textContent:''},{querySelectorAll:()=>[]},null,{mediaType:'image/png',content,previewUrl:'blob:local'});
 expect(payload.backgroundUpload).toEqual({mediaType:'image/png',content});
 expect(state.content.displayBackground).toEqual({type:'custom',image:'assets/uploads/display-background-abc.png'});
 expect(JSON.stringify(payload)).not.toContain('blob:local');
});
