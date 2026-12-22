# Endless flight through a storm of falling stars: a WebGPU wallpaper

Build a real-time wallpaper for Wallpaper Engine: a slow, endless flight at high altitude over a planet that is being destroyed. A belt of
meteor rain circles it like a weather front, with a cracked red moon sinking behind it, in which something is held. Once per cycle the belt
sweeps over us: we see it coming, fly under it, and come out over burning land. The light and mood come from the Final Fantasy XIV
cinematic "End of an Era". The scene is our own: no people, buildings, text or logos.

I want this to be the most striking wallpaper I have ever run. A first version that works is the starting point, not the result. At the
end of every milestone, put your captures beside the reference frames, name the three weakest things in yours, and fix them before you
go on.

## Read first
- `reference/README.md`, then open all 21 frames and 8 motion strips. They are the target for light, colour, cloud structure and pace.
- https://docs.wallpaperengine.io/web/ai-reference.md in full. It is the contract with the host.
- The source of https://github.com/Noniv/abyssal-garden (MIT), only for how a comparable WebGPU scene handles its single-file build,
  detail levels and benchmark.

## Priorities, in this order when they conflict
1. Visual quality at the High tier, judged in motion at 24 fps, which is what I run
2. GPU time inside the tier's budget, since it runs all day
3. Even frame pacing, judged only at the end, because this PC is shared until then

## Constraints
- WebGPU and WGSL, with no engine or 3D library. Everything procedural: no image, model or video files.
- One self-contained `index.html` that runs offline from a `file://` address. Scripts are inlined, because Chrome blocks module
  imports and `fetch` of local files there.
- **The scene is a pure function of scene time and seed.** Everything on screen can be rebuilt from those two numbers; only temporal
  history buffers are exempt, and they warm up. This makes captures repeatable, survives Wallpaper Engine unloading the page, and gives
  two modes from one code path: the live scene, where each cycle draws new meteors, and `?loop=1`, where the last frame meets the
  first exactly.
- No JavaScript allocations per frame.
- Composed for 3440x1440, correct at 16:9 and 32:9.

## The look
**The mood to hit is frame 09 and strip H.** A dark, empty land, and far away one light growing behind a ridge, then another. It feels
like the end because nothing else reacts: the glow takes about 3 s to build and reaches only 3 to 4% of the frame, while the frame as a
whole stays as dark as it was. The scene gets its dread from distance, number and silence between strikes, never from a white flash. When
a choice makes a frame more spectacular but costs this mood, keep the mood.

Most of the picture is lit cloud, so cloud and light transport decide whether this works. What the frames have in common:
1. **Light comes from inside and below.** The moon, every meteor and every fire is a real light that scatters through the clouds. Thin
   edges burn, thick cores stay dark (03, 04, 15).
2. **Shadows are coloured.** Blue-violet over dark land, red-brown in the fire, never grey or black.
3. **White is rare.** Only the hottest cores reach it, rolling off through yellow and orange (11, 12).
4. **Depth is stacked.** Several separate layers of cloud, ridge and haze between the camera and the horizon (01, 13).
5. **Detail at every scale.** Dust and near clouds keep cauliflower lobes down to a few pixels (10), and go soft only where thin.
6. **Slowness shows size.** Large things move slowly and steadily.
7. **One cold thing: the night itself.** The blue land and cloud that the fire has not reached yet. No blue lights, sparks or symbols in the sky.
   Everything on screen can be read as cause and effect: something falls, the cloud gives way, the ground answers.
8. **Film motion.** At 24 fps a near meteor jumps about 40 pixels per frame, a medium one 15, a wing tip about 8.
   Without motion blur that strobes. Blur them along their real path for half the frame interval, so a higher FPS setting shortens it.

## The scene

### The belt and the cycle
The belt is about 80 km wide and sweeps toward us, so its centre comes 1.5 km closer every second. It starts 230 km ahead, beyond the
horizon, and ends 130 km behind. The next belt follows 360 km after it, which makes the cycle 240 s with no reset anywhere: every place
on the ground simply knows when the belt last passed. Because the belt comes from ahead, land further ahead has burned longer ago, so
after it passes the glow fades with distance into dark land by itself.

| Time | Phase | What we see | Belt centre |
|---|---|---|---|
| 0 to 80 s | **Dark land** | Blue and quiet, ridges and old craters below. Distant barrages light up behind the ridges along the curved horizon and glow on the underside of the clouds (09, strip H). A single near meteor now and then. No dragon yet | 230 to 110 km ahead |
| 80 to 130 s | **Approach** | The barrages come nearer and closer together. The camera tilts up. The red moon burns through the overcast. Fire rains come down one after another, nearer each time. The moon's cracks begin to glow | 110 to 35 km ahead |
| 130 to 180 s | **Under the rain** | Something inside the moon throws itself against the shell. Shards burst out and strike the horizon below. Then the seal mends itself. Fire columns on both sides, clouds torn open, light close to frame 13. The largest shard is the size of a mountain | 35 km ahead to 40 km behind |
| 180 to 240 s | **Burnt land** | The camera tilts back down. The horizon takes the moon, its mended seams still glowing. Smoke, ember rivers and fresh craters glow below and die out toward the horizon, until the next belt flickers there | 40 to 130 km behind |

The phases blend into each other; the times say where one gives way to the next. Dark land and burnt land are on screen more than half
of the time and have to be beautiful by themselves. The flight covers 96 km per cycle, so with `?loop=1` the ground repeats every 96 km;
the live scene keeps changing.

### Camera, clouds and ground
- **Camera.** About 12 km up, under a torn overcast, over a planet of about 1500 km radius, so the
  horizon is 190 km away and visibly curved. Horizontal field of view 75 degrees at 21:9. Forward flight at about 0.4 km/s with a slow
  drift and at most 3 degrees of roll, no cuts: ground in mid-distance then passes at about 0.5 degrees per second. Over dark and burnt land the horizon sits 30% below the top of the frame (01), which leaves 10 degrees of sky.
  For the approach and the rain it sinks slowly to about 60%, which leaves 21, since the moon and the dragon do not fit otherwise.
- **Clouds.** One thick overcast above us, truly volumetric, already open in places. No deck below and no towers. It answers what comes through it:
  meteors light the walls of its wells, tear cloud out and drag it down behind them, and near strikes send a pressure wave through it.
- **Wind.** One slow, steady wind for smoke, dust, fire and sparks: smoke bows between the ground and the cloud it hangs from.
- **Hot air** trembles over fire and glowing ground, a pixel or two, in broad slow waves. Never in the sky.
- **Ground.** Plum-black rock against pale flats that shine a little (01, 09). Layered ridges and plains, scarred by craters of different ages, with ember rivers and scattered fires where the belt has
  passed. New craters have a raised rim, an ejecta blanket, rays and a glowing floor. Craters, fires and ember rivers cool over
  roughly 90 s. Small craters are bowls; large ones have terraces and a central peak. The film never shows a crater from above, so first download up to five public-domain NASA or USGS images
  into `reference/craters/`.

### Where the meteors come from
Three sources, so that the scene never depends on one spot in the sky:
- **The moon** gives the steady rain. Burning pieces of its shell trail fire as they fall into the belt (19, strip G). It is about
  15 degrees wide, 41% of the frame height, and is the main light of the approach. First only its lower edge shows through the cloud (05),
  then all of it (06), then its shell cracks into glowing plates. It cracks and glows, but never bursts, so that it can rise
  again whole. From its first moment it sinks, slowly at first and faster once its seal has mended. Low down it reddens and dissolves
  into the air from below, until the horizon takes it.
- **Small ones land too.** Even the tiny embers far off strike the ground that is there, with a round spark and a little light. What trails a meteor falls on after it has struck. Near strikes throw dark blocks that drag smoke among the burning pieces, land and raise a little dust.
- **Fire rains** are the recurring motif, seven in a cycle: a volley of six to thirteen strikes among many small ones, falling out of the overcast itself,
  which glows from within where they come through and gives them shreds of cloud to drag along. No hole opens for them on cue.
- **The seal**, once a cycle. Six times between 147 and 168 s, at uneven intervals, what is held inside tries to spread its wings and cannot. It strains
  against the shell for two seconds, trembling harder and harder; the cracks flare, and the plates that will go open by a hair without rattling.
  Then five or so small, uneven plates snap off like the bars of a cage and fly outwards, spinning, with a burst of light through the
  hole, splinters and embers. One piece of each push strikes the horizon, hard, one of them the size of a mountain; the rest burn up. A thin haze hangs in
  the holes. About nine seconds after each push a web of golden threads knits in from the rim and the crust closes behind it. The seams glow on and cool
  while the moon sets.
- **The belt's largest stones** come down along the whole horizon at the same time, six of them, slowly.

### Meteors and impacts
- **Meteors, in three sizes.** Dozens of tiny embers far away near the horizon (01). Medium ones crossing slowly, with head, breaking
  fragments and a long smoke trail (07, 08). Large ones near the camera, every 30 to 40 s over dark land and every 10 s or so under the
  rain: the cloud glows before the meteor appears, it punches through, and the hole keeps a lit rim and closes over about 30 s (03,
  strip A).
- **Distant barrages.** The main event over dark land, 100 km away and more, with the strike itself hidden behind a ridge or the horizon. Three
  to six strikes along one stretch of it, 2 to 6 s apart, then 10 to 20 s of darkness. Each glow builds over about 3 s, outlines the ridges
  in front, colours the clouds above, throws a red light over the land towards us and dies down over 10 s or more. Smoke hangs where each came down. Tiny meteors keep falling into it.
- **Nearer impacts.** Under the rain most fall 40 to 120 km away. A flash that spreads through the clouds (09), a pressure ring that pushes the
  overcast outward, ember arcs (14), a fire column up to 20 km tall, about a third of the frame height at 100 km (11, 12), then a dust column
  that climbs through the hole and drifts (10). Seen from this altitude it all runs several times slower than in the close-up strips.

### What is held in the moon
- **The dragon of the film, sealed**, in one pose: shut in behind its own wings as at 4:48, knuckles high and uneven, the skin hanging between long
  finger bones, claws and tail below. Its head is bowed out of sight: no face, no eyes. It never gets out, and is seen only through the holes,
  black against the fire: the shell is stone, and nothing shows through it. That is why
  the cycle can repeat: once in every cycle the seal nearly fails, and is mended.
- **Look.** Black, with embers only along its bones; the skin lets a little of the fire through. Everything soft and half lost in haze.
- **Motion.** Strain, tremble, a jerk outwards as the shell gives, then it sags. It never slides or turns.
- **Without it.** It can be switched off; the shell still strains and breaks, with only fire behind the holes.

## Numbers
Luma is linear-light luma of the final image, as defined in `reference/README.md`. Values marked *ours* are choices, not measurements.

| What | Target |
|---|---|
| Dark land | median luma 0.02 to 0.03, 99th percentile 0.05 to 0.25, no white |
| Approach | median 0.015 to 0.11, 99th percentile 0.25 to 0.75, no white |
| Under the rain | median 0.10 to 0.30, 99th percentile 0.84 to 0.98, white on at most 6% of pixels |
| Burnt land, *ours* | median 0.02 to 0.08, 99th percentile 0.30 to 0.80, white on at most 1% of pixels |
| Darkest areas, always | 5th percentile about 0.004 or higher, and tinted |
| Medium meteors | 0.10 to 0.15 frame widths per second (on a 16:9 frame), constant speed |
| Large near meteors | 0.3 rising to 0.7 frame heights per second |
| A distant strike (strip H) | glow builds in about 3 s and covers 3 to 4% of the frame; the frame's median luma rises by at most 10% |
| Flashes, *ours* | the frame's median luma at most doubles within 0.5 s; never three flashes in one second |
| Distances, sizes, speeds and times in *The scene*, *ours* | hold them within about 20%, or show me why another value looks better |
| Calm area, *ours* | the left quarter stays the quietest part of the frame, because desktop icons sit there |
| Long uptime, *ours* | scene time 0 and scene time three days later show the same precision: no jitter, no stepping |

## Performance
This PC: RTX 3080 Ti with 12 GB, 3440x1440, 174 Hz, Wallpaper Engine at 24 fps. Budgets are GPU time per frame at full output resolution
and full GPU clock, and are *ours*:

| Tier | GPU time, average | GPU busy at 24 fps | Meant for |
|---|---|---|---|
| Ultra | 20 ms | 48% | showing off |
| High, the default | 12 ms | 29% | this PC, all day |
| Medium | 6 ms | 14% | this PC while I work in Unity, and mid-range cards |
| Low | 3 ms | 7% | older cards |

- 24 fps leaves more time per frame than most real-time scenes get. Spend it on cloud and light samples within the frame, not on long
  temporal history: twelve frames of history are half a second here, which shows as light lagging behind every flash.
- High also has to hold at 60 fps, for when the setting is raised: above 36 fps it takes coarser clouds, since more frames share the work.
- At most 1 GB of video memory at High, because Unity shares the card.
- Tiers change sample counts, resolution and the land's mesh. All four show the same scene with the same composition.

## Wallpaper Engine
- Installed here: version 2.9.0.74, whose browser is Chromium 156. `probe/index.html` ran in it and drew with WebGPU on the RTX 3080 Ti,
  with `timestamp-query`, `shader-f16`, `subgroups` and `float32-filterable`.
- Follow the user's FPS setting from `applyGeneralProperties`, and run at 24 until it arrives. My setting is 24; the editor's preview
  reports 100. Nothing else limits the frame rate.
- Carry the remainder from frame to frame in the limiter. Restarting the interval at every drawn frame gave 21.9 fps instead of 24 on this
  174 Hz screen; carrying it gave 24.0.
- Assign `wallpaperPropertyListener` at the top level while the page loads.
- The page clock jumps after a pause: clamp the step, so the scene continues where it stopped.
- Size the canvas from `innerWidth` and `innerHeight`, without `devicePixelRatio`. Handle resize and a lost GPU device.
- User properties: quality, meteor activity, phase (the full cycle, or held on one of the four), dragon on or off, brightness, mouse
  parallax. Without any of them set, the defaults give the full scene.
- The app creates `project.json` on import; you only give me the `general.properties` entries to merge. Publishing is out of scope.

## Suggested route
Yours to replace where you know better:
- Clouds ray-marched at reduced resolution with temporal upsampling.
- A light volume around the camera that the moon, meteors, fires and impacts all write into, so cost does not grow with every light.
- One short list of events per frame, computed from time and seed, that clouds, ground, light volume and particles all read. That way
  the hole, the glow, the dust and the crater of one meteor always agree.

Where I expect trouble:
- Temporal history smears behind meteors and lags behind flashes, because the light changes faster than the history.
- Dark blue gradients band in 8 bits: dither the final image.
- Fine cloud and ridge detail shimmers near the horizon.
- Sprites or flat cards standing in for dust columns give the scene away at once.

## How to work
- You build this yourself in this session, without an implementer agent, and you look at your own captures constantly. Light, cloud, ground
  and colour meet in one image, so splitting them over agents would cost more than it saves. This replaces the hub-and-implementer
  setup in my global rules for this project.
- The only agents are visual critics (the `look-loop` skill): a fresh `critic` on Opus each round, which sees renders and references and
  never code or reasoning. `roles.txt` must name light, colour and cloud structure as targets, because the critic otherwise ignores them.
- Technical decisions are yours. Come to me for the look, at the three stops below.
- This prompt is my go for: the capture set, the recordings, the benchmark, the critic rounds and the crater images.
- Run `git init` first and commit locally on `main` after each milestone. Do not push. Ignore the video, `reference/` and all captures.

## Sharing the PC with Unity
I work in Unity on this PC while you build, so CPU, GPU and video memory are contended. Unity and Wallpaper Engine are mine: never close,
pause or restart them.
- **Never hang the GPU.** A shader that blocks it for about two seconds makes Windows reset the driver, and that can crash Unity with
  unsaved work. Every loop in a shader has a fixed upper limit, and a new or rewritten heavy shader first runs at quarter size.
- **Stay small.** One headless Chrome at a time, at below-normal priority, closed after each run. No live preview left running. Video is
  encoded on the graphics card's encoder (NVENC) or on at most four CPU threads.
- **Captures do not depend on speed.** They step scene time by exactly 1/24 s per frame, warm-up included, however long a frame takes. The
  same state gives the same picture with Unity busy or idle.
- **Timings do depend on it.** The same fixed shader took from 0.92 to 4.08 ms here, depending on the GPU's clock and load, and running at
  24 fps lowers the clock. So never read cost from a 24 fps run, and never from one reading:
  - Keep one small fixed shader as a yardstick, and record its best time at full clock once.
  - Measure cost at fixed scene times: 40 frames back to back without a frame limit, and take the 10th percentile.
  - Run the yardstick before and after. If its own 10th percentile is more than 10% above its record, the run was contended: repeat it later
    or mark it so, and never tune the look down because of it.

## Milestones
0. **Host check.** Done: WebGPU works in Wallpaper Engine.
1. **Cloud and light.** One fixed camera, both decks, one moving meteor light and the moon. Aim at frames 02, 03, 04 and 13 from the same
   code, changing only the lights. **Stop: show me the four captures beside their frames.** Everything else rests on this, so take the
   time it needs.
2. **Flight and ground.** Horizon, ridges, haze, scarred terrain, the camera's tilt, the belt passing as
   light only, and the exact loop. Aim at frames 01 and 09: send me one capture of a distant barrage beside frame 09, and go on.
3. **Meteors and impacts.** The full chain from glow to cooling crater, and the burnt land it leaves behind.
4. **Moon, fire rains and cycle.** All four phases, without the dragon. **Stop: show me the capture set, a recording of the cycle at half
   size and double speed, and 10 s under the rain at real speed and 24 fps.**
5. **What the moon holds.** Its silhouette first, until a critic who is not told names it a dragon (done), then the seal: strain, plates snapping, mending.
   **Stop: show me the seal breaking and mending, and the whole cycle.**
6. **Finish.** Grading, tiers, Wallpaper Engine properties. Then ask me to close Unity for the final benchmark, and I run it on my desktop.

Afterwards, only on my separate go: render one `?loop=1` cycle offline, above Ultra quality, into a video wallpaper. That is the lightest
tier of all, because the GPU then only decodes video.

## Verification
- **Capture set.** One command, under two minutes, at 3440x1440 and High. Six fixed scene times: dark land with a distant barrage, a near meteor inside a cloud,
  the moon with a fire rain, the seal at its widest, a dust column, burnt land with a fresh crater. Three strips of eight frames: near
  meteor, impact, the seal breaking and mending. One strip of twelve frames over the whole cycle. `?t=`, `?seed=` and `?tier=` select the state.
- **Numbers first.** The same command prints the luma values against the table, meteor speeds, and the difference between the first and
  last frame of the loop.
- **Critic.** At milestones 1, 4, 5 and 6, on fresh captures. Work continues until nothing above minor is left. A defect that survives two
  rounds comes to me with its pictures.
- **Benchmark.** GPU time per pass at twelve scene times spread over the cycle, the heaviest moments included, measured as in *Sharing the PC
  with Unity*. High at the end of every milestone, all tiers at milestone 6.
- **Pacing, at milestone 6 with Unity closed.** 60 s at High and 24 fps through the heaviest part of the cycle: an average of 24.0 fps and no
  interval above 52 ms, which is one screen refresh late. Then 20 s at 60 fps.
- **Headless Chrome, tested on this PC.** Chrome 154 with `--headless=new` reaches the real GPU from `file://`, with `timestamp-query`,
  `shader-f16` and `subgroups`, and takes no focus.
  - Drive it over the DevTools protocol from Node 24, which needs no packages. `Page.captureScreenshot` captures the WebGPU canvas.
  - Set the size with `Emulation.setDeviceMetricsOverride`: `--window-size=3440,1440` gives a 3424x1345 page.
  - Avoid `--virtual-time-budget`: the GPU adapter never arrived under it.
  - Add `--enable-webgpu-developer-features` for fine timestamps.

## Done when
The numbers hold, all four tiers meet their budgets, the critic's last pass has nothing above minor, and it runs on my desktop in Wallpaper
Engine. Hand over `index.html`, its size, the benchmark, the property entries and the critic's final report.
