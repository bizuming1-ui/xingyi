/**
 * A synthetic "desktop" rendered to a canvas and captured as a MediaStream. It lets you test the
 * full WebRTC pipeline (offer/answer/ICE, codecs, bitrate) without sharing a real screen.
 */
export type SimStyle = "terminal" | "browser";

export function createSimDesktop(fps = 30, style: SimStyle = "terminal"): { stream: MediaStream; stop: () => void } {
  const W = 1280,
    H = 720;
  const c = document.createElement("canvas");
  c.width = W;
  c.height = H;
  const g = c.getContext("2d")!;
  if (style === "browser") return runSimBrowser(c, g, fps);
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

/**
 * "Browser simulator": a fake desktop with a browser window that types a search query, shows
 * results and scrolls them - what a real slave looks like while it works, without needing a
 * second computer. Used by the host wall's "add simulated slave" button.
 */
function runSimBrowser(c: HTMLCanvasElement, g: CanvasRenderingContext2D, fps: number): { stream: MediaStream; stop: () => void } {
  const W = c.width,
    H = c.height;
  const FONT = "'Microsoft YaHei','PingFang SC','Noto Sans CJK SC',sans-serif";
  const queries = ["江门职业技术学院", "WebRTC screen sharing", "Rust async runtime", "Python asyncio tutorial"];
  const results = [
    ["官方网站 - 首页", "www.example.edu.cn", "学院概况、招生就业、校园生活与最新通知,欢迎访问官方网站了解更多信息。"],
    ["百科 - 简介与历史", "baike.example.com/item", "创办时间、办学规模、专业设置和历史沿革,图文并茂的详细介绍。"],
    ["招生信息网 - 专业目录", "zs.example.com", "今年招生专业、分数线、报考指南和常见问题解答一站式查询。"],
    ["地图 - 位置与公交路线", "map.example.com", "查看地址、周边交通、地铁与公交路线,支持导航与全景街景。"],
    ["贴吧 - 学生交流社区", "tieba.example.com", "在校生与毕业生分享学习、生活与就业经验,欢迎提问交流。"],
  ];
  const t0 = performance.now();
  let frame = 0;
  const rr = (x: number, y: number, w: number, h: number, r: number) => {
    g.beginPath();
    g.moveTo(x + r, y);
    g.arcTo(x + w, y, x + w, y + h, r);
    g.arcTo(x + w, y + h, x, y + h, r);
    g.arcTo(x, y + h, x, y, r);
    g.arcTo(x, y, x + w, y, r);
    g.closePath();
  };

  const draw = () => {
    const t = (performance.now() - t0) / 1000;
    frame++;
    const bg = g.createLinearGradient(0, 0, W, H);
    bg.addColorStop(0, "#1e293b");
    bg.addColorStop(1, `hsl(${(215 + t * 4) % 360} 50% 26%)`);
    g.fillStyle = bg;
    g.fillRect(0, 0, W, H);

    // window frame + tabs
    g.fillStyle = "#dee1e6";
    g.fillRect(40, 20, W - 80, 44);
    g.fillStyle = "#fff";
    rr(52, 30, 220, 34, 8);
    g.fill();
    g.fillStyle = "#e8eaed";
    rr(278, 34, 190, 28, 8);
    g.fill();
    g.fillStyle = "#202124";
    g.font = `14px ${FONT}`;
    g.fillText("搜索 - 模拟浏览器", 68, 52);
    g.fillStyle = "#5f6368";
    g.fillText("Xingyi 星驿", 296, 52);
    [W - 130, W - 100, W - 70].forEach((x, i) => g.fillText(["–", "□", "✕"][i], x, 50));

    // toolbar + address bar
    g.fillStyle = "#fff";
    g.fillRect(40, 64, W - 80, 44);
    g.fillStyle = "#5f6368";
    g.font = `22px ${FONT}`;
    g.fillText("‹   ›   ⟳", 56, 94);
    g.fillStyle = "#f1f3f4";
    rr(180, 72, W - 360, 28, 14);
    g.fill();

    const cycleOf = (q: string) => q.length / 6 + 1.2 + 6;
    let acc = 0;
    let qi = 0;
    const total = queries.reduce((a, q) => a + cycleOf(q), 0);
    let tt = t % total;
    for (; qi < queries.length; qi++) {
      const len = cycleOf(queries[qi]);
      if (tt < len + acc) break;
      acc += len;
    }
    qi = Math.min(qi, queries.length - 1);
    const q = queries[qi];
    const local = tt - acc;
    const typed = Math.min(q.length, Math.floor(local * 6));
    const showResults = local > q.length / 6 + 1.2;
    const shown = q.slice(0, typed);

    g.fillStyle = "#188038";
    g.font = `14px ${FONT}`;
    g.fillText("🔒", 196, 92);
    g.fillStyle = "#202124";
    g.fillText(showResults ? `https://www.search.example/s?wd=${encodeURIComponent(q).slice(0, 48)}` : "https://www.search.example/", 222, 92);

    // page
    g.fillStyle = "#fff";
    g.fillRect(40, 108, W - 80, 560 - 4);
    g.save();
    g.beginPath();
    g.rect(40, 108, W - 80, 556);
    g.clip();
    const caret = Math.floor(t * 2) % 2 === 0 ? "│" : "";
    if (!showResults) {
      g.textAlign = "center";
      g.font = `bold 64px ${FONT}`;
      "搜索".split("").forEach((ch, i) => {
        g.fillStyle = ["#2932e1", "#e8453c"][i % 2];
        g.fillText(ch, W / 2 - 40 + i * 80, 290);
      });
      g.textAlign = "left";
      g.strokeStyle = "#4e6ef2";
      g.lineWidth = 2;
      rr(W / 2 - 330, 330, 560, 48, 24);
      g.stroke();
      g.fillStyle = "#4e6ef2";
      rr(W / 2 + 240, 330, 100, 48, 24);
      g.fill();
      g.fillStyle = "#fff";
      g.font = `18px ${FONT}`;
      g.fillText("搜索一下", W / 2 + 254, 361);
      g.fillStyle = "#202124";
      g.font = `20px ${FONT}`;
      g.fillText(shown + caret, W / 2 - 308, 361);
    } else {
      const scroll = Math.min(140, Math.max(0, (local - q.length / 6 - 2.4) * 40));
      results.forEach((r, i) => {
        const y = 215 + i * 112 - scroll;
        g.fillStyle = "#2440b3";
        g.font = `20px ${FONT}`;
        g.fillText(`${r[0]} - ${q.slice(0, 14)}`, 180, y);
        g.fillStyle = "#188038";
        g.font = `14px ${FONT}`;
        g.fillText(r[1], 180, y + 24);
        g.fillStyle = "#4d5156";
        g.font = `15px ${FONT}`;
        g.fillText(r[2], 180, y + 50);
      });
      // sticky search bar drawn last so scrolled results slide underneath it
      g.fillStyle = "#fff";
      g.fillRect(40, 108, W - 80, 76);
      g.strokeStyle = "#4e6ef2";
      g.lineWidth = 2;
      rr(180, 128, 640, 40, 20);
      g.stroke();
      g.fillStyle = "#202124";
      g.font = `18px ${FONT}`;
      g.fillText(q, 202, 154);
    }
    g.restore();

    // taskbar
    g.fillStyle = "#0b1220";
    g.fillRect(0, H - 44, W, 44);
    g.fillStyle = "#e2e8f0";
    g.font = "16px sans-serif";
    g.fillText("● Simulated browser (从机模拟器)", 16, H - 16);
    g.fillText(new Date().toLocaleTimeString() + `   frame ${frame}`, W - 230, H - 16);

    // mouse cursor: glides to the search button, then wanders over the results
    const mx = showResults ? 400 + Math.cos(t * 0.9) * 260 : W / 2 + 290 - Math.max(0, 1 - local / 1.5) * 300;
    const my = showResults ? 330 + Math.sin(t * 1.1) * 120 : 356;
    g.fillStyle = "#fff";
    g.strokeStyle = "#000";
    g.lineWidth = 1;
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
