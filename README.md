# Endless Apocalypse

## A non-interactive flythrough of a dying planet

A slow, endless flight through a storm of falling stars, drawn live by your graphics card. One HTML file of about 180 KB, to watch in the
browser or run as a wallpaper.

**[▶ Watch the video on YouTube](https://www.youtube.com/watch?v=kfnYrs--i9Q)** · **[Run it live in your browser](https://rwforge.github.io/endless-apocalypse/)**

![A cracked, burning moon breaks open over fire columns and dust clouds](.github/screenshots/seal.jpg)

## What you see

A belt of meteor rain circles the planet like a weather front. Every four minutes it sweeps over you: first a glow behind far ridges, then
fire all around, then burnt land. Behind it sinks a cracked red moon with something sealed inside, which almost gets out once a cycle.

There are no images, models or video files in it. Clouds, dust, land, craters and moon are all made by code on your graphics card.

| | |
|---|---|
| ![Dark land, a distant strike](.github/screenshots/dark.jpg) | ![Dust and fire of a near impact](.github/screenshots/impact.jpg) |

## Try it

Open the live link, or download [`index.html`](index.html) and open it; it works offline. It needs **WebGPU** and a decent graphics card,
and is tested in desktop Chrome on an RTX 3080 Ti only. The first start takes a few seconds while the shaders are built.

Add options to the address, such as `?tier=low&phase=rain`:

| Option | Values |
|---|---|
| `tier` | `low`, `medium`, `high` (default), `ultra` |
| `phase` | stay in one part: `dark`, `approach`, `rain`, `burnt` |
| `seed` | a number: other meteors |
| `fps` | frame rate limit, 60 by default |
| `t` | seconds into the flight to start at; the first near meteor falls at about 84 |
| `loop=1` | a cycle whose last frame meets its first |

The tiers were built to a budget of 3, 6, 12 and 20 ms of GPU time a frame, at 3440x1440 on that RTX 3080 Ti.

## As a wallpaper

In Wallpaper Engine, create a wallpaper from `index.html`. For the settings (quality, phase, meteor activity, brightness, the dragon,
mouse parallax), merge `wallpaper-engine-properties.json` into the `project.json` it creates.

## How it works

- WebGPU and WGSL directly, with no engine or library. Clouds and dust are ray-marched volumes.
- Every meteor, fire and the moon light one shared volume around the camera, so clouds, dust and land all react to the same strike.
- Everything on screen follows from the time and a seed, so any moment can be drawn again exactly.

The source is in `src/`; `node build.mjs` joins it into `index.html` and needs nothing but Node.js.

## How it was made

With Claude Code (Opus 5.6), from a written brief and a lot of looking. [`PROMPT.md`](PROMPT.md) is that brief, and
[`CLAUDE.md`](CLAUDE.md) holds what was decided, and dropped, along the way.

The single-file format was inspired by [Abyssal Garden](https://github.com/Noniv/abyssal-garden), the light and mood by the Final Fantasy XIV
cinematic "End of an Era". This is a fan work with no game assets in it, and it is not affiliated with Square Enix.
One hash function comes from Dave Hoskins' "Hash without Sine" (MIT).

## License

[MIT](LICENSE)
