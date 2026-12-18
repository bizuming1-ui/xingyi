/**
 * A synthetic "desktop" rendered to a canvas and captured as a MediaStream. It lets you test the
 * full WebRTC pipeline (offer/answer/ICE, codecs, bitrate) without sharing a real screen.
 */
export function createSimDesktop(fps = 30): { stream: MediaStream; stop: () => void } {
  const W = 1280,
    H = 720;
  const c = document.createElement("canvas");
  c.width = W;
  c.height = H;
  const g = c.getContext("2d")!;
  const lines: string[] = [];
  const snippets = [
    "$ cargo build --release",
    "   Compiling shared-kernel v0.3.1",
    "$ nvcc -O2 -arch=sm_80 vec_add.cu -o vec_add",
    "$ python3 train.py --epochs 3",
    "epoch 1/3 loss=0.8421",
    "$ gcc -O2 main.c && ./a.out",
    "$ tsc --noEmit && echo ok",
    "Hello from the simulated desktop",
    "[ OK ] WebRTC data channel open",
  ];
  let frame = 0;
  const t0 = performance.now();

  const draw = () => {
    const t = (performance.now() - t0) / 1000;
    frame++;
    const bg = g.createLinearGradient(0, 0, W, H);
    bg.addColorStop(0, "#0f172a");
    bg.addColorStop(1, `hsl(${(250 + t * 6) % 360} 55% 22%)`);
    g.fillStyle = bg;
    g.fillRect(0, 0, W, H);

    // window
    g.fillStyle = "#020617";
    g.fillRect(90, 90, 820, 500);
    g.fillStyle = "#1e293b";
    g.fillRect(90, 90, 820, 34);
    ["#ef4444", "#f59e0b", "#22c55e"].forEach((col, i) => {
      g.fillStyle = col;
      g.beginPath();
      g.arc(112 + i * 22, 107, 6, 0, 7);
      g.fill();
    });
    g.fillStyle = "#94a3b8";
    g.font = "14px monospace";
    g.fillText("simulated-desktop — terminal", 190, 112);

    if (frame % 40 === 1) {
      lines.push(snippets[Math.floor(Math.random() * snippets.length)]);
      if (lines.length > 17) lines.shift();
    }
    g.font = "18px monospace";
    lines.forEach((l, i) => {
      g.fillStyle = l.startsWith("$") ? "#4ade80" : "#cbd5e1";
      g.fillText(l, 112, 154 + i * 26);
    });
    if (Math.floor(t * 2) % 2 === 0) {
      g.fillStyle = "#4ade80";
      g.fillRect(112, 154 + lines.length * 26 - 16, 10, 20);
    }

    // animated bars (high-motion content so bitrate/fps are visible in stats)
    for (let i = 0; i < 24; i++) {
      const h = 30 + Math.abs(Math.sin(t * 2 + i * 0.5)) * 160;
      g.fillStyle = `hsl(${(i * 14 + t * 40) % 360} 80% 60%)`;
      g.fillRect(950 + (i % 12) * 26, 300 - (i < 12 ? h : 0) + (i < 12 ? 0 : 200), 18, i < 12 ? h : h);
    }

    // taskbar + clock
    g.fillStyle = "#0b1220";
    g.fillRect(0, H - 44, W, 44);
    g.fillStyle = "#e2e8f0";
    g.font = "16px sans-serif";
    g.fillText("● Screego Simulator", 16, H - 16);
    g.fillText(new Date().toLocaleTimeString() + `   frame ${frame}`, W - 230, H - 16);

    // moving mouse cursor
    const mx = 500 + Math.cos(t * 0.8) * 320,
      my = 340 + Math.sin(t * 1.3) * 170;
    g.fillStyle = "#fff";
    g.strokeStyle = "#000";
    g.beginPath();
    g.moveTo(mx, my);
    g.lineTo(mx, my + 20);
    g.lineTo(mx + 6, my + 15);
    g.lineTo(mx + 14, my + 14);
    g.closePath();
    g.fill();
    g.stroke();
  };

  draw();
  const timer = setInterval(draw, 1000 / fps);
  const stream = c.captureStream(fps);
  return {
    stream,
    stop: () => {
      clearInterval(timer);
      stream.getTracks().forEach((t) => t.stop());
    },
  };
}
