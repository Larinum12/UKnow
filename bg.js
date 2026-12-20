"use strict";
/* Uknow sky: twinkling stars + an adras silk ribbon that runs down the whole page,
   with circuit "wires" woven through it. WebGL 1, no dependencies.
   The ribbon calms down behind every block marked [data-calm], so text stays readable. */
(() => {
  const canvas = document.querySelector(".sky");
  if (!canvas) return;
  // starts once the page has loaded and the browser is idle, so the first screen paints without waiting for WebGL
  const run = () => {
  const gl = canvas.getContext("webgl", { alpha: true, premultipliedAlpha: true, antialias: true, depth: true, powerPreference: "low-power" });
  if (!gl) { canvas.remove(); return; }

  const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const small = () => window.innerWidth < 760;
  const MAX_CALM = 16;

  /* ---------- shaders ---------- */
  // 1 inside a text block, fading to 0 about 40 px outside it
  const CALM = `
    uniform vec4 u_calm[${MAX_CALM}]; uniform float u_calmN;
    float calmAt(vec2 p) {
      float c = 0.0;
      for (int i = 0; i < ${MAX_CALM}; i++) {
        if (float(i) >= u_calmN) break;
        vec4 r = u_calm[i];
        vec2 q = abs(p - (r.xy + r.zw * 0.5)) - r.zw * 0.5;
        float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
        c = max(c, 1.0 - smoothstep(-4.0, 40.0, d));
      }
      return c;
    }`;
  const STAR_VS = `
    attribute vec4 a_star;   // x, y (0..1), size px, parallax depth
    attribute vec4 a_meta;   // phase, speed, color index, big
    uniform vec2 u_res; uniform float u_scroll; uniform float u_time; uniform float u_dpr;
    varying float v_tw; varying float v_big; varying vec3 v_col; varying float v_dim;
    ${CALM}
    void main() {
      float y = fract(a_star.y - u_scroll * a_star.w / u_res.y);
      gl_Position = vec4(a_star.x * 2.0 - 1.0, 1.0 - y * 2.0, 0.0, 1.0);
      gl_PointSize = a_star.z * u_dpr;
      v_tw = 0.5 + 0.5 * sin(u_time * a_meta.y + a_meta.x);
      v_big = a_meta.w;
      v_col = a_meta.z < 0.5 ? vec3(1.0, 0.97, 0.9) : (a_meta.z < 1.5 ? vec3(0.95, 0.8, 0.5) : vec3(0.55, 0.95, 0.92));
      // stars dim behind text as well
      v_dim = mix(1.0, 0.22, calmAt(vec2(a_star.x * u_res.x, y * u_res.y)));
    }`;
  const STAR_FS = `
    precision mediump float;
    varying float v_tw; varying float v_big; varying vec3 v_col; varying float v_dim;
    void main() {
      vec2 p = gl_PointCoord * 2.0 - 1.0;
      float d = length(p);
      float core = smoothstep(1.0, 0.0, d); core *= core;
      float cross = (max(0.0, 1.0 - abs(p.x) * 7.0) * max(0.0, 1.0 - abs(p.y)) +
                     max(0.0, 1.0 - abs(p.y) * 7.0) * max(0.0, 1.0 - abs(p.x))) * v_big;
      float a = clamp(core + cross * 0.7, 0.0, 1.0) * (0.18 + 0.82 * v_tw * v_tw) * v_dim;
      gl_FragColor = vec4(v_col * a, a);
    }`;
  const RIB_VS = `
    attribute vec3 a_pos; attribute vec2 a_uv; attribute float a_shade;
    uniform vec2 u_res;
    varying vec2 v_uv; varying float v_shade; varying float v_sx;
    void main() {
      v_sx = a_pos.x / u_res.x;
      gl_Position = vec4(a_pos.x / u_res.x * 2.0 - 1.0, 1.0 - a_pos.y / u_res.y * 2.0, a_pos.z, 1.0);
      v_uv = a_uv; v_shade = a_shade;
    }`;
  const RIB_FS = `
    precision highp float;
    varying vec2 v_uv; varying float v_shade; varying float v_sx;
    uniform float u_time; uniform float u_alpha; uniform float u_mode; uniform float u_seed;
    uniform float u_threads; uniform float u_fine; uniform float u_sideMin;
    uniform float u_dpr; uniform float u_hpx;
    ${CALM}
    float hash(float n) { return fract(sin(n) * 43758.5453); }
    // adras colours pulled toward the site's palette: lapis, terra, deep teal, gold
    const vec3 LAPIS = vec3(0.07, 0.13, 0.38);
    const vec3 BLUE = vec3(0.14, 0.27, 0.62);
    const vec3 CRIMSON = vec3(0.6, 0.17, 0.13);
    const vec3 EMERALD = vec3(0.05, 0.36, 0.35);
    const vec3 YELLOW = vec3(0.9, 0.74, 0.38);
    const vec3 CREAM = vec3(0.94, 0.89, 0.79);
    const vec3 GOLD = vec3(0.86, 0.68, 0.3);
    const vec3 TURQ = vec3(0.2, 0.9, 0.86);
    const vec3 NAVY = vec3(0.025, 0.04, 0.11);
    const vec3 SIGNAL = vec3(0.72, 0.82, 0.62);

    vec3 circuit(float u, float bv) {
      vec3 col = NAVY;
      for (int i = 0; i < 3; i++) {
        float k = float(i);
        float p = fract(u * 0.5 + k * 0.31);
        float base = 0.22 + 0.28 * k;
        float jog = 0.13 * (smoothstep(0.38, 0.46, p) - smoothstep(0.84, 0.92, p)) * (mod(k, 2.0) < 0.5 ? 1.0 : -1.0);
        float d = abs(bv - base - jog);
        float line = smoothstep(0.065, 0.025, d);
        float via = smoothstep(0.11, 0.06, length(vec2((p - 0.2) * 5.0, bv - base)));
        float pulse = pow(max(0.0, 1.0 - abs(fract(u * 0.22 - u_time * 0.32 + k * 0.29) - 0.5) * 14.0), 2.0);
        col = mix(col, GOLD, max(line, via));
        col += SIGNAL * pulse * line * 1.5;
      }
      return col;
    }

    void main() {
      float u = v_uv.x, v = v_uv.y;
      vec3 col;
      vec2 px = vec2(gl_FragCoord.x, u_hpx - gl_FragCoord.y) / u_dpr;
      float calm = calmAt(px);
      // a little quieter over the central column, rich in the gutters
      float side = mix(u_sideMin, 1.0, smoothstep(0.2, 0.44, abs(v_sx - 0.5)));
      if (u_mode < 0.5) {
        float thread = floor(v * u_threads);
        float jit = (hash(thread) - 0.5) * 0.11 + (hash(thread * 1.7 + floor(u * 5.0)) - 0.5) * 0.035;
        float uu = u + jit;
        float bands = 5.0;
        float bi = floor(v * bands);
        float bv = fract(v * bands);
        float cell = fract(uu * 0.9 + bi * 0.37);
        float dmd = abs(cell - 0.5) * 2.0 * 0.95 + abs(bv - 0.5) * 2.0;
        vec3 b0 = LAPIS, c1 = CRIMSON, c2 = CREAM, c3 = YELLOW;
        if (bi > 0.5) { b0 = CREAM; c1 = BLUE; c2 = EMERALD; c3 = YELLOW; }
        if (bi > 2.5) { b0 = vec3(0.03, 0.24, 0.23); c1 = YELLOW; c2 = CRIMSON; c3 = CREAM; }
        if (bi > 3.5) { b0 = vec3(0.42, 0.12, 0.09); c1 = BLUE; c2 = CREAM; c3 = LAPIS; }
        col = b0;
        if (dmd < 1.18) col = c1;
        if (dmd < 0.8) col = c2;
        if (dmd < 0.42) col = c3;
        if (bi > 1.5 && bi < 2.5) col = circuit(u, bv);
        col *= 0.9 + 0.1 * sin(v * u_fine);
        col = mix(vec3(dot(col, vec3(0.3, 0.55, 0.15))), col, 0.82);
        float edge = min(v, 1.0 - v);
        col = mix(col, GOLD, smoothstep(0.035, 0.02, edge));
        float s = abs(v_shade);
        float back = step(v_shade, 0.0);
        col *= (0.32 + 0.68 * s) * (1.0 - back * 0.4);
        float sheen = pow(max(0.0, sin(u * 0.7 - u_time * 0.8 + v_shade * 2.2)), 14.0) * s;
        col += vec3(1.0, 0.88, 0.66) * sheen * 0.45;
        float al = u_alpha * side * mix(1.0, 0.11, calm);
        gl_FragColor = vec4(col * al, al);
      } else {
        float core = exp(-pow((v - 0.5) * 11.0, 2.0));
        float glow = exp(-pow((v - 0.5) * 3.2, 2.0)) * 0.3;
        float pulse = pow(max(0.0, 1.0 - abs(fract(u * 0.05 - u_time * 0.22 + u_seed) - 0.5) * 18.0), 2.0);
        col = mix(GOLD, mix(GOLD, TURQ, 0.45), pulse);
        float a = (core * (0.75 + pulse) + glow * (0.6 + pulse * 1.5)) * u_alpha * mix(0.6, 1.0, side) * mix(1.0, 0.24, calm);
        gl_FragColor = vec4(col * a, a);
      }
    }`;

  function compile(vs, fs) {
    const p = gl.createProgram();
    for (const [type, src] of [[gl.VERTEX_SHADER, vs], [gl.FRAGMENT_SHADER, fs]]) {
      const s = gl.createShader(type);
      gl.shaderSource(s, src);
      gl.compileShader(s);
      if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s));
      gl.attachShader(p, s);
    }
    gl.linkProgram(p);
    if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(p));
    return p;
  }

  let starProg, ribProg;
  try {
    starProg = compile(STAR_VS, STAR_FS);
    ribProg = compile(RIB_VS, RIB_FS);
  } catch (err) {
    canvas.remove();
    return;
  }
  const loc = (p, n) => gl.getUniformLocation(p, n);
  const S = { star: gl.getAttribLocation(starProg, "a_star"), meta: gl.getAttribLocation(starProg, "a_meta"),
    res: loc(starProg, "u_res"), scroll: loc(starProg, "u_scroll"), time: loc(starProg, "u_time"), dpr: loc(starProg, "u_dpr"),
    calm: loc(starProg, "u_calm"), calmN: loc(starProg, "u_calmN") };
  const R = { pos: gl.getAttribLocation(ribProg, "a_pos"), uv: gl.getAttribLocation(ribProg, "a_uv"), shade: gl.getAttribLocation(ribProg, "a_shade"),
    res: loc(ribProg, "u_res"), time: loc(ribProg, "u_time"), alpha: loc(ribProg, "u_alpha"), mode: loc(ribProg, "u_mode"), seed: loc(ribProg, "u_seed"),
    threads: loc(ribProg, "u_threads"), fine: loc(ribProg, "u_fine"), sideMin: loc(ribProg, "u_sideMin"),
    calm: loc(ribProg, "u_calm"), calmN: loc(ribProg, "u_calmN"), dpr: loc(ribProg, "u_dpr"), hpx: loc(ribProg, "u_hpx") };

  /* ---------- text blocks the ribbon should stay quiet behind ---------- */
  let calmDoc = [], headH = 0;
  const calmBuf = new Float32Array(MAX_CALM * 4);
  const header = document.querySelector(".header");
  function measureCalm() {
    const sy = window.scrollY;
    headH = header ? header.getBoundingClientRect().height : 0;
    calmDoc = Array.from(document.querySelectorAll("[data-calm]"), (el) => {
      const r = el.getBoundingClientRect();
      return [r.left, r.top + sy, r.width, r.height];
    }).filter((r) => r[2] > 0 && r[3] > 0);
  }
  function calmFor(scroll) {
    let n = 0;
    // the fixed header comes first: the sky stays quiet behind the logo, menu and language switch
    if (headH) { calmBuf[0] = 0; calmBuf[1] = 0; calmBuf[2] = W; calmBuf[3] = headH; n = 1; }
    for (const r of calmDoc) {
      const y = r[1] - scroll;
      if (y + r[3] < -60 || y > H + 60) continue;
      calmBuf[n * 4] = r[0]; calmBuf[n * 4 + 1] = y; calmBuf[n * 4 + 2] = r[2]; calmBuf[n * 4 + 3] = r[3];
      if (++n >= MAX_CALM) break;
    }
    return n;
  }

  /* ---------- stars ---------- */
  const starBuf = gl.createBuffer();
  let starCount = 0;
  function makeStars() {
    starCount = small() ? 150 : 280;
    const data = new Float32Array(starCount * 8);
    for (let i = 0; i < starCount; i++) {
      const big = Math.random() < 0.06 ? 1 : 0;
      const r = Math.random();
      data.set([
        Math.random(), Math.random(), big ? 9 + Math.random() * 6 : 1.4 + Math.random() * 2.4, 0.04 + Math.random() * 0.16,
        Math.random() * 6.283, 0.6 + Math.random() * 2.2, r < 0.74 ? 0 : r < 0.97 ? 1 : 2, big,
      ], i * 8);
    }
    gl.bindBuffer(gl.ARRAY_BUFFER, starBuf);
    gl.bufferData(gl.ARRAY_BUFFER, data, gl.STATIC_DRAW);
  }

  /* ---------- ribbon geometry ---------- */
  const ribBuf = gl.createBuffer();
  const STRIDE = 6; // x, y, z, u, v, shade
  let verts = new Float32Array(0);
  let W = 0, H = 0, PH = 0, dpr = 1;

  function pathX(yp, t) {
    // lingers in the side gutters and crosses the page quickly, so text stays readable.
    // PH is the tallest viewport seen at this width: the path no longer jumps when a phone's address bar hides.
    const amp = small() ? 0.5 : 0.43;
    const s = Math.tanh(2.4 * Math.sin(yp / (PH * 1.75) * 6.283 + 0.9)) / Math.tanh(2.4);
    return W * (0.5 + amp * s + 0.025 * Math.sin(yp / (PH * 0.62) * 6.283 + t * 0.22));
  }

  // fills `out` from offset with a triangle strip; returns vertex count
  function strip(out, offset, scroll, t, opts) {
    const step = small() ? 12 : 11;
    const y0 = scroll - 160, y1 = scroll + H + 160;
    const halfW = opts.halfW;
    let n = 0;
    for (let yp = y0; yp <= y1 + step; yp += step) {
      const x = pathX(yp, t), xa = pathX(yp - 2, t), xb = pathX(yp + 2, t);
      let tx = xb - xa, ty = 4;
      const len = Math.hypot(tx, ty); tx /= len; ty /= len;
      const nx = -ty, ny = tx;
      const theta = yp / (PH * 0.85) * 3.6 + 0.9 * Math.sin(yp / 640 + t * 0.35);
      const eff = Math.cos(theta);
      const u = yp / (halfW * 2.4) - t * 0.12;
      let cx = x, cy = yp - scroll, z = 0, w = halfW * eff;
      if (opts.wire) {
        const ph = yp / (halfW * 3.2) + opts.phase + t * 0.5;
        const off = halfW * Math.abs(eff) * 1.3 * Math.sin(ph);
        cx += nx * off; cy += ny * off;
        z = -0.4 * Math.cos(ph) * Math.sign(eff || 1);
        w = opts.wire;
      }
      const i = offset + n * STRIDE * 2;
      out[i] = cx - nx * w; out[i + 1] = cy - ny * w; out[i + 2] = z; out[i + 3] = u; out[i + 4] = 0; out[i + 5] = eff;
      out[i + 6] = cx + nx * w; out[i + 7] = cy + ny * w; out[i + 8] = z; out[i + 9] = u; out[i + 10] = 1; out[i + 11] = eff;
      n++;
    }
    return n * 2;
  }

  let lastW = -1;
  function resize() {
    const widthChanged = window.innerWidth !== lastW;
    dpr = Math.min(window.devicePixelRatio || 1, small() ? 1.5 : 1.75);
    W = window.innerWidth; H = window.innerHeight;
    PH = widthChanged ? H : Math.max(PH, H);
    canvas.width = Math.round(W * dpr); canvas.height = Math.round(H * dpr);
    gl.viewport(0, 0, canvas.width, canvas.height);
    const maxPts = Math.ceil((H + 340) / 11) + 4;
    verts = new Float32Array(maxPts * 2 * STRIDE * 3);
    // new stars only when the width changes, so they do not jump while a phone scrolls
    if (widthChanged) { makeStars(); lastW = W; }
    measureCalm();
  }

  function bindRibbonAttribs() {
    const B = Float32Array.BYTES_PER_ELEMENT;
    gl.enableVertexAttribArray(R.pos); gl.vertexAttribPointer(R.pos, 3, gl.FLOAT, false, STRIDE * B, 0);
    gl.enableVertexAttribArray(R.uv); gl.vertexAttribPointer(R.uv, 2, gl.FLOAT, false, STRIDE * B, 3 * B);
    gl.enableVertexAttribArray(R.shade); gl.vertexAttribPointer(R.shade, 1, gl.FLOAT, false, STRIDE * B, 5 * B);
  }

  function draw(now) {
    const t = now / 1000;
    const scroll = window.scrollY;
    const mobile = small();
    gl.clearColor(0, 0, 0, 0);
    gl.clearDepth(1);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
    gl.enable(gl.BLEND);
    gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);

    const calmN = calmFor(scroll);

    // stars
    gl.disable(gl.DEPTH_TEST);
    gl.useProgram(starProg);
    gl.uniform4fv(S.calm, calmBuf); gl.uniform1f(S.calmN, calmN);
    gl.bindBuffer(gl.ARRAY_BUFFER, starBuf);
    gl.enableVertexAttribArray(S.star); gl.vertexAttribPointer(S.star, 4, gl.FLOAT, false, 32, 0);
    gl.enableVertexAttribArray(S.meta); gl.vertexAttribPointer(S.meta, 4, gl.FLOAT, false, 32, 16);
    gl.uniform2f(S.res, W, H); gl.uniform1f(S.scroll, scroll); gl.uniform1f(S.time, t); gl.uniform1f(S.dpr, dpr);
    gl.drawArrays(gl.POINTS, 0, starCount);
    gl.disableVertexAttribArray(S.star); gl.disableVertexAttribArray(S.meta);

    // ribbon + wires
    const halfW = mobile ? 30 : 74;
    const a = strip(verts, 0, scroll, t, { halfW });
    const off1 = a * STRIDE;
    const b = strip(verts, off1, scroll, t, { halfW, wire: mobile ? 4 : 7, phase: 0 });
    const off2 = off1 + b * STRIDE;
    const c = strip(verts, off2, scroll, t, { halfW, wire: mobile ? 3.5 : 6, phase: 2.6 });

    gl.useProgram(ribProg);
    gl.bindBuffer(gl.ARRAY_BUFFER, ribBuf);
    gl.bufferData(gl.ARRAY_BUFFER, verts.subarray(0, off2 + c * STRIDE), gl.DYNAMIC_DRAW);
    bindRibbonAttribs();
    gl.uniform2f(R.res, W, H); gl.uniform1f(R.time, t);
    // fewer, wider threads on a narrow ribbon: no shimmering moire on phones
    gl.uniform1f(R.threads, mobile ? 52 : 150); gl.uniform1f(R.fine, mobile ? 330 : 940);
    gl.uniform1f(R.sideMin, mobile ? 0.34 : 0.4);
    gl.uniform1f(R.dpr, dpr); gl.uniform1f(R.hpx, canvas.height);
    gl.uniform4fv(R.calm, calmBuf); gl.uniform1f(R.calmN, calmN);

    gl.enable(gl.DEPTH_TEST); gl.depthFunc(gl.LESS); gl.depthMask(true);
    gl.uniform1f(R.mode, 0); gl.uniform1f(R.alpha, mobile ? 0.56 : 0.62);
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, a);

    gl.depthMask(false);
    gl.uniform1f(R.mode, 1); gl.uniform1f(R.alpha, 0.85);
    gl.uniform1f(R.seed, 0.0); gl.drawArrays(gl.TRIANGLE_STRIP, a, b);
    gl.uniform1f(R.seed, 0.5); gl.drawArrays(gl.TRIANGLE_STRIP, a + b, c);
    gl.depthMask(true);
  }

  // full frame rate while the page moves, a calmer pace when it rests (saves battery)
  let raf = 0, last = 0, lastScrollY = -1, lastMove = 0;
  const loop = (now) => {
    raf = requestAnimationFrame(loop);
    const sy = window.scrollY;
    if (sy !== lastScrollY) { lastScrollY = sy; lastMove = now; }
    const idle = now - lastMove > 400;
    const minDt = idle ? (small() ? 48 : 30) : 0;
    if (now - last < minDt) return;
    last = now;
    draw(now);
  };
  const start = () => { if (!raf) raf = requestAnimationFrame(loop); };
  const stop = () => { cancelAnimationFrame(raf); raf = 0; };

  resize();
  let rT = 0;
  window.addEventListener("resize", () => { clearTimeout(rT); rT = setTimeout(() => { resize(); if (reduce) draw(0); }, 80); });
  document.addEventListener("uknow:layout", () => { measureCalm(); if (reduce) draw(0); });
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(() => { measureCalm(); if (reduce) draw(0); });
  if ("ResizeObserver" in window) {
    let roT = 0;
    new ResizeObserver(() => { clearTimeout(roT); roT = setTimeout(measureCalm, 120); }).observe(document.body);
  }
  canvas.addEventListener("webglcontextlost", (e) => { e.preventDefault(); stop(); });

  if (reduce) {
    draw(0);
    window.addEventListener("scroll", () => requestAnimationFrame(() => draw(0)), { passive: true });
  } else {
    start();
    document.addEventListener("visibilitychange", () => (document.hidden ? stop() : start()));
  }
  canvas.classList.add("on");
  };
  const boot = () => ("requestIdleCallback" in window ? requestIdleCallback(run, { timeout: 1200 }) : setTimeout(run, 200));
  if (document.readyState === "complete") boot(); else window.addEventListener("load", boot, { once: true });
})();
