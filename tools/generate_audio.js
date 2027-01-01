// Procedural music, ambience and SFX generator for El Tañador (Hito 2).
// Usage: node tools/generate_audio.js
// All tracks are original and generated from scratch (no third-party samples).

const fs = require("fs");
const path = require("path");
const SR = 22050;

const root = path.resolve(__dirname, "..", "audio");
for (const dir of ["music", "ambient", "sfx", "narration"]) {
  fs.mkdirSync(path.join(root, dir), { recursive: true });
}

function writeWav(relPath, samples) {
  const n = samples.length;
  const buffer = Buffer.alloc(44 + n * 2);
  buffer.write("RIFF", 0);
  buffer.writeUInt32LE(36 + n * 2, 4);
  buffer.write("WAVE", 8);
  buffer.write("fmt ", 12);
  buffer.writeUInt32LE(16, 16);
  buffer.writeUInt16LE(1, 20);
  buffer.writeUInt16LE(1, 22);
  buffer.writeUInt32LE(SR, 24);
  buffer.writeUInt32LE(SR * 2, 28);
  buffer.writeUInt16LE(2, 32);
  buffer.writeUInt16LE(16, 34);
  buffer.write("data", 36);
  buffer.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) {
    const s = Math.max(-1, Math.min(1, samples[i]));
    buffer.writeInt16LE(Math.round(s * 32767), 44 + i * 2);
  }
  const out = path.join(root, relPath);
  fs.writeFileSync(out, buffer);
  console.log(relPath.padEnd(34), (n / SR).toFixed(2) + "s", (buffer.length / 1024).toFixed(0) + " KB");
}

function make(duration, fn) {
  const n = Math.round(duration * SR);
  const out = new Float32Array(n);
  for (let i = 0; i < n; i++) out[i] = fn(i / SR, i, n);
  return out;
}

function smoothEdge(samples, edge = 0.02) {
  const k = Math.min(Math.floor(edge * SR), Math.floor(samples.length / 2));
  for (let i = 0; i < k; i++) {
    const g = i / k;
    samples[i] *= g;
    samples[samples.length - 1 - i] *= g;
  }
  return samples;
}

function rngFactory(seed) {
  let s = seed >>> 0;
  return () => {
    s = (s * 1664525 + 1013904223) >>> 0;
    return s / 4294967296;
  };
}

const midi = (n) => 440 * Math.pow(2, (n - 69) / 12);
const note = (n) => midi(n);

function envADSR(t, dur, a, d, s, r) {
  if (t < 0 || t > dur) return 0;
  if (t < a) return t / a;
  if (t < a + d) return 1 - ((t - a) / d) * (1 - s);
  if (t < dur - r) return s;
  return s * Math.max(0, (dur - t) / r);
}

function hz(n) { return note(n); }

// ---------------------------------------------------------------------------
// SFX
// ---------------------------------------------------------------------------

function noiseSweep(dur, seed, ampFn, filterFn) {
  const rnd = rngFactory(seed);
  let lp = 0, lp2 = 0;
  return make(dur, (t) => {
    const w = rnd() * 2 - 1;
    const a = filterFn ? filterFn(t, dur) : 0.25;
    lp += a * (w - lp);
    lp2 += (a * 0.5) * (lp - lp2);
    return lp2 * ampFn(t, dur) * 1.6;
  });
}

function chime(notes, spacing, decay, dur, gain = 0.22) {
  return make(dur, (t) => {
    let v = 0;
    for (let k = 0; k < notes.length; k++) {
      const t0 = k * spacing;
      if (t < t0) continue;
      const tt = t - t0;
      v += Math.sin(2 * Math.PI * hz(notes[k]) * tt) * Math.exp(-tt / decay) * gain;
      v += Math.sin(2 * Math.PI * hz(notes[k]) * 2.0 * tt) * Math.exp(-tt / (decay * 0.4)) * gain * 0.25;
    }
    return v;
  });
}

writeWav("sfx/sling_whoosh.wav", smoothEdge(noiseSweep(0.28, 11, (t, d) => Math.pow(Math.sin(Math.PI * t / d), 1.4) * 0.8, (t, d) => 0.09 + 0.25 * (1 - t / d)), 0.01));
writeWav("sfx/dodge_whoosh.wav", smoothEdge(noiseSweep(0.22, 19, (t, d) => Math.pow(Math.sin(Math.PI * t / d), 1.2) * 0.6, (t, d) => 0.12 + 0.3 * (t / d)), 0.01));
writeWav("sfx/heavy_whoosh.wav", smoothEdge(noiseSweep(0.42, 23, (t, d) => Math.pow(Math.sin(Math.PI * t / d), 1.2) * 0.8, (t, d) => 0.04 + 0.12 * (t / d)), 0.01));
writeWav("sfx/stone_miss.wav", smoothEdge(make(0.18, (t) => (Math.sin(2 * Math.PI * (120 - 250 * t) * t) * Math.exp(-t * 32) + (t < 0.02 ? (Math.random() * 2 - 1) * 0.3 : 0)) * 0.4), 0.005));
writeWav("sfx/stone_hit_body.wav", smoothEdge(make(0.26, (t) => Math.sin(2 * Math.PI * (150 - 200 * t) * t) * Math.exp(-t * 20) * 0.75 + Math.sin(2 * Math.PI * 85 * t) * Math.exp(-t * 14) * 0.4), 0.006));
writeWav("sfx/stone_hit_heavy.wav", smoothEdge(make(0.42, (t) => Math.sin(2 * Math.PI * (88 - 55 * t) * t) * Math.exp(-t * 11) * 0.9 + Math.sin(2 * Math.PI * 440 * t) * Math.exp(-t * 38) * 0.2 + Math.sin(2 * Math.PI * 1320 * t) * Math.exp(-t * 50) * 0.1), 0.006));
writeWav("sfx/stone_hit_armor.wav", smoothEdge(make(0.36, (t) => (Math.sin(2 * Math.PI * 310 * t) + 0.6 * Math.sin(2 * Math.PI * 523 * t) + 0.35 * Math.sin(2 * Math.PI * 877 * t)) * Math.exp(-t * 16) * 0.3 + Math.sin(2 * Math.PI * 110 * t) * Math.exp(-t * 24) * 0.35), 0.005));
writeWav("sfx/shield_ting.wav", smoothEdge(make(0.55, (t) => (Math.sin(2 * Math.PI * 1240 * t) + 0.5 * Math.sin(2 * Math.PI * 1870 * t) + 0.25 * Math.sin(2 * Math.PI * 2630 * t)) * Math.exp(-t * 9) * 0.22 + Math.sin(2 * Math.PI * 420 * t) * Math.exp(-t * 24) * 0.16), 0.006));
writeWav("sfx/ground_slam.wav", smoothEdge(make(0.8, (t) => Math.sin(2 * Math.PI * (58 - 24 * t) * t) * Math.exp(-t * 6.5) * 0.95 + Math.sin(2 * Math.PI * 122 * t) * Math.exp(-t * 14) * 0.3 + (t < 0.14 ? (Math.random() * 2 - 1) * Math.exp(-t * 30) * 0.3 : 0)), 0.008));
writeWav("sfx/bridge_drop.wav", smoothEdge(make(0.55, (t) => Math.sin(2 * Math.PI * (72 - 20 * t) * t) * Math.exp(-t * 12) * 0.7 + Math.sin(2 * Math.PI * 180 * t) * Math.exp(-t * 22) * 0.2 + (t < 0.1 ? (Math.random() * 2 - 1) * Math.exp(-t * 34) * 0.4 : 0)), 0.008));
const sealChime = chime([86, 93], 0.06, 0.35, 0.4, 0.22);
writeWav("sfx/seal_break.wav", smoothEdge(make(0.4, (t, i) => (t < 0.07 ? (Math.random() * 2 - 1) * Math.exp(-t * 55) * 0.9 : 0) + sealChime[i] * 0.8), 0.006));
writeWav("sfx/refill.wav", smoothEdge(chime([84, 88, 91, 96], 0.055, 0.5, 0.65, 0.2), 0.008));
writeWav("sfx/checkpoint.wav", smoothEdge(chime([72, 79, 84], 0.11, 0.75, 0.95, 0.22), 0.01));
writeWav("sfx/pen_bell.wav", smoothEdge(chime([91, 98], 0.015, 0.42, 0.75, 0.3), 0.005));
writeWav("sfx/anoint_chime.wav", smoothEdge(chime([62, 66, 69, 74, 78, 81], 0.16, 1.5, 3.4, 0.18), 0.03));
writeWav("sfx/ui_confirm.wav", smoothEdge(chime([76, 83], 0.06, 0.25, 0.42, 0.25), 0.005));

// Shepherd call: a rising/falling two-note whistle.
writeWav("sfx/shepherd_call.wav", smoothEdge(make(0.62, (t, _i) => {
  let f = 0, amp = 0;
  if (t < 0.28) { const p = t / 0.28; f = 880 + 240 * Math.sin(p * Math.PI * 0.5); amp = Math.sin(Math.PI * p); }
  else { const p = (t - 0.32) / 0.3; if (p > 0) { f = 1180 - 160 * p; amp = Math.sin(Math.PI * Math.min(p, 1)); } }
  return Math.sin(2 * Math.PI * f * t) * amp * 0.32;
}), 0.01));

// Sheep bleat: buzzy saw-like voice with fast vibrato.
writeWav("sfx/sheep_bleat.wav", smoothEdge(make(0.62, (t, _i) => {
  const p = t / 0.62;
  const env = Math.sin(Math.PI * Math.min(p * 1.1, 1)) * (1 - 0.35 * p);
  const vib = 1 + 0.045 * Math.sin(2 * Math.PI * 16 * t) + 0.025 * Math.sin(2 * Math.PI * 31 * t);
  const f = (360 + 85 * Math.sin(p * Math.PI)) * vib;
  let v = 0;
  for (let h = 1; h <= 5; h++) v += Math.sin(2 * Math.PI * f * h * t) / (h * 1.25);
  return v * env * 0.28;
}), 0.02));

// Wolf growl/lunge/yelp/howl.
function growl(dur, base, sweep, seed) {
  const rnd = rngFactory(seed);
  let lp = 0;
  return make(dur, (t) => {
    const p = t / dur;
    const f = base + sweep * p + 14 * Math.sin(2 * Math.PI * 26 * t);
    const w = rnd() * 2 - 1;
    lp += 0.08 * (w - lp);
    let v = 0;
    for (let h = 1; h <= 6; h++) v += Math.sin(2 * Math.PI * f * h * t) / h;
    return (v * 0.28 + lp * 0.55) * Math.sin(Math.PI * p) * (0.7 + 0.3 * Math.sin(2 * Math.PI * 9 * t));
  });
}
writeWav("sfx/wolf_growl.wav", smoothEdge(growl(0.8, 82, -14, 31), 0.02));
writeWav("sfx/wolf_lunge.wav", smoothEdge(growl(0.38, 150, 160, 37), 0.015));
writeWav("sfx/wolf_howl.wav", smoothEdge(make(1.9, (t) => {
  const p = t / 1.9;
  const env = Math.sin(Math.PI * Math.min(p * 1.15, 1)) * (p < 0.15 ? p / 0.15 : 1);
  const f = 240 + 120 * Math.sin(Math.PI * Math.min(p * 1.25, 1)) + 6 * Math.sin(2 * Math.PI * 5.2 * t);
  let v = Math.sin(2 * Math.PI * f * t) + 0.3 * Math.sin(2 * Math.PI * f * 2 * t) + 0.12 * Math.sin(2 * Math.PI * f * 3 * t);
  const echo = t > 0.22 ? Math.sin(2 * Math.PI * (f * 0.98) * (t - 0.22)) * 0.22 : 0;
  return (v + echo) * env * 0.25;
}), 0.03));
writeWav("sfx/wolf_yelp.wav", smoothEdge(make(0.36, (t) => {
  const p = t / 0.36;
  const f = 780 - 420 * p + 30 * Math.sin(2 * Math.PI * 24 * t);
  const env = Math.sin(Math.PI * Math.min(p * 1.3, 1));
  return (Math.sin(2 * Math.PI * f * t) + 0.35 * Math.sin(2 * Math.PI * f * 2 * t)) * env * 0.26;
}), 0.015));

// ---------------------------------------------------------------------------
// Ambience (seamless 12 s loops)
// ---------------------------------------------------------------------------

function ambience(dur, seed, baseLp, modDepth, chirpCount) {
  const rnd = rngFactory(seed);
  let lp = 0, lp2 = 0;
  const chirps = [];
  for (let i = 0; i < chirpCount; i++) {
    chirps.push({ t0: 0.8 + rnd() * (dur - 3), f0: 1800 + rnd() * 1400, f1: 2300 + rnd() * 1700, len: 0.09 + rnd() * 0.07, gain: 0.04 + rnd() * 0.04 });
  }
  const raw = make(dur, (t) => {
    const w = rnd() * 2 - 1;
    lp += baseLp * (w - lp);
    lp2 += baseLp * 0.6 * (lp - lp2);
    const mod = 0.55 + modDepth * Math.sin(2 * Math.PI * t / dur * 2.0) + 0.15 * Math.sin(2 * Math.PI * t / dur * 5.0 + 1.0);
    let v = lp2 * mod * 1.4;
    for (const c of chirps) {
      const dt = t - c.t0;
      if (dt > 0 && dt < c.len) {
        const p = dt / c.len;
        const f = c.f0 + (c.f1 - c.f0) * p;
        v += Math.sin(2 * Math.PI * f * dt) * Math.sin(Math.PI * p) * c.gain;
      }
    }
    return v;
  });
  return raw;
}
writeWav("ambient/wind_valley.wav", ambience(12, 51, 0.025, 0.35, 0));
writeWav("ambient/meadow.wav", ambience(12, 57, 0.02, 0.3, 10));

// ---------------------------------------------------------------------------
// Music
// ---------------------------------------------------------------------------

function padVoice(freq, t, gain = 1) {
  return (
    Math.sin(2 * Math.PI * freq * t) * 0.6 +
    Math.sin(2 * Math.PI * freq * 2 * t + 0.3) * 0.18 +
    Math.sin(2 * Math.PI * freq * 3 * t + 0.7) * 0.07 +
    Math.sin(2 * Math.PI * freq * 0.5 * t) * 0.2
  ) * gain;
}

function pluck(freq, tt, decay = 0.6, gain = 1) {
  if (tt < 0) return 0;
  return (
    Math.sin(2 * Math.PI * freq * tt) * Math.exp(-tt / decay) * 0.72 +
    Math.sin(2 * Math.PI * freq * 2 * tt + 0.2) * Math.exp(-tt / (decay * 0.45)) * 0.25 +
    Math.sin(2 * Math.PI * freq * 3 * tt) * Math.exp(-tt / (decay * 0.25)) * 0.08
  ) * gain;
}

function flute(freq, tt, len) {
  if (tt < 0 || tt > len) return 0;
  const p = tt / len;
  const attack = Math.min(tt / 0.09, 1);
  const release = Math.min((len - tt) / 0.18, 1);
  const vib = 1 + 0.007 * Math.sin(2 * Math.PI * 5.1 * tt) * Math.min(tt / 0.35, 1);
  const f = freq * vib;
  return (Math.sin(2 * Math.PI * f * tt) * 0.8 + Math.sin(2 * Math.PI * f * 2 * tt) * 0.14 + Math.sin(2 * Math.PI * f * 3 * tt) * 0.04) * attack * release * (0.6 + 0.4 * Math.sin(Math.PI * p));
}

function buildMusic({ dur, bar, chords, bass, arpPattern, melody, padGain = 0.12, arpGain = 0.13, bassGain = 0.18, melodyGain = 0.15, pluckDecay = 0.7, style = "pastoral" }) {
  const out = make(dur, (t, _i) => {
    const barIndex = Math.floor(t / bar) % chords.length;
    const chord = chords[barIndex];
    const bt = t % bar;
    let v = 0;
    // Warm string/choir pad with staggered entries.
    const attack = Math.min(t / 1.2, 1);
    const barFade = Math.min(bt / 0.4, 1) * Math.min((bar - bt) / 0.6, 1);
    for (const n of chord) v += padVoice(hz(n), t, padGain * 0.34) * attack * (0.82 + 0.18 * barFade);
    // Bass root (one octave below the lowest chord tone).
    const root = bass[barIndex % bass.length];
    v += Math.sin(2 * Math.PI * hz(root) * t) * Math.min(t / 0.6, 1) * bassGain * (0.75 + 0.25 * Math.sin(2 * Math.PI * t / (bar * 2)));
    // Arpeggio in eighth notes.
    const step = bar / arpPattern.length;
    const arpIndex = Math.floor(bt / step) % arpPattern.length;
    const arpOffset = bt % step;
    const arpNote = chord[arpPattern[arpIndex] % chord.length] + 12 * (arpPattern[arpIndex] >= chord.length ? 1 : 0);
    v += pluck(hz(arpNote), arpOffset, pluckDecay, arpGain) * Math.min(1, arpOffset / 0.005);
    // Melody notes over each bar.
    if (melody && melody[barIndex]) {
      for (const m of melody[barIndex]) {
        if (bt >= m.at && bt < m.at + m.len) {
          if (style === "flute") v += flute(hz(m.note), bt - m.at, m.len) * melodyGain;
          else v += pluck(hz(m.note), bt - m.at, 0.9, melodyGain * 1.1);
        }
      }
    }
    return v;
  });
  return smoothEdge(out, 0.03);
}

// Menu / title theme: introspective D minor, plucked harp and warm pads.
writeWav("music/shepherd_dawn.wav", buildMusic({
  dur: 24, bar: 6,
  chords: [[50, 53, 57, 62], [46, 50, 53, 58], [41, 45, 48, 53], [48, 52, 55, 60]],
  bass: [38, 34, 29, 36],
  arpPattern: [0, 1, 2, 3, 2, 1],
  melody: [
    [{ at: 0.5, len: 1.5, note: 69 }, { at: 2.6, len: 1.2, note: 65 }, { at: 4.3, len: 1.4, note: 64 }],
    [{ at: 0.6, len: 1.8, note: 65 }, { at: 2.8, len: 1.5, note: 60 }, { at: 4.8, len: 1.0, note: 62 }],
    [{ at: 0.4, len: 1.6, note: 64 }, { at: 2.5, len: 1.2, note: 69 }, { at: 4.2, len: 1.5, note: 72 }],
    [{ at: 0.5, len: 1.6, note: 71 }, { at: 2.4, len: 1.4, note: 67 }, { at: 4.4, len: 1.2, note: 69 }],
  ],
  melodyGain: 0.12, arpGain: 0.12, padGain: 0.14, bassGain: 0.15, style: "harp",
}));

// Act I theme: bright golden-hour C major with flute melody.
writeWav("music/pasture_dawn.wav", buildMusic({
  dur: 24, bar: 6,
  chords: [[48, 52, 55, 60], [43, 47, 50, 55], [45, 48, 52, 57], [41, 45, 48, 53]],
  bass: [36, 31, 33, 29],
  arpPattern: [0, 2, 1, 3, 2, 1],
  melody: [
    [{ at: 0.4, len: 1.4, note: 76 }, { at: 2.0, len: 1.0, note: 79 }, { at: 3.3, len: 1.7, note: 76 }],
    [{ at: 0.5, len: 1.2, note: 74 }, { at: 2.0, len: 1.2, note: 71 }, { at: 3.6, len: 1.6, note: 74 }],
    [{ at: 0.5, len: 1.3, note: 72 }, { at: 2.2, len: 1.0, note: 76 }, { at: 3.6, len: 1.7, note: 72 }],
    [{ at: 0.5, len: 1.4, note: 77 }, { at: 2.2, len: 1.2, note: 76 }, { at: 3.7, len: 1.8, note: 72 }],
  ],
  melodyGain: 0.13, arpGain: 0.14, padGain: 0.11, bassGain: 0.17, style: "flute",
}));

// Anointing theme: luminous D major choir pads with harp arpeggios.
writeWav("music/anoint_theme.wav", buildMusic({
  dur: 32, bar: 8,
  chords: [[50, 54, 57, 62], [47, 50, 54, 59], [43, 47, 50, 55], [45, 49, 52, 57]],
  bass: [38, 35, 31, 33],
  arpPattern: [0, 1, 2, 3, 2, 1, 2, 3],
  melody: [
    [{ at: 0.8, len: 2.2, note: 74 }, { at: 3.5, len: 1.5, note: 78 }, { at: 5.4, len: 2.0, note: 81 }],
    [{ at: 0.7, len: 2.2, note: 78 }, { at: 3.4, len: 1.6, note: 74 }, { at: 5.5, len: 1.8, note: 71 }],
    [{ at: 0.7, len: 2.0, note: 74 }, { at: 3.2, len: 1.6, note: 79 }, { at: 5.2, len: 2.2, note: 83 }],
    [{ at: 0.6, len: 2.0, note: 81 }, { at: 3.0, len: 1.6, note: 78 }, { at: 5.0, len: 2.4, note: 76 }],
  ],
  melodyGain: 0.1, arpGain: 0.09, padGain: 0.2, bassGain: 0.14, style: "flute", pluckDecay: 1.1,
}));

// Prologue theme: tense low drone, war drums and ominous swells.
function prologueTheme() {
  const dur = 20;
  const rnd = rngFactory(97);
  const out = make(dur, (t) => {
    const beat = t % 2.0;
    let v = 0;
    // low drone on D with a tense minor second colour
    const swell = 0.65 + 0.35 * Math.sin(2 * Math.PI * t / 10 - 1.2);
    v += Math.sin(2 * Math.PI * hz(38) * t) * 0.22 * swell;
    v += Math.sin(2 * Math.PI * hz(45) * t) * 0.09 * swell;
    v += Math.sin(2 * Math.PI * hz(50) * t + 0.4) * 0.05 * (0.5 + 0.5 * Math.sin(2 * Math.PI * t / 5));
    // slow string-like saw cluster
    const sawF = hz(50);
    v += (Math.sin(2 * Math.PI * sawF * t) + 0.5 * Math.sin(2 * Math.PI * sawF * 2 * t) + 0.25 * Math.sin(2 * Math.PI * sawF * 3 * t)) * 0.04 * swell;
    // war drums: strong beat every 2s, pickup before it
    for (const hit of [[0.0, 0.9], [1.0, 0.5], [1.5, 0.35]]) {
      const dt = beat - hit[0];
      if (dt >= 0 && dt < 0.7) {
        const f = 64 - 22 * Math.min(dt * 3.0, 1);
        v += Math.sin(2 * Math.PI * f * dt) * Math.exp(-dt * 8.5) * 0.5 * hit[1] + (dt < 0.04 ? (rnd() * 2 - 1) * 0.25 * Math.exp(-dt * 60) * hit[1] : 0);
      }
    }
    return v;
  });
  return smoothEdge(out, 0.03);
}
writeWav("music/prologue.wav", prologueTheme());
