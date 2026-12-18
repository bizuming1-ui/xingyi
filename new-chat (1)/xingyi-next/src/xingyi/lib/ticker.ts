/**
 * A 1 Hz heartbeat that keeps running when the tab is in the background. Browsers throttle
 * timers on the main thread of hidden tabs (down to once per minute), which would make the room
 * owner - who usually works in *another* window while sharing - miss acks and heartbeats.
 * Timers inside a dedicated worker are not throttled, so we tick from a tiny inline worker.
 */
type Fn = () => void;
const fns = new Set<Fn>();
let started = false;

function fire() {
  fns.forEach((f) => {
    try {
      f();
    } catch (e) {
      console.error(e);
    }
  });
}

function start() {
  if (started) return;
  started = true;
  try {
    const src = "setInterval(function(){postMessage(0)},1000)";
    const url = URL.createObjectURL(new Blob([src], { type: "text/javascript" }));
    const w = new Worker(url);
    w.onmessage = fire;
    w.onerror = () => {
      w.terminate();
      setInterval(fire, 1000);
    };
  } catch {
    setInterval(fire, 1000);
  }
}

/** Subscribe to the 1 s tick. Returns an unsubscribe function. */
export function onTick(fn: Fn): () => void {
  fns.add(fn);
  start();
  return () => {
    fns.delete(fn);
  };
}
