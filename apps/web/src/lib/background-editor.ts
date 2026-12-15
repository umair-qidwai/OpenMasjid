// @ts-nocheck
import { DisplayBackgroundSchema } from '@openmasjid/core';
import { displayPresets, displayBackgroundStyle } from './display-background';
import { prepareLogoUpload } from './admin.js';

export function createBackgroundEditor(state, editor, busy) {
 const tab = document.createElement('button'); tab.type='button'; tab.dataset.tab='display'; tab.textContent='TV display'; document.querySelector('.admin-nav').append(tab);
 const panel=document.createElement('section'); panel.className='tab'; panel.dataset.panel='display';
 panel.innerHTML=`<div class="panel-heading"><span class="eyebrow">Prayer screen</span><h2>TV display</h2></div><p>Choose a calm background. A dark overlay keeps prayer times readable.</p><div id="background-presets" style="display:grid;grid-template-columns:repeat(auto-fit,minmax(160px,1fr));gap:1rem"></div><div id="background-preview" style="margin:1rem 0;aspect-ratio:16/9;border-radius:16px;background-color:#172b29;background-size:cover;background-position:center;display:grid;place-items:center;color:#fff;font-size:2rem" aria-label="Background preview">12:45 <small>Prayer display preview</small></div><label>Upload background<input id="background-upload" type="file" accept="image/png,image/jpeg,image/webp"></label><p id="background-upload-status" role="status">PNG, JPEG, or WebP · maximum 2 MiB and 4 megapixels. Publish to store the image permanently.</p><button id="cancel-background-upload" type="button" class="button secondary" hidden>Cancel selection</button><label>Existing HTTPS image URL or asset path<input id="background-image-url"></label><button id="use-background-url" type="button" class="button secondary">Use image location</button>`;
 editor.insertBefore(panel,editor.querySelector('.save-bar'));
 let pending=null, generation=0;
 const status=panel.querySelector('#background-upload-status');
 const preview=panel.querySelector('#background-preview');
 const refresh=()=>{
  const value=state.content.displayBackground;
  panel.querySelectorAll('[data-preset]').forEach(button=>button.setAttribute('aria-pressed',String(!pending && (value?.type ?? 'preset')==='preset' && (value?.preset ?? 'arches')===button.dataset.preset)));
  const resolved=displayBackgroundStyle(value,import.meta.env.BASE_URL);
  preview.style.backgroundImage=pending ? `linear-gradient(#09171499,#091714bb),url("${pending.previewUrl}")` : resolved.mode==='arches' ? `url("${import.meta.env.BASE_URL}assets/display-arches.svg")` : `linear-gradient(#09171499,#091714bb),${resolved.image}`;
  panel.querySelector('#cancel-background-upload').hidden=!pending;
  panel.querySelector('#background-image-url').value=value?.type==='custom' ? value.image : '';
 };
 const clear=()=>{ generation++; if(pending) URL.revokeObjectURL(pending.previewUrl); pending=null; panel.querySelector('#background-upload').value=''; status.textContent='Using saved background selection'; refresh(); };
 for(const preset of displayPresets){const button=document.createElement('button');button.type='button';button.dataset.preset=preset.id;button.className='button secondary';const image=document.createElement('img');image.src=`${import.meta.env.BASE_URL}${preset.image}`;image.alt='';image.style.cssText='width:100%;aspect-ratio:16/9;object-fit:cover;background:#172b29;border-radius:8px';button.append(image,document.createTextNode(preset.label));button.addEventListener('click',()=>{if(busy.active)return;clear();state.content.displayBackground={type:'preset',preset:preset.id};state.dirty=true;refresh();});panel.querySelector('#background-presets').append(button);}
 panel.querySelector('#cancel-background-upload').addEventListener('click',()=>{if(!busy.active)clear();});
 panel.querySelector('#background-upload').addEventListener('change',async event=>{
  const file=event.target.files?.[0];if(!file)return;const release=busy.begin();if(!release)return;const ticket=++generation;status.textContent='Preparing background image…';
  try{const next=await prepareLogoUpload(file);if(ticket!==generation){URL.revokeObjectURL(next.previewUrl);return;}if(pending)URL.revokeObjectURL(pending.previewUrl);pending=next;state.dirty=true;status.textContent=`${file.name} selected · publish to save permanently`;refresh();}catch(error){if(ticket===generation){event.target.value='';status.textContent=error.message.replaceAll('Logo','Background');}}finally{release();}
 });
 panel.querySelector('#use-background-url').addEventListener('click',()=>{if(busy.active)return;try{const value=DisplayBackgroundSchema.parse({type:'custom',image:panel.querySelector('#background-image-url').value});clear();state.content.displayBackground=value;state.dirty=true;refresh();}catch{status.textContent='Enter a safe HTTPS image URL or relative image asset path';}});
 window.addEventListener('beforeunload',event=>{if(pending || busy.active){event.preventDefault();event.returnValue='';}});
 refresh();
 return { get pending(){return pending;},clear,clearPublished(upload){if(upload && pending===upload)clear();},assertSaved(){busy.assertIdle();if(pending)throw new Error('Publish or cancel the selected background upload before saving or exporting.');} };
}
