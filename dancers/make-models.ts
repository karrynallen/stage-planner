// Makes dancers/models.js from the four full dancer models in choreography/models/deliver (run from the app folder):
// deno run -A dancers/make-models.ts dancers/models.js redhead "Redhead" <redhead_full.glb> bob "Black bob" <woman-bob_full.glb> curly "Dark curly" <woman-curly_full.glb> blonde "Long blonde" <woman-blonde_full.glb>
// It welds the texture seams, reduces each to about 30,000 triangles with meshoptimizer (MIT), and stores the shape as text.
import { MeshoptSimplifier } from "npm:meshoptimizer@0.22.0";
await MeshoptSimplifier.ready;
const [out, ...rest] = Deno.args, TARGET = 30000;
let js = "// The owner's four dancer models for the 3D view: light copies (about 30,000 triangles, shape only) made from the full models.\n// Each is one welded surface: corner positions as 16-bit steps across its box, then triangles as 16-bit corner numbers.\nvar DANCER_MODELS = {\n";
const b64 = (u8: Uint8Array) => { let s = ""; for (let i = 0; i < u8.length; i += 0x8000) s += String.fromCharCode(...u8.subarray(i, i + 0x8000)); return btoa(s); };
for (let a = 0; a < rest.length; a += 3) {
  const [key, label, path] = rest.slice(a, a + 3), d = await Deno.readFile(path), dv = new DataView(d.buffer);
  const jlen = dv.getUint32(12, true), j = JSON.parse(new TextDecoder().decode(d.subarray(20, 20 + jlen))), bin = 20 + jlen + 8;
  const acc = (i: number) => { const x = j.accessors[i], bv = j.bufferViews[x.bufferView]; return { x, off: bin + (bv.byteOffset || 0) + (x.byteOffset || 0) }; };
  const prim = j.meshes[0].primitives[0], P = acc(prim.attributes.POSITION), I = acc(prim.indices);
  const pos = new Float32Array(d.buffer.slice(P.off, P.off + P.x.count * 12));
  const idx = I.x.componentType === 5125 ? new Uint32Array(d.buffer.slice(I.off, I.off + I.x.count * 4)) : Uint32Array.from(new Uint16Array(d.buffer.slice(I.off, I.off + I.x.count * 2)));
  // weld the corners the texture seams split apart
  const map = new Map<string, number>(), remap = new Uint32Array(P.x.count), wp: number[] = [];
  for (let v = 0; v < P.x.count; v++) { const k = pos[v*3] + "," + pos[v*3+1] + "," + pos[v*3+2]; let n = map.get(k); if (n === undefined) { n = map.size; map.set(k, n); wp.push(pos[v*3], pos[v*3+1], pos[v*3+2]); } remap[v] = n; }
  const wpos = new Float32Array(wp), widx = idx.map((v) => remap[v]);
  const [simp, err] = MeshoptSimplifier.simplify(widx, wpos, 3, TARGET * 3, 0.02, []);
  // keep only the corners still used, in the order they are used
  const used = new Int32Array(wpos.length / 3).fill(-1), np: number[] = [], ni = new Uint16Array(simp.length);
  for (let i = 0; i < simp.length; i++) { let n = used[simp[i]]; if (n < 0) { n = used[simp[i]] = np.length / 3; np.push(wpos[simp[i]*3], wpos[simp[i]*3+1], wpos[simp[i]*3+2]); } ni[i] = n; }
  if (np.length / 3 > 65535) throw new Error("too many corners");
  const mn = [0, 1, 2].map((k) => Math.min(...np.filter((_, i) => i % 3 === k))), mx = [0, 1, 2].map((k) => Math.max(...np.filter((_, i) => i % 3 === k)));
  const q = new Uint16Array(np.length); np.forEach((v, i) => { const k = i % 3; q[i] = Math.round((v - mn[k]) / (mx[k] - mn[k]) * 65535); });
  const r5 = (x: number[]) => JSON.stringify(x.map((v) => +v.toFixed(5)));
  js += `  ${JSON.stringify(key)}: { name: ${JSON.stringify(label)}, min: ${r5(mn)}, max: ${r5(mx)},\n    p: '${b64(new Uint8Array(q.buffer))}',\n    i: '${b64(new Uint8Array(ni.buffer))}' },\n`;
  console.error(`${key}: ${idx.length / 3} -> ${ni.length / 3} triangles, ${np.length / 3} corners, error ${err.toFixed(4)}`);
}
await Deno.writeTextFile(out, js + "};\n");
