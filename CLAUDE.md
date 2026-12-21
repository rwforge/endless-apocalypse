# Endless flight: a WebGPU wallpaper

`PROMPT.md` is the contract: the look, the numbers, the milestones, the stops. Read it again after every summary of the context.

## Map
- `src/scene.js` everything on screen from scene time and seed; `src/render.js` textures, passes and one frame; `src/tiers.js` quality;
  `src/host.js` Wallpaper Engine; `src/gpu.js` passes declared by a list of bindings.
- `src/wgsl/field.wgsl` the cloud field that the light volume and the cloud march share. `light.wgsl` fills the light volume,
  `haze.wgsl` sums the air, `cloud.wgsl` marches, `resolve.wgsl` upsamples with history, `post.wgsl` is the film curve.
- `node build.mjs` joins it all into `index.html`, which is the product.

## Commands
- `node tools/shot.mjs <dir> 3440x1440 "<name>|<query>|<scene time>" ...` writes `captures/<dir>/<name>.png`; `--warm=14` frames of history.
- `node tools/strip.mjs <dir> 1720x720 "<query>" <start> <step> <frames>` for motion; `python tools/flicker.py captures/<dir>` for shimmer.
- `python tools/metrics.py <png> ...` luma as `reference/README.md` defines it.
- `node tools/bench.mjs high "<name>|<query>|<time>" ...` cost, with the yardstick that says whether the run counts.

## Breaks silently
- Every noise tile's period must divide 96 km in the loop (`TILES` in `render.js`), or the last frame no longer meets the first.
- `fieldFine` returns only a bound where its third value is 0: never add density there.
- `src/wgsl/yard.wgsl` is the yardstick: changing it voids `tools/yardstick.json`.
