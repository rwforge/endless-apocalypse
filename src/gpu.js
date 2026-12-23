// ---- thin WebGPU layer: a pass names its bindings once, and both the WGSL declarations and the layout come from that list
let device, queue, G = {}; // G: every texture view, buffer and sampler by name
const TUSE = () => GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.STORAGE_BINDING | GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC | GPUTextureUsage.COPY_DST;
let vram = 0;
const BPP = { rgba16float: 8, rgba8unorm: 4, r32float: 4, depth32float: 4, rg16float: 4, r16float: 2, rg11b10ufloat: 4, rgba32float: 16 };
function texture(name, w, h, format, o = {}) {
  if (G[name + '#']) { vram -= G[name + '#'].bytes; G[name + '#'].destroy(); }
  const d = o.d || 1, mips = o.mips || 1;
  const t = device.createTexture({ label: name, size: [w, h, d], format, dimension: o.d ? '3d' : '2d', mipLevelCount: mips, sampleCount: o.samples || 1,
    usage: o.samples ? GPUTextureUsage.RENDER_ATTACHMENT : format === 'depth32float' || o.rt ? GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.TEXTURE_BINDING : TUSE() });
  t.bytes = w * h * d * (o.samples || 1) * BPP[format] * (mips > 1 ? 1.34 : 1); vram += t.bytes;
  G[name + '#'] = t; G[name] = t.createView();
  if (mips > 1) for (let i = 0; i < mips; i++) G[name + '@' + i] = t.createView({ baseMipLevel: i, mipLevelCount: 1 });
  return t;
}
function layoutEntry(type, binding, visibility) {
  const e = { binding, visibility };
  if (type === 'sampler') e.sampler = {};
  else if (type.startsWith('storage:')) e.buffer = { type: 'read-only-storage' };
  else if (type.startsWith('storage_rw:')) e.buffer = { type: 'storage' };
  else if (type.startsWith('texture_storage_')) {
    const [, dim, format] = type.match(/texture_storage_(\dd)<(\w+)/); e.storageTexture = { access: 'write-only', format, viewDimension: dim };
  } else { const dim = type.match(/_(\dd)/)[1]; e.texture = { viewDimension: dim, sampleType: type.endsWith('!') ? 'unfilterable-float' : 'float' }; }
  return e;
}
const passes = [];
let commonBGL, commonBG;
// def: { name, code, binds: { wgslName: 'type' }, compute: true | targets: [...], consts }
function makePass(def) {
  const vis = def.compute ? GPUShaderStage.COMPUTE : GPUShaderStage.FRAGMENT | GPUShaderStage.VERTEX;
  const names = Object.keys(def.binds || {}), entries = [];
  let head = '';
  names.forEach((n, i) => {
    const ty = def.binds[n];
    entries.push(layoutEntry(ty, i, ty.startsWith('storage_rw') || ty.startsWith('texture_storage') ? GPUShaderStage.COMPUTE : vis));
    head += '@group(1) @binding(' + i + ') var' + (ty.startsWith('storage:') ? '<storage,read> ' : ty.startsWith('storage_rw:') ? '<storage,read_write> ' : ' ')
      + n + ': ' + ty.replace(/^storage(_rw)?:/, '').replace('!', '') + ';\n';
  });
  const bgl = device.createBindGroupLayout({ entries });
  const layout = device.createPipelineLayout({ bindGroupLayouts: [commonBGL, bgl] });
  const consts = Object.entries(def.consts || {}).map(([k, v]) => 'const ' + k + ' = ' + v + ';\n').join('');
  const module = device.createShaderModule({ label: def.name, code: COMMON_HEAD + consts + head + def.code });
  const pipe = def.compute
    ? device.createComputePipelineAsync({ label: def.name, layout, compute: { module, entryPoint: def.entry || 'main' } })
    : device.createRenderPipelineAsync({ label: def.name, layout, vertex: { module, entryPoint: def.vs || 'vs' }, fragment: { module, entryPoint: def.fs || 'fs', targets: def.targets },
      primitive: { topology: def.topology || 'triangle-list' }, depthStencil: def.depth, multisample: { count: def.samples || 1 } });
  const P = { name: def.name, names, bgl, module, pipe: null, bgs: {}, ready: pipe.then((p) => { P.pipe = p; progress(passes.filter((q) => q.pipe).length / passes.length); }) };
  passes.push(P);
  return P;
}
// bind group for a pass; map renames a binding to a resource in G. Cached under key until resources are rebuilt.
function bindGroup(P, key, map) {
  return P.bgs[key] || (P.bgs[key] = device.createBindGroup({ label: P.name, layout: P.bgl, entries: P.names.map((n, i) => {
    const r = G[(map && map[n]) || n] || G['t' + n.slice(1)]; // an output oX writes the texture tX
    if (!r) throw new Error(P.name + ': no resource for ' + n);
    return { binding: i, resource: r instanceof GPUBuffer ? { buffer: r } : r };
  }) }));
}
const dropBindGroups = () => { for (const p of passes) p.bgs = {}; };
