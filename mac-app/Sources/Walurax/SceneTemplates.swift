import Foundation

enum SceneTemplates {
    static func html(for sceneKey: String) -> String {
        switch sceneKey {
        case "bokeh":
            return bokehHTML
        case "eclipse":
            return eclipseHTML
        case "nebula":
            return nebulaHTML
        case "lofi_rain":
            return lofiRainHTML
        case "sakura":
            return sakuraHTML
        case "hyperdrive":
            return hyperdriveHTML
        case "plasma":
            return plasmaHTML
        case "magma":
            return magmaHTML
        case "metropolis":
            return metropolisHTML
        case "quantum":
            return quantumHTML
        case "neural":
            return neuralHTML
        case "blackhole":
            return blackholeHTML
        case "jelly":
            return jellyHTML
        case "chrome":
            return chromeHTML
        case "ocean":
            return oceanHTML
        case "synthwave":
            return synthwaveHTML
        case "matrix":
            return matrixHTML
        default:
            return auroraHTML
        }
    }

    private static let sharedControls = """
    let auraPaused = false;
    let auraSpeed = 1.0;
    window.setAuraPaused = (p) => { auraPaused = !!p; };
    window.setAuraSpeed = (s) => { auraSpeed = Math.max(0.2, Math.min(2.5, Number(s) || 1.0)); };
    """

    private static let auroraHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #040712; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    const stars = Array.from({length: 110}, () => ({
      x: Math.random(), y: Math.random() * 0.75,
      r: Math.random() * 1.4 + 0.3, a: Math.random() * 0.7 + 0.2, p: Math.random() * 6.28
    }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.006 * auraSpeed;

      const bg = ctx.createLinearGradient(0, 0, 0, h);
      bg.addColorStop(0, '#030712');
      bg.addColorStop(0.55, '#071326');
      bg.addColorStop(1, '#050b16');
      ctx.fillStyle = bg;
      ctx.fillRect(0, 0, w, h);

      for (const s of stars) {
        const tw = 0.55 + 0.45 * Math.sin(t * 2.2 + s.p);
        ctx.fillStyle = `rgba(226,232,240,${(s.a * tw).toFixed(3)})`;
        ctx.beginPath();
        ctx.arc(s.x * w, s.y * h, s.r, 0, Math.PI * 2);
        ctx.fill();
      }

      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      const bands = [
        { c1: 'rgba(16,185,129,0.22)', c2: 'rgba(56,189,248,0.02)', yOff: 0.32, amp: 0.09, freq: 1.8, phase: 0 },
        { c1: 'rgba(56,189,248,0.20)', c2: 'rgba(139,92,246,0.02)', yOff: 0.40, amp: 0.11, freq: 1.3, phase: 2.1 },
        { c1: 'rgba(167,139,250,0.16)', c2: 'rgba(16,185,129,0.01)', yOff: 0.48, amp: 0.08, freq: 2.2, phase: 4.0 }
      ];
      for (const b of bands) {
        const grad = ctx.createLinearGradient(0, h * (b.yOff - 0.25), 0, h * (b.yOff + 0.35));
        grad.addColorStop(0, 'rgba(0,0,0,0)');
        grad.addColorStop(0.45, b.c1);
        grad.addColorStop(1, b.c2);
        ctx.fillStyle = grad;
        ctx.beginPath();
        ctx.moveTo(0, h);
        for (let x = 0; x <= w; x += 28) {
          const nx = x / w;
          const y = h * b.yOff
            + Math.sin(nx * Math.PI * b.freq + t + b.phase) * h * b.amp
            + Math.cos(nx * Math.PI * (b.freq * 1.7) - t * 0.7) * h * (b.amp * 0.45);
          ctx.lineTo(x, y);
        }
        ctx.lineTo(w, h);
        ctx.closePath();
        ctx.fill();
      }
      ctx.restore();
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let bokehHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #090614; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h;
    const palette = ['#8B5CF6', '#38BDF8', '#F472B6', '#6366F1', '#2DD4BF'];
    const orbs = Array.from({length: 28}, (_, i) => ({
      x: Math.random(), y: Math.random(),
      vx: (Math.random() - 0.5) * 0.00055,
      vy: (Math.random() - 0.5) * 0.00045,
      r: 0.05 + Math.random() * 0.14,
      color: palette[i % palette.length],
      alpha: 0.10 + Math.random() * 0.16
    }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      const bg = ctx.createRadialGradient(w * 0.5, h * 0.4, 0, w * 0.5, h * 0.5, Math.max(w, h) * 0.75);
      bg.addColorStop(0, '#140f2d');
      bg.addColorStop(1, '#06040f');
      ctx.fillStyle = bg;
      ctx.fillRect(0, 0, w, h);

      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      const dim = Math.min(w, h);
      for (const o of orbs) {
        o.x += o.vx * auraSpeed;
        o.y += o.vy * auraSpeed;
        if (o.x < -0.2) o.x = 1.2;
        if (o.x > 1.2) o.x = -0.2;
        if (o.y < -0.2) o.y = 1.2;
        if (o.y > 1.2) o.y = -0.2;
        const cx = o.x * w, cy = o.y * h, rad = o.r * dim;
        const g = ctx.createRadialGradient(cx, cy, 0, cx, cy, rad);
        g.addColorStop(0, o.color + Math.floor(o.alpha * 255).toString(16).padStart(2, '0'));
        g.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = g;
        ctx.beginPath();
        ctx.arc(cx, cy, rad, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let synthwaveHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #090314; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, offset = 0;
    const stars = Array.from({length: 90}, () => ({ x: Math.random(), y: Math.random() * 0.54, r: Math.random() * 1.4 + 0.4 }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      offset = (offset + 0.012 * auraSpeed) % 1;
      const horizon = h * 0.56;

      const sky = ctx.createLinearGradient(0, 0, 0, horizon);
      sky.addColorStop(0, '#090314');
      sky.addColorStop(0.65, '#1d0b3a');
      sky.addColorStop(1, '#5b145c');
      ctx.fillStyle = sky;
      ctx.fillRect(0, 0, w, horizon);

      ctx.fillStyle = 'rgba(255,255,255,0.65)';
      for (const s of stars) {
        ctx.fillRect(s.x * w, s.y * h, s.r, s.r);
      }

      const sunR = Math.min(w, h) * 0.16;
      const sunGrad = ctx.createLinearGradient(0, horizon - sunR * 1.4, 0, horizon);
      sunGrad.addColorStop(0, '#FDE047');
      sunGrad.addColorStop(0.55, '#FB7185');
      sunGrad.addColorStop(1, '#C026D3');
      ctx.save();
      ctx.beginPath();
      ctx.arc(w * 0.5, horizon - sunR * 0.3, sunR, 0, Math.PI * 2);
      ctx.fillStyle = sunGrad;
      ctx.fill();
      ctx.restore();

      const ground = ctx.createLinearGradient(0, horizon, 0, h);
      ground.addColorStop(0, '#140524');
      ground.addColorStop(1, '#05010a');
      ctx.fillStyle = ground;
      ctx.fillRect(0, horizon, w, h - horizon);

      ctx.strokeStyle = 'rgba(244, 114, 182, 0.42)';
      ctx.lineWidth = 1.4;
      for (let i = -14; i <= 14; i++) {
        ctx.beginPath();
        ctx.moveTo(w * 0.5 + i * (w * 0.025), horizon);
        ctx.lineTo(w * 0.5 + i * (w * 0.16), h);
        ctx.stroke();
      }
      ctx.strokeStyle = 'rgba(56, 189, 248, 0.45)';
      for (let i = 0; i < 16; i++) {
        const p = Math.pow((i + offset) / 16, 2.1);
        const y = horizon + p * (h - horizon);
        ctx.beginPath();
        ctx.moveTo(0, y);
        ctx.lineTo(w, y);
        ctx.stroke();
      }
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let matrixHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #020805; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    const chars = '01アイウエオカキクケコサシスセソタチツテトナニヌネノ';
    let w, h, fontSize = 18, cols = 0, drops = [], frame = 0;
    function resize() {
      w = canvas.width = window.innerWidth;
      h = canvas.height = window.innerHeight;
      cols = Math.ceil(w / fontSize);
      drops = Array.from({length: cols}, () => Math.random() * -40);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      frame++;
      if (frame % Math.max(1, Math.round(3 / auraSpeed)) !== 0) return;

      ctx.fillStyle = 'rgba(2, 8, 5, 0.08)';
      ctx.fillRect(0, 0, w, h);
      ctx.font = fontSize + 'px Menlo, monospace';

      for (let i = 0; i < drops.length; i++) {
        const ch = chars[Math.floor(Math.random() * chars.length)];
        const x = i * fontSize;
        const y = drops[i] * fontSize;
        ctx.fillStyle = Math.random() > 0.94 ? '#A7F3D0' : '#10B981';
        ctx.fillText(ch, x, y);
        if (y > h && Math.random() > 0.975) drops[i] = 0;
        drops[i] += 1;
      }
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let eclipseHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #030308; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    const dust = Array.from({length: 130}, () => ({
      angle: Math.random() * Math.PI * 2,
      dist: 0.17 + Math.random() * 0.42,
      speed: (0.0005 + Math.random() * 0.0012) * (Math.random() > 0.5 ? 1 : -1),
      r: 0.6 + Math.random() * 1.5,
      a: 0.25 + Math.random() * 0.65
    }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.01 * auraSpeed;

      const cx = w * 0.5, cy = h * 0.52;
      const dim = Math.min(w, h);
      const moonR = dim * 0.175;

      const bg = ctx.createRadialGradient(cx, cy, moonR * 0.5, cx, cy, dim * 0.85);
      bg.addColorStop(0, '#1a0c06');
      bg.addColorStop(0.45, '#090612');
      bg.addColorStop(1, '#020206');
      ctx.fillStyle = bg;
      ctx.fillRect(0, 0, w, h);

      for (const p of dust) {
        p.angle += p.speed * auraSpeed;
        const x = cx + Math.cos(p.angle) * dim * p.dist;
        const y = cy + Math.sin(p.angle) * dim * p.dist * 0.85;
        ctx.fillStyle = `rgba(255, 224, 185, ${p.a.toFixed(2)})`;
        ctx.beginPath();
        ctx.arc(x, y, p.r, 0, Math.PI * 2);
        ctx.fill();
      }

      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      for (let i = 0; i < 3; i++) {
        const pulse = 1 + 0.035 * Math.sin(t * 1.4 + i * 2.1);
        const outerR = moonR * (1.85 + i * 0.45) * pulse;
        const gx = cx + Math.cos(t * 0.6 + i) * moonR * 0.07;
        const gy = cy + Math.sin(t * 0.5 + i) * moonR * 0.07;
        const corona = ctx.createRadialGradient(gx, gy, moonR * 0.92, gx, gy, outerR);
        corona.addColorStop(0, 'rgba(255, 244, 214, 0.72)');
        corona.addColorStop(0.22, 'rgba(251, 146, 60, 0.34)');
        corona.addColorStop(0.55, 'rgba(192, 38, 211, 0.10)');
        corona.addColorStop(1, 'rgba(0, 0, 0, 0)');
        ctx.fillStyle = corona;
        ctx.beginPath();
        ctx.arc(gx, gy, outerR, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();

      ctx.fillStyle = '#030307';
      ctx.beginPath();
      ctx.arc(cx, cy, moonR, 0, Math.PI * 2);
      ctx.fill();

      ctx.strokeStyle = 'rgba(255, 237, 213, 0.65)';
      ctx.lineWidth = Math.max(1.5, dim * 0.0025);
      ctx.beginPath();
      ctx.arc(cx, cy, moonR, 0, Math.PI * 2);
      ctx.stroke();
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let oceanHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #020916; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    const layers = [
      { y: 0.38, amp: 0.045, freq: 1.6, speed: 0.55, c1: 'rgba(14, 165, 233, 0.20)', c2: 'rgba(2, 132, 199, 0.02)' },
      { y: 0.48, amp: 0.055, freq: 2.1, speed: -0.75, c1: 'rgba(6, 182, 212, 0.24)', c2: 'rgba(15, 23, 42, 0.05)' },
      { y: 0.59, amp: 0.050, freq: 1.4, speed: 0.90, c1: 'rgba(56, 189, 248, 0.26)', c2: 'rgba(3, 105, 161, 0.08)' },
      { y: 0.70, amp: 0.040, freq: 2.6, speed: -0.60, c1: 'rgba(99, 102, 241, 0.22)', c2: 'rgba(2, 6, 23, 0.25)' },
      { y: 0.82, amp: 0.032, freq: 1.9, speed: 0.80, c1: 'rgba(34, 211, 238, 0.18)', c2: 'rgba(2, 6, 23, 0.65)' }
    ];

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.012 * auraSpeed;

      const bg = ctx.createLinearGradient(0, 0, 0, h);
      bg.addColorStop(0, '#020617');
      bg.addColorStop(0.5, '#071b34');
      bg.addColorStop(1, '#020a18');
      ctx.fillStyle = bg;
      ctx.fillRect(0, 0, w, h);

      layers.forEach((l, idx) => {
        const grad = ctx.createLinearGradient(0, h * (l.y - 0.1), 0, h);
        grad.addColorStop(0, l.c1);
        grad.addColorStop(1, l.c2);
        ctx.fillStyle = grad;
        ctx.beginPath();
        ctx.moveTo(0, h);
        for (let x = 0; x <= w; x += 22) {
          const nx = x / w;
          const y = h * l.y
            + Math.sin(nx * Math.PI * l.freq + t * l.speed + idx) * h * l.amp
            + Math.cos(nx * Math.PI * (l.freq * 0.6) - t * l.speed * 0.6) * h * (l.amp * 0.5);
          ctx.lineTo(x, y);
        }
        ctx.lineTo(w, h);
        ctx.closePath();
        ctx.fill();
      });
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let nebulaHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #03020b; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    const stars = Array.from({length: 220}, () => ({
      x: (Math.random() - 0.5) * 2,
      y: (Math.random() - 0.5) * 2,
      z: Math.random()
    }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.008 * auraSpeed;

      ctx.fillStyle = 'rgba(4, 3, 14, 0.34)';
      ctx.fillRect(0, 0, w, h);

      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      const clouds = [
        { x: 0.32 + Math.sin(t * 0.7) * 0.06, y: 0.42, r: 0.42, c: 'rgba(99, 102, 241, 0.10)' },
        { x: 0.68 + Math.cos(t * 0.6) * 0.06, y: 0.55, r: 0.45, c: 'rgba(236, 72, 153, 0.09)' },
        { x: 0.50, y: 0.48 + Math.sin(t * 0.5) * 0.05, r: 0.35, c: 'rgba(56, 189, 248, 0.08)' }
      ];
      const dim = Math.max(w, h);
      for (const cl of clouds) {
        const g = ctx.createRadialGradient(cl.x * w, cl.y * h, 0, cl.x * w, cl.y * h, cl.r * dim);
        g.addColorStop(0, cl.c);
        g.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = g;
        ctx.fillRect(0, 0, w, h);
      }
      ctx.restore();

      const cx = w * 0.5, cy = h * 0.5;
      for (const s of stars) {
        const prevZ = s.z;
        s.z -= 0.0038 * auraSpeed;
        if (s.z <= 0.02) {
          s.x = (Math.random() - 0.5) * 2;
          s.y = (Math.random() - 0.5) * 2;
          s.z = 1;
          continue;
        }
        const sx = cx + (s.x / s.z) * (w * 0.42);
        const sy = cy + (s.y / s.z) * (h * 0.42);
        const px = cx + (s.x / prevZ) * (w * 0.42);
        const py = cy + (s.y / prevZ) * (h * 0.42);
        const alpha = Math.min(1, (1 - s.z) * 1.4);
        ctx.strokeStyle = `rgba(224, 231, 255, ${alpha.toFixed(2)})`;
        ctx.lineWidth = Math.max(0.8, (1 - s.z) * 2.4);
        ctx.beginPath();
        ctx.moveTo(px, py);
        ctx.lineTo(sx, sy);
        ctx.stroke();
      }
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let lofiRainHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #070914; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    const lights = Array.from({length: 22}, (_, i) => ({
      x: Math.random(), y: 0.35 + Math.random() * 0.55,
      r: 0.04 + Math.random() * 0.09,
      c: ['#F59E0B', '#FB7185', '#38BDF8', '#A855F7', '#FDE047'][i % 5],
      p: Math.random() * 6.28
    }));
    const drops = Array.from({length: 140}, () => ({
      x: Math.random(), y: Math.random(),
      len: 14 + Math.random() * 26,
      vy: 0.008 + Math.random() * 0.012,
      a: 0.14 + Math.random() * 0.28
    }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.015 * auraSpeed;

      const bg = ctx.createLinearGradient(0, 0, 0, h);
      bg.addColorStop(0, '#070a19');
      bg.addColorStop(0.6, '#12122b');
      bg.addColorStop(1, '#1a1026');
      ctx.fillStyle = bg;
      ctx.fillRect(0, 0, w, h);

      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      const dim = Math.min(w, h);
      for (const l of lights) {
        const pulse = 0.13 + 0.07 * Math.sin(t + l.p);
        const rad = l.r * dim;
        const g = ctx.createRadialGradient(l.x * w, l.y * h, 0, l.x * w, l.y * h, rad);
        g.addColorStop(0, l.c + Math.floor(pulse * 255).toString(16).padStart(2, '0'));
        g.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = g;
        ctx.beginPath();
        ctx.arc(l.x * w, l.y * h, rad, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();

      ctx.lineWidth = 1.25;
      for (const d of drops) {
        d.y += d.vy * auraSpeed;
        d.x -= d.vy * 0.14 * auraSpeed;
        if (d.y > 1.05) { d.y = -0.05; d.x = Math.random() * 1.15; }
        const x = d.x * w, y = d.y * h;
        ctx.strokeStyle = `rgba(186, 230, 253, ${d.a.toFixed(2)})`;
        ctx.beginPath();
        ctx.moveTo(x, y);
        ctx.lineTo(x - d.len * 0.14, y + d.len);
        ctx.stroke();
      }
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let sakuraHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #14081c; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    const petals = Array.from({length: 65}, () => ({
      x: Math.random(), y: Math.random(),
      s: 4 + Math.random() * 8,
      vx: 0.0005 + Math.random() * 0.0011,
      vy: 0.0007 + Math.random() * 0.0012,
      rot: Math.random() * 6.28,
      vrot: (Math.random() - 0.5) * 0.03,
      a: 0.45 + Math.random() * 0.45
    }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.01 * auraSpeed;

      const bg = ctx.createLinearGradient(0, 0, 0, h);
      bg.addColorStop(0, '#0d0618');
      bg.addColorStop(0.55, '#251034');
      bg.addColorStop(1, '#3b1538');
      ctx.fillStyle = bg;
      ctx.fillRect(0, 0, w, h);

      const moon = ctx.createRadialGradient(w * 0.72, h * 0.28, 0, w * 0.72, h * 0.28, Math.min(w, h) * 0.28);
      moon.addColorStop(0, 'rgba(255, 228, 230, 0.35)');
      moon.addColorStop(0.4, 'rgba(244, 114, 182, 0.14)');
      moon.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.fillStyle = moon;
      ctx.fillRect(0, 0, w, h);

      for (const p of petals) {
        p.x += (p.vx + Math.sin(t + p.rot) * 0.0004) * auraSpeed;
        p.y += p.vy * auraSpeed;
        p.rot += p.vrot * auraSpeed;
        if (p.y > 1.05) { p.y = -0.05; p.x = Math.random(); }
        if (p.x > 1.05) p.x = -0.05;

        ctx.save();
        ctx.translate(p.x * w, p.y * h);
        ctx.rotate(p.rot);
        ctx.fillStyle = `rgba(251, 207, 232, ${p.a.toFixed(2)})`;
        ctx.beginPath();
        ctx.ellipse(0, 0, p.s * 1.4, p.s * 0.75, 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.restore();
      }
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let blackholeHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #020105; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    const particles = Array.from({length: 180}, () => ({
      angle: Math.random() * Math.PI * 2,
      radius: 0.17 + Math.random() * 0.34,
      speed: 0.005 + Math.random() * 0.014,
      size: 0.8 + Math.random() * 2.2,
      hue: 18 + Math.random() * 30
    }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.01 * auraSpeed;

      ctx.fillStyle = 'rgba(3, 2, 7, 0.22)';
      ctx.fillRect(0, 0, w, h);

      const cx = w * 0.5, cy = h * 0.52;
      const dim = Math.min(w, h);
      const holeR = dim * 0.145;

      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      const halo = ctx.createRadialGradient(cx, cy, holeR * 0.9, cx, cy, holeR * 3.1);
      halo.addColorStop(0, 'rgba(255, 247, 237, 0.55)');
      halo.addColorStop(0.25, 'rgba(249, 115, 22, 0.28)');
      halo.addColorStop(0.6, 'rgba(180, 83, 9, 0.08)');
      halo.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.fillStyle = halo;
      ctx.beginPath();
      ctx.arc(cx, cy, holeR * 3.1, 0, Math.PI * 2);
      ctx.fill();

      for (const p of particles) {
        p.angle += p.speed * auraSpeed * (0.28 / p.radius);
        const rx = dim * p.radius * 1.45;
        const ry = dim * p.radius * 0.36;
        const x = cx + Math.cos(p.angle) * rx;
        const y = cy + Math.sin(p.angle) * ry;
        ctx.fillStyle = `hsla(${p.hue}, 96%, 68%, 0.72)`;
        ctx.beginPath();
        ctx.arc(x, y, p.size, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();

      ctx.fillStyle = '#010103';
      ctx.beginPath();
      ctx.arc(cx, cy, holeR, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = 'rgba(255, 237, 213, 0.75)';
      ctx.lineWidth = 2;
      ctx.stroke();
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let jellyHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #010a12; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.014 * auraSpeed;

      ctx.fillStyle = 'rgba(1, 10, 18, 0.16)';
      ctx.fillRect(0, 0, w, h);

      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      for (let r = 0; r < 6; r++) {
        ctx.beginPath();
        const hue = 165 + r * 24 + Math.sin(t * 0.5) * 20;
        ctx.strokeStyle = `hsla(${hue}, 90%, 62%, 0.42)`;
        ctx.lineWidth = 2.5;
        for (let x = 0; x <= w; x += 24) {
          const nx = x / w;
          const y = h * (0.35 + r * 0.06)
            + Math.sin(nx * 5 + t + r * 0.8) * h * 0.11
            + Math.cos(nx * 9 - t * 0.8 + r) * h * 0.04;
          if (x === 0) ctx.moveTo(x, y);
          else ctx.lineTo(x, y);
        }
        ctx.stroke();
      }
      ctx.restore();
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let chromeHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #0a0912; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.009 * auraSpeed;

      const bg = ctx.createLinearGradient(0, 0, w, h);
      bg.addColorStop(0, '#09090f');
      bg.addColorStop(0.5, '#151226');
      bg.addColorStop(1, '#0b0c16');
      ctx.fillStyle = bg;
      ctx.fillRect(0, 0, w, h);

      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      const blobs = [
        { x: 0.3 + Math.sin(t) * 0.16, y: 0.4 + Math.cos(t * 0.8) * 0.14, r: 0.38, c1: 'rgba(226,232,240,0.22)', c2: 'rgba(192,132,252,0.08)' },
        { x: 0.7 + Math.cos(t * 0.9) * 0.15, y: 0.55 + Math.sin(t * 0.7) * 0.14, r: 0.42, c1: 'rgba(56,189,248,0.22)', c2: 'rgba(99,102,241,0.06)' },
        { x: 0.5 + Math.sin(t * 1.2) * 0.12, y: 0.35 + Math.cos(t * 1.1) * 0.12, r: 0.32, c1: 'rgba(244,114,182,0.18)', c2: 'rgba(255,255,255,0.02)' }
      ];
      const dim = Math.max(w, h);
      for (const b of blobs) {
        const g = ctx.createRadialGradient(b.x * w, b.y * h, 0, b.x * w, b.y * h, b.r * dim);
        g.addColorStop(0, b.c1);
        g.addColorStop(0.55, b.c2);
        g.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = g;
        ctx.fillRect(0, 0, w, h);
      }
      ctx.restore();
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let quantumHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #020612; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.015 * auraSpeed;

      ctx.fillStyle = 'rgba(2, 6, 18, 0.22)';
      ctx.fillRect(0, 0, w, h);

      const cx = w * 0.5, cy = h * 0.5;
      const dim = Math.min(w, h);

      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      const coreGlow = ctx.createRadialGradient(cx, cy, 0, cx, cy, dim * 0.34);
      coreGlow.addColorStop(0, 'rgba(34, 211, 238, 0.55)');
      coreGlow.addColorStop(0.35, 'rgba(99, 102, 241, 0.22)');
      coreGlow.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.fillStyle = coreGlow;
      ctx.beginPath();
      ctx.arc(cx, cy, dim * 0.34, 0, Math.PI * 2);
      ctx.fill();

      for (let i = 0; i < 5; i++) {
        ctx.save();
        ctx.translate(cx, cy);
        ctx.rotate(t * (i % 2 === 0 ? 0.55 : -0.45) + i * 0.7);
        const rx = dim * (0.14 + i * 0.055);
        const ry = rx * (0.38 + 0.18 * Math.sin(t + i));
        ctx.strokeStyle = i % 2 === 0 ? 'rgba(34, 211, 238, 0.65)' : 'rgba(168, 85, 247, 0.55)';
        ctx.lineWidth = 2.2;
        ctx.setLineDash([dim * 0.06, dim * 0.025]);
        ctx.beginPath();
        ctx.ellipse(0, 0, rx, ry, 0, 0, Math.PI * 2);
        ctx.stroke();

        const px = Math.cos(t * 2 + i) * rx;
        const py = Math.sin(t * 2 + i) * ry;
        ctx.fillStyle = '#e0f2fe';
        ctx.beginPath();
        ctx.arc(px, py, 4.5, 0, Math.PI * 2);
        ctx.fill();
        ctx.restore();
      }
      ctx.restore();
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let neuralHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #040510; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    const nodes = Array.from({length: 58}, () => ({
      x: Math.random(), y: Math.random(),
      vx: (Math.random() - 0.5) * 0.0009,
      vy: (Math.random() - 0.5) * 0.0009,
      p: Math.random() * 6.28
    }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.015 * auraSpeed;

      const bg = ctx.createLinearGradient(0, 0, w, h);
      bg.addColorStop(0, '#030510');
      bg.addColorStop(0.5, '#090b24');
      bg.addColorStop(1, '#050414');
      ctx.fillStyle = bg;
      ctx.fillRect(0, 0, w, h);

      for (const n of nodes) {
        n.x += n.vx * auraSpeed;
        n.y += n.vy * auraSpeed;
        if (n.x < 0 || n.x > 1) n.vx *= -1;
        if (n.y < 0 || n.y > 1) n.vy *= -1;
      }

      const maxD = Math.min(w, h) * 0.22;
      for (let i = 0; i < nodes.length; i++) {
        const a = nodes[i], ax = a.x * w, ay = a.y * h;
        for (let j = i + 1; j < nodes.length; j++) {
          const b = nodes[j], bx = b.x * w, by = b.y * h;
          const d = Math.hypot(ax - bx, ay - by);
          if (d < maxD) {
            const alpha = (1 - d / maxD) * 0.42;
            ctx.strokeStyle = `rgba(99, 102, 241, ${alpha.toFixed(2)})`;
            ctx.lineWidth = 1.2;
            ctx.beginPath();
            ctx.moveTo(ax, ay);
            ctx.lineTo(bx, by);
            ctx.stroke();
          }
        }
        const pulse = 0.55 + 0.45 * Math.sin(t * 2 + a.p);
        ctx.fillStyle = `rgba(56, 189, 248, ${pulse.toFixed(2)})`;
        ctx.beginPath();
        ctx.arc(ax, ay, 2.8, 0, Math.PI * 2);
        ctx.fill();
      }
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let hyperdriveHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #02010a; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    const palette = ['#22d3ee', '#818cf8', '#f472b6', '#38bdf8', '#facc15'];
    const streaks = Array.from({length: 280}, (_, i) => ({
      a: Math.random() * Math.PI * 2,
      z: Math.random(),
      spd: 0.008 + Math.random() * 0.018,
      c: palette[i % palette.length]
    }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.02 * auraSpeed;
      ctx.fillStyle = 'rgba(2, 1, 10, 0.24)';
      ctx.fillRect(0, 0, w, h);

      const cx = w * 0.5 + Math.sin(t * 0.6) * w * 0.03;
      const cy = h * 0.5 + Math.cos(t * 0.5) * h * 0.03;
      const maxR = Math.hypot(w, h) * 0.65;

      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      const glow = ctx.createRadialGradient(cx, cy, 0, cx, cy, maxR * 0.45);
      glow.addColorStop(0, 'rgba(56,189,248,0.35)');
      glow.addColorStop(0.4, 'rgba(168,85,247,0.16)');
      glow.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.fillStyle = glow;
      ctx.fillRect(0, 0, w, h);

      for (const s of streaks) {
        const prevZ = s.z;
        s.z += s.spd * auraSpeed;
        if (s.z >= 1) { s.z = 0.02; s.a = Math.random() * Math.PI * 2; continue; }
        const r1 = Math.pow(prevZ, 2.3) * maxR;
        const r2 = Math.pow(s.z, 2.3) * maxR;
        ctx.strokeStyle = s.c;
        ctx.globalAlpha = Math.min(1, s.z * 1.3);
        ctx.lineWidth = 0.8 + s.z * 3.4;
        ctx.beginPath();
        ctx.moveTo(cx + Math.cos(s.a) * r1, cy + Math.sin(s.a) * r1);
        ctx.lineTo(cx + Math.cos(s.a) * r2, cy + Math.sin(s.a) * r2);
        ctx.stroke();
      }
      ctx.restore();
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let plasmaHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #05020f; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function drawBolt(x1, y1, x2, y2, disp, color) {
      if (disp < 8) {
        ctx.strokeStyle = color;
        ctx.beginPath(); ctx.moveTo(x1, y1); ctx.lineTo(x2, y2); ctx.stroke();
        return;
      }
      const mx = (x1 + x2) * 0.5 + (Math.random() - 0.5) * disp;
      const my = (y1 + y2) * 0.5 + (Math.random() - 0.5) * disp;
      drawBolt(x1, y1, mx, my, disp * 0.55, color);
      drawBolt(mx, my, x2, y2, disp * 0.55, color);
    }

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.02 * auraSpeed;

      ctx.fillStyle = 'rgba(5, 2, 16, 0.22)';
      ctx.fillRect(0, 0, w, h);

      const cx = w * 0.5, cy = h * 0.5;
      const dim = Math.min(w, h);
      ctx.save();
      ctx.globalCompositeOperation = 'screen';

      const g = ctx.createRadialGradient(cx, cy, 0, cx, cy, dim * 0.52);
      g.addColorStop(0, 'rgba(192, 132, 252, 0.35)');
      g.addColorStop(0.45, 'rgba(56, 189, 248, 0.16)');
      g.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.fillStyle = g;
      ctx.fillRect(0, 0, w, h);

      if (Math.random() < 0.45) {
        for (let i = 0; i < 4; i++) {
          const ang = t * 1.4 + i * (Math.PI * 0.5) + (Math.random() - 0.5) * 0.5;
          const ex = cx + Math.cos(ang) * dim * 0.48;
          const ey = cy + Math.sin(ang) * dim * 0.48;
          ctx.lineWidth = 2.0;
          ctx.shadowColor = i % 2 === 0 ? '#22d3ee' : '#e879f9';
          ctx.shadowBlur = 14;
          drawBolt(cx, cy, ex, ey, dim * 0.14, i % 2 === 0 ? 'rgba(103,232,249,0.85)' : 'rgba(232,121,249,0.85)');
        }
      }
      ctx.restore();
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let magmaHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #0c0302; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    const embers = Array.from({length: 110}, () => ({
      x: Math.random(), y: Math.random(),
      vy: 0.0012 + Math.random() * 0.0032,
      vx: (Math.random() - 0.5) * 0.0008,
      r: 1.2 + Math.random() * 2.8,
      p: Math.random() * 6.28
    }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.014 * auraSpeed;

      const bg = ctx.createLinearGradient(0, 0, 0, h);
      bg.addColorStop(0, '#090202');
      bg.addColorStop(0.55, '#260604');
      bg.addColorStop(1, '#5c1104');
      ctx.fillStyle = bg;
      ctx.fillRect(0, 0, w, h);

      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      for (let i = 0; i < 4; i++) {
        const yBase = h * (0.62 + i * 0.09);
        const grad = ctx.createLinearGradient(0, yBase - 80, 0, h);
        grad.addColorStop(0, i % 2 === 0 ? 'rgba(249,115,22,0.34)' : 'rgba(239,68,68,0.30)');
        grad.addColorStop(1, 'rgba(250,204,21,0.06)');
        ctx.fillStyle = grad;
        ctx.beginPath();
        ctx.moveTo(0, h);
        for (let x = 0; x <= w; x += 26) {
          const nx = x / w;
          const y = yBase + Math.sin(nx * 5 + t + i) * 32 + Math.cos(nx * 9 - t * 0.8) * 14;
          ctx.lineTo(x, y);
        }
        ctx.lineTo(w, h);
        ctx.closePath();
        ctx.fill();
      }

      for (const e of embers) {
        e.y -= e.vy * auraSpeed;
        e.x += (e.vx + Math.sin(t * 2 + e.p) * 0.0005) * auraSpeed;
        if (e.y < -0.05) { e.y = 1.05; e.x = Math.random(); }
        const glow = 0.5 + 0.5 * Math.sin(t * 4 + e.p);
        ctx.fillStyle = `rgba(253, 186, 116, ${glow.toFixed(2)})`;
        ctx.beginPath();
        ctx.arc(e.x * w, e.y * h, e.r, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();
    }
    draw();
    </script>
    </body>
    </html>
    """

    private static let metropolisHTML = """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #060312; }
      canvas { display: block; width: 100vw; height: 100vh; }
    </style>
    </head>
    <body>
    <canvas id="c"></canvas>
    <script>
    \(sharedControls)
    const canvas = document.getElementById('c');
    const ctx = canvas.getContext('2d');
    let w, h, t = 0;
    const towers = Array.from({length: 28}, (_, i) => ({
      x: i / 28,
      bw: 0.026 + (i % 4) * 0.011,
      bh: 0.16 + ((i * 37) % 45) / 100,
      c: i % 3 === 0 ? '#22d3ee' : (i % 3 === 1 ? '#f472b6' : '#a855f7')
    }));
    const traffic = Array.from({length: 26}, (_, i) => ({
      x: Math.random(),
      y: 0.62 + Math.random() * 0.25,
      vx: (i % 2 === 0 ? 1 : -1) * (0.002 + Math.random() * 0.005),
      c: i % 2 === 0 ? '#22d3ee' : '#fb7185'
    }));
    function resize() {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.width = Math.floor(window.innerWidth * dpr);
      h = canvas.height = Math.floor(window.innerHeight * dpr);
    }
    window.addEventListener('resize', resize);
    resize();

    function draw() {
      requestAnimationFrame(draw);
      if (auraPaused) return;
      t += 0.012 * auraSpeed;

      const sky = ctx.createLinearGradient(0, 0, 0, h);
      sky.addColorStop(0, '#04020d');
      sky.addColorStop(0.5, '#190830');
      sky.addColorStop(0.82, '#3b0b3f');
      sky.addColorStop(1, '#090314');
      ctx.fillStyle = sky;
      ctx.fillRect(0, 0, w, h);

      // Sweeping sci-fi searchlights
      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      for (let i = 0; i < 3; i++) {
        const bx = w * (0.22 + i * 0.28);
        const angle = -Math.PI * 0.5 + Math.sin(t * 0.7 + i * 2) * 0.38;
        const grad = ctx.createLinearGradient(bx, h * 0.85, bx + Math.cos(angle) * h, h * 0.85 + Math.sin(angle) * h);
        grad.addColorStop(0, i === 1 ? 'rgba(244,114,182,0.22)' : 'rgba(34,211,238,0.22)');
        grad.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = grad;
        ctx.beginPath();
        ctx.moveTo(bx - 12, h * 0.88);
        ctx.lineTo(bx + Math.cos(angle - 0.06) * h * 1.1, h * 0.88 + Math.sin(angle - 0.06) * h * 1.1);
        ctx.lineTo(bx + Math.cos(angle + 0.06) * h * 1.1, h * 0.88 + Math.sin(angle + 0.06) * h * 1.1);
        ctx.closePath();
        ctx.fill();
      }
      ctx.restore();

      // Skyline towers + neon trims
      for (const tw of towers) {
        const x = tw.x * w, bw = tw.bw * w, bh = tw.bh * h, y = h - bh;
        ctx.fillStyle = '#070412';
        ctx.fillRect(x, y, bw, bh);
        ctx.fillStyle = tw.c;
        ctx.globalAlpha = 0.55 + 0.35 * Math.sin(t * 2 + tw.x * 10);
        ctx.fillRect(x + 2, y + 4, bw - 4, 2.5);
        ctx.globalAlpha = 1;
      }

      // Flying neon traffic trails
      ctx.save();
      ctx.globalCompositeOperation = 'screen';
      for (const tr of traffic) {
        tr.x += tr.vx * auraSpeed;
        if (tr.x > 1.1) tr.x = -0.1;
        if (tr.x < -0.1) tr.x = 1.1;
        ctx.strokeStyle = tr.c;
        ctx.lineWidth = 2.2;
        ctx.beginPath();
        ctx.moveTo(tr.x * w, tr.y * h);
        ctx.lineTo((tr.x - tr.vx * 8) * w, tr.y * h);
        ctx.stroke();
      }
      ctx.restore();
    }
    draw();
    </script>
    </body>
    </html>
    """
}
