import { it, expect, vi } from 'vitest';
import { createEditorBusy } from '../../apps/web/src/lib/editor-busy';
it('locks controls, blocks reentry and events, then restores original disabled states',()=>{
 const controls=[{disabled:false},{disabled:true}];const listeners:any={};
 const root:any={querySelectorAll:()=>controls,setAttribute:vi.fn(),addEventListener:(name:string,fn:any)=>listeners[name]=fn};
 const busy=createEditorBusy(root);const release=busy.begin()!;
 expect(controls.every(x=>x.disabled)).toBe(true);expect(busy.begin()).toBe(null);expect(()=>busy.assertIdle()).toThrow(/wait/i);
 const event={preventDefault:vi.fn(),stopImmediatePropagation:vi.fn()};listeners.submit(event);expect(event.preventDefault).toHaveBeenCalled();expect(event.stopImmediatePropagation).toHaveBeenCalled();
 release();expect(controls.map(x=>x.disabled)).toEqual([false,true]);expect(busy.active).toBe(false);
 const next=busy.begin()!;release();expect(busy.active).toBe(true);next();expect(busy.active).toBe(false);
});
