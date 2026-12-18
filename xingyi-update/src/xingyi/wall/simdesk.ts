/**
 * A labelled virtual desktop for the wall simulator: every simulated slave PC gets its own colour,
 * name, clock and moving window, so on the master's wall you can tell them apart and see that
 * the picture is live (a frozen tile would stop moving).
 */
export function createVirtualDesktop(label: string, hue: number, fps = 15): { stream: MediaStream; stop: () => void } {
  const W = 960;
  const H = 540;
  const c = document.createElement("canvas");
  c.width = W;
  c.height = H;
  const g = c.getContext("2d")!;
  const t0 = performance.now();
  let n = 0;
  const lines = ["$ xingyi wall --role slave", "[ OK ] password issued", "[ OK ] rendezvous channels online", "[ OK ] viewer connected", "$ screen capture running"];

  const draw = () => {
    const t = (performance.now() - t0) / 1000;
    n++;
    const bg = g.createLinearGradient(0, 0, W, H);
    bg.addColorStop(0, `hsl(${hue} 55% 18%)`);
    bg.addColorStop(1, `hsl(${(hue + 50) % 360} 60% 8%)`);
    g.fillStyle = bg;
    g.fillRect(0, 0, W, H);

    // taskbar
    g.fillStyle = "rgba(0,0,0,0.55)";
    g.fillRect(0, H - 36, W, 36);
    g.fillStyle = `hsl(${hue} 80% 60%)`;
    g.fillRect(10, H - 28, 20, 20);
    g.fillStyle = "#e2e8f0";
    g.font = "14px ui-monospace, Menlo, Consolas, monospace";
    g.fillText(new Date().toLocaleTimeString(), W - 90, H - 13);

    // a "window" that drifts around
    const x = 60 + (Math.sin(t * 0.7) * 0.5 + 0.5) * (W - 520);
    const y = 70 + (Math.cos(t * 0.5) * 0.5 + 0.5) * (H - 330);
    g.fillStyle = "rgba(15,23,42,0.92)";
    g.fillRect(x, y, 440, 220);
    g.fillStyle = `hsl(${hue} 70% 45%)`;
    g.fillRect(x, y, 440, 26);
    g.fillStyle = "#fff";
    g.font = "bold 14px system-ui, sans-serif";
    g.fillText(`${label} — terminal`, x + 10, y + 18);
    g.font = "13px ui-monospace, Menlo, Consolas, monospace";
    g.fillStyle = "#86efac";
    const shown = Math.min(lines.length, 1 + Math.floor(t / 1.2));
    for (let i = 0; i < shown; i++) g.fillText(lines[i], x + 12, y + 52 + i * 22);
    g.fillStyle = "#e2e8f0";
    g.fillText(`frame #${n}  t=${t.toFixed(1)}s`, x + 12, y + 52 + shown * 22);

    // big label
    g.fillStyle = "rgba(255,255,255,0.92)";
    g.font = "bold 54px system-ui, sans-serif";
    g.fillText(label, 36, 84);
    g.font = "18px system-ui, sans-serif";
    g.fillStyle = "rgba(255,255,255,0.6)";
    g.fillText("虚拟从机桌面 · virtual slave desktop (simulator)", 38, 112);

    // spinner so that motion is obvious even when the window sits still
    g.strokeStyle = `hsl(${hue} 90% 70%)`;
    g.lineWidth = 5;
    g.beginPath();
    g.arc(W - 70, 70, 26, t * 4, t * 4 + Math.PI * 1.3);
    g.stroke();
  };

  draw();
  const stream = c.captureStream(fps);
  // setInterval (not requestAnimationFrame): keeps painting in a background tab
  const timer = setInterval(draw, Math.round(1000 / fps));
  return {
    stream,
    stop: () => {
      clearInterval(timer);
      stream.getTracks().forEach((tr) => tr.stop());
    },
  };
}
