// Synthesizes the narrator lines with Piper. Usage:
//   node tools/generate_narration.js <piper.exe> <voice.onnx> <outDir>
const { spawnSync } = require('child_process');
const fs = require('fs');
const path = require('path');
const [piper, model, outDir] = process.argv.slice(2);
if (!piper || !model || !outDir) {
  console.error('Uso: node tools/generate_narration.js <piper.exe> <voice.onnx> <outDir>');
  process.exit(1);
}
const lines = {
  prologue_open_1: 'En el valle de Ela, los ejércitos de Israel y de los filisteos se enfrentaban. Salió entonces un hombre de Gat, llamado Goliat, cuyo nombre llenaba de espanto a todo el campamento.',
  prologue_open_2: 'Durante cuarenta días desafió al ejército de Israel; pero nadie se atrevía a responderle.',
  prologue_open_3: 'Entonces David, el pastor de Belén, tomó su honda y cinco piedras lisas del arroyo.',
  victory_1: 'Y David metió la mano en su saco, tomó una piedra y la lanzó con la honda. La piedra hirió al filisteo en la frente, y el gigante cayó sobre su rostro en tierra.',
  victory_2: 'Así venció David al gigante aquel día, con una honda y una piedra.',
  victory_3: 'Pero su historia no comenzó en este valle. Comenzó años antes, en las colinas de Belén, cuando aún cuidaba las ovejas de su padre.',
  anoint_1: 'Y Jehová dijo a Samuel: Llena tu cuerno de aceite, y ven; te enviaré a Isaí de Belén, porque de sus hijos me he provisto de rey.',
  anoint_2: 'Cuando Samuel llegó, vio a Eliab y pensó: Ciertamente este es el ungido.',
  anoint_3: 'Pero Jehová le dijo: No mires a su parecer, ni a lo grande de su estatura, porque yo lo desecho; porque Jehová no mira lo que mira el hombre: el hombre mira lo que está delante de sus ojos, pero Jehová mira el corazón.',
  anoint_4: 'Entonces llamó a David, el menor, que apacentaba las ovejas. Y Jehová dijo: Levántate y úngelo, porque este es.',
  anoint_5: 'Y Samuel tomó el cuerno del aceite, y lo ungió en medio de sus hermanos; y desde aquel día en adelante el Espíritu de Jehová vino sobre David.',
};
fs.mkdirSync(outDir, { recursive: true });
for (const [name, text] of Object.entries(lines)) {
  const out = path.join(outDir, name + '.wav');
  const r = spawnSync(piper, ['--model', model, '--output_file', out, '--length_scale', '1.0', '--noise_scale', '0.5', '--noise_w', '0.333', '--sentence_silence', '0.32', '--quiet'], { input: text, encoding: 'utf8' });
  if (r.status !== 0) { console.error('FAIL', name, r.status, r.stderr); process.exit(1); }
  const buf = fs.readFileSync(out);
  const sr = buf.readUInt32LE(24);
  const ch = buf.readUInt16LE(22);
  const bits = buf.readUInt16LE(34);
  const dataSize = buf.readUInt32LE(40);
  const dur = dataSize / (sr * ch * (bits / 8));
  console.log(name.padEnd(18), dur.toFixed(2) + 's', (buf.length / 1024).toFixed(0) + ' KB', sr + 'Hz', ch + 'ch');
}
