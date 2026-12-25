// node simplify.mjs <meshoptimizer folder> <folder>: each part_N.json (counts, target, error) + .bin files, made smaller with
// its normals and texture places kept. Written for build_deagle.py.
import fs from 'fs'; import path from 'path';
const { MeshoptSimplifier: M } = await import(path.resolve(process.argv[2], 'meshopt_simplifier.js')); await M.ready;
M.useExperimentalFeatures = true;
const d = process.argv[3];
for (const f of fs.readdirSync(d).filter(x => /^part_.*\.json$/.test(x))) {
  const c = JSON.parse(fs.readFileSync(path.join(d, f))), b = f.slice(0, -5), rd = (e, T) => { const q = fs.readFileSync(path.join(d, b + e)); return new T(q.buffer.slice(q.byteOffset, q.byteOffset + q.byteLength)); };
  const I = rd('.idx', Uint32Array), P = rd('.pos', Float32Array), A = rd('.att', Float32Array);
  const [out, err] = M.simplifyWithAttributes(I, P, 3, A, 5, [c.n, c.n, c.n, c.uv, c.uv], null, c.target * 3, c.error, ['ErrorAbsolute']);
  fs.writeFileSync(path.join(d, b + '.out'), Buffer.from(out.buffer, out.byteOffset, out.byteLength)); console.log(b, I.length / 3, '->', out.length / 3, 'off by mm', (err * 1000).toFixed(3));
}
