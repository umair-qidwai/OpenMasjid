import { it, expect, vi, afterEach } from 'vitest';
import { createBackgroundEditor } from '../../apps/web/src/lib/background-editor';
import { prepareLogoUpload } from '../../apps/web/src/lib/admin.js';
vi.mock('../../apps/web/src/lib/admin.js', () => ({ prepareLogoUpload: vi.fn() }));
class Node {
 style:any={}; dataset:any={}; hidden=false; value=''; textContent=''; className=''; children:any[]=[]; listeners:any={};
 nodes=new Map<string,Node>();
 querySelector(s:string):Node { if(!this.nodes.has(s))this.nodes.set(s,new Node());return this.nodes.get(s)!; }
 querySelectorAll(){return this.querySelector('#background-presets').children;}
 append(...nodes:any[]){this.children.push(...nodes);}
 insertBefore(node:any){this.children.push(node);}
 setAttribute(){}
 addEventListener(name:string,fn:any){this.listeners[name]=fn;}
}
function setup(){
 const editor=new Node();vi.stubGlobal('document',{createElement:()=>new Node(),createTextNode:(s:string)=>s,querySelector:()=>new Node()});vi.stubGlobal('window',{addEventListener:()=>{}});
 const busy={active:false,begin:vi.fn(function(){if(busy.active)return null;busy.active=true;return ()=>{busy.active=false;};}),assertIdle(){if(this.active)throw Error('Please wait');}};
 const state={content:{displayBackground:{type:'preset',preset:'dunes'}},dirty:false};
 const control=createBackgroundEditor(state,editor,busy);return {control,panel:editor.children[0],busy,state};
}
afterEach(()=>{vi.unstubAllGlobals();vi.clearAllMocks();});
it('blocks saving and editing throughout image preparation, releasing on failure',async()=>{
 const {control,panel,busy}=setup();let reject:any;
 vi.mocked(prepareLogoUpload).mockReturnValue(new Promise((_,r)=>{reject=r;}) as any);
 const task=panel.querySelector('#background-upload').listeners.change({target:{files:[{name:'test.png'}]}});
 expect(busy.active).toBe(true);
 expect(()=>control.assertSaved()).toThrow(/wait/i);
 reject(Error('Logo decode failed'));await task;
 expect(busy.active).toBe(false);expect(()=>control.assertSaved()).not.toThrow();
 expect(panel.querySelector('#background-upload-status').textContent).toContain('Background decode failed');
});
