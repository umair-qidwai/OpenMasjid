/** Serialize asynchronous editor operations and retain each control's prior state. */
export function createEditorBusy(editor: HTMLElement) {
  let active = false;
  for (const type of ['click', 'input', 'change', 'submit']) {
    editor.addEventListener(type, (event) => {
      if (!active) return;
      event.preventDefault();
      event.stopImmediatePropagation();
    }, true);
  }
  return {
    get active() { return active; },
    assertIdle() { if (active) throw new Error('Please wait for the current editor operation to finish.'); },
    begin() {
      if (active) return null;
      active = true;
      editor.setAttribute('aria-busy', 'true');
      const controls = Array.from(editor.querySelectorAll<HTMLInputElement | HTMLButtonElement | HTMLSelectElement | HTMLTextAreaElement>('input, button, select, textarea'));
      const previous = controls.map(control => control.disabled);
      controls.forEach(control => { control.disabled = true; });
      let released = false;
      return () => {
        if (released) return;
        released = true;
        controls.forEach((control, index) => { control.disabled = previous[index]; });
        active = false;
        editor.setAttribute('aria-busy', 'false');
      };
    },
  };
}
