# Endless flight: a WebGPU wallpaper

`PROMPT.md` is the contract: the look, the numbers, the milestones, the stops. Read it again after every summary of the context.

## Decided since the prompt, by the user
These win over `PROMPT.md` where they differ.
- **No cloud below us and no cloud towers.** Below is land: ridges, plains, craters; only thin mist in the valleys. The one cloud layer is the
  overcast above. Towers and the lower deck were built in milestone 1 and dropped.
- **No violet rings, no sparks on the moon, no holes that open in the sky on cue.** Built in milestones 4 and 5 and dropped: arbitrary, staged.
- **The dragon stays sealed in the moon** and is never seen whole. Its flight and flare-outs were built and dropped (commit b193f7d): it cheapened the
  scene, and a creature that breaks free cannot come round again every four minutes. The seal nearly fails once a cycle and mends. In
  there it strains to spread its wings, black behind the holes, without a face. Dropped: its shadow through the shell (the rock stopped looking solid), a head in a large gap (silly), a curled-up body sliding about (a chicken).
- **The moon sinks** through the whole cycle and sets burning. It never flies off.
- **Clouds react to the strikes.** The overcast is thick and already open in places; meteors come down through and in front of those wells and
  light their walls.
- **Large, dusty impacts below** are the main spectacle. All dust comes from an impact.
- **The brightness is right as it is**, also at the four moments where it misses the table in `PROMPT.md` (126, 146, 186 and 226 s).
- **A plate that has not broken out yet sits tight.** Rattling in its place, it looked loose; the struggle belongs to the dragon.
- Artistic direction beyond that is ours, aiming at ambient and scenic.

## Map
- `src/scene.js` everything on screen from scene time and seed; `src/render.js` textures, passes and one frame; `src/tiers.js` quality;
  `src/host.js` Wallpaper Engine (its property entries: `wallpaper-engine-properties.json`); `src/main.js` the live loop, a change of tier, a lost device; `src/gpu.js` passes declared by a list of bindings.
- `src/wgsl/field.wgsl` the overcast, shared by the light volume and the cloud march. `light.wgsl` fills the light volume, `haze.wgsl` sums the
  air, `cloud.wgsl` marches overcast and plumes, `dust.wgsl` is dust, fire columns and smoke as volumes,
  `plume.wgsl` what all share of them (the record, the one wind), `resolve.wgsl` upsamples with history.
- `sparks.wgsl` the sparks round a fire column, `arcs.wgsl` thrown debris, `sky.wgsl` moon, shards and the inside of the gap, `moon.wgsl` the seal's plates.
- `src/dragon.js` what the moon holds: one pose, modelled in radii of the moon's disc; `dragon.wgsl` draws it flat into `tDrag`, `sky.wgsl` puts it behind the holes. `strain()`, `seal()`, `dragon()`, `massive()` and `stones()` in `scene.js` run the climax. `node tools/captive.mjs` draws the silhouette.
- `gen_*.wgsl` make noise, weather and land once at start. `ground.wgsl` draws the land, `scar.wgsl` new craters into a map laid out like the view,
  `gtaa.wgsl` smooths the land, `post.wgsl` is the shimmer of hot air and the film curve.
- `node build.mjs` joins it all into `index.html`, which is the product.

## Commands
- `?loop=1`, `?seed=`, `?tier=`, `?phase=dark|approach|rain|burnt` select a state; `x` stands for no query below.
- `node tools/shot.mjs <dir> 3440x1440 "<name>|<query>|<scene time>" ...` writes `captures/<dir>/<name>.png`; `--warm=14` frames of history.
- `node tools/strip.mjs <dir> 1720x720 "<query>" <start> <step> <frames>` for motion; `python tools/flicker.py captures/<dir>` for shimmer.
- `python tools/metrics.py <png> ...` luma as `reference/README.md` defines it.
- `node tools/set.mjs set` the capture set with its numbers: luma, meteor pace, full lists, the loop's first against last frame.
- `node tools/rec.mjs <out.mp4> <w>x<h> "<query>" <t0> <t1> <scene seconds a frame>` records; `python tools/cycle.py` reads luma by phase and the
  flash rules from a recording, `python tools/pops.py` finds what jumps in one frame, `python tools/blink.py`
  the small things that do, in a full-size recording. Run both after any change to events or lifetimes.
- `node tools/film.mjs film/<name>.mp4 1920x1080 2 "loop=1&tier=ultra" 0 240 30 16` a film to show: drawn at twice the size, one unbroken run of about half an hour, so in the background.
- `python tools/swim.py captures/<dir> x,y,w,h` how much edges wobble beyond steady flight: bare plain reads 0.14 px, which is the method's own floor.
- `?steps=400` lets a ray take that many steps: against it one sees what the tier's own number leaves out. `node tools/eval.mjs x "__in('S.nP')"` asks the page anything.
- `node tools/still.mjs "<query>" <time> <out.png>` holds scene time still: what still changes is sampling noise. `node tools/ab.mjs <rounds> "<times>"
  <folder> ...` compares builds on the shared GPU, interleaved, best time kept; two runs of one build differ by over 10% otherwise.
- `node tools/live.mjs "<query>" <seconds> [fps]` runs it as a visitor would: frame rate and the longest gaps. `node tools/live.mjs host` changes quality and frame rate, loses the
  graphics device and sets the other properties while it runs.
- `node tools/bench.mjs high "<name>|<query>|<time>" ...` cost, with the yardstick that says whether the run counts.

## Breaks silently
- Every noise tile's period must divide 96 km in the loop (`TILES` in `render.js`), or the last frame no longer meets the first.
- In the loop every random slot repeats through `slotId`: a stream's slots must divide 240 s. `python tools/diff.py` on t and t + 240 must say 0.
- `fieldFine` returns only a bound where its third value is 0: never add density there.
- `src/wgsl/yard.wgsl` is the yardstick: changing it voids `tools/yardstick.json`.
- A full event list drops what comes last, which shows as things popping: `set.mjs` must print 0 turned away. The limits stand in `scene.js`
  and again as loop bounds in `cloud.wgsl`, `light.wgsl` and `ground.wgsl`.
- What has a lifetime must have faded before it is dropped (dust 44 s, trails 20 s), and strikes outlive the event that threw them.
- A scrolling noise phase (`u.n0.y` and the like) may only be multiplied by whole numbers, or it jumps each time the phase wraps.
- `plume()` in `scene.js` works out the box the march searches and hands the same towers to `dust.wgsl` (`S.T`, 8 numbers of 4 a plume): a new height or width there goes into both, or dust is cut off flat.
- `src/seal.js` and the block in `moon.wgsl` are written together by `node tools/plates.mjs`: never edit one alone. The sparks' `PER` is the 2600 in `render.js`.
- `MEET` in `cloud.wgsl` is how many plumes a ray can meet; with too few, fire and dust are missing in box-shaped pieces. Nothing prints it.
- A line comment put into the middle of a long line removes the code behind it, without an error: `build.mjs` refuses it and exits with 1.
- A ray that runs out of steps leaves the far clouds out, and what stands behind them shines through. Strides near plumes are held short, but never below a share of `need` (`cloud.wgsl`).
- History (`resolve.wgsl`, `gtaa.wgsl`) is held to the frame in colour and in coverage separately; together, old light survives at edges as thin dark lines.
- Nothing in a shader may hang on a strike's place in its list, only on its seed: the list shifts whenever any other strike comes or goes, and all debris turned into other pieces.
- The land's mesh is coarser than its craters and stays with the view: `surface()` in `ground.wgsl` finds the true ground for each pixel. Without it their rims change shape in every frame.
- What fades in `dust.wgsl` has to report distances grown by as much (`ended`), or rays creep through empty air and live dust behind it is cut off flat.
- A meteor that has struck is drawn on with its head underground (`landed()`, place on its path above 0), so that trail and pieces finish their fall. A seed below 0 is a flash, no meteor.
- A light with a negative source radius shines on the land alone (`light.wgsl` skips it).
