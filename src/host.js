// ---- host: Wallpaper Engine's listener. Assigned while the page loads: its first events come only once.
const Q = new URLSearchParams(location.search);
// 24 frames a second is Wallpaper Engine's setting, which it sends; a plain browser tab gets 60, the capture tools 24
const settings = { fps: +Q.get('fps') || (Q.has('driven') ? 24 : 60), quality: 'high', activity: 1, phase: 'cycle', dragon: true, brightness: 1, parallax: false, paused: false, dirty: 0 };
// the loading screen: a browser tab only, a wallpaper and the capture tools go without. It fades out over the first frames
const loader = document.getElementById('l'); let loadedPart = 0; // 0 while the land is made, 0.5 while the scene's passes are built
if (Q.has('driven')) loader.remove();
const progress = (share) => loader.style.setProperty('--p', loadedPart + share / 2);
const loaded = () => { loader.className = 'done'; setTimeout(() => loader.remove(), 1600); };
window.wallpaperPropertyListener = {
  applyGeneralProperties(p) { loader.remove(); if (p.fps) { settings.fps = p.fps; settings.dirty++; } },
  applyUserProperties(p) {
    loader.remove();
    if (p.quality) settings.quality = String(p.quality.value);
    if (p.activity) settings.activity = Math.min(2, Math.max(0, +p.activity.value));
    if (p.phase) settings.phase = String(p.phase.value);
    if (p.dragon) settings.dragon = !!p.dragon.value;
    if (p.brightness) settings.brightness = Math.min(2, Math.max(0.3, +p.brightness.value));
    if (p.parallax) settings.parallax = !!p.parallax.value;
    settings.dirty++;
  },
  setPaused(v) { settings.paused = v; },
};
const say = (m) => { document.getElementById('e').textContent = m; };
