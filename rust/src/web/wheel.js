addEventListener('wheel', (e) => {
  e.preventDefault();
  const line = e.deltaMode === WheelEvent.DOM_DELTA_LINE ? 33 : 1;
  top.postMessage(JSON.stringify({ kokshaWheel: e.deltaY * line }), '*');
}, { capture: true, passive: false });
