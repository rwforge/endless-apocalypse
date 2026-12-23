// ---- host: Wallpaper Engine's listener. Assigned while the page loads: its first events come only once.
const Q = new URLSearchParams(location.search);
// 24 frames a second is Wallpaper Engine's setting, which it sends; a plain browser tab gets 60, the capture tools 24
const settings = { fps: +Q.get('fps') || (Q.has('driven') ? 24 : 60), hosted: false, quality: 'high', activity: 1, phase: 'cycle', dragon: true, brightness: 1, parallax: false, paused: false, dirty: 0 };
window.wallpaperPropertyListener = {
  applyGeneralProperties(p) { settings.hosted = true; if (p.fps) { settings.fps = p.fps; settings.dirty++; } },
  applyUserProperties(p) {
    settings.hosted = true;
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
