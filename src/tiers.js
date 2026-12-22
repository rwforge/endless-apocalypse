// ---- quality tiers: resolution, sample counts and mesh only; the scene is the same on all four
// scale: size of the picture against the screen; div: size of the clouds against the picture; steps, stepK: how many steps a ray may take, and how long they are;
// fast: what changes above 36 frames a second, where more frames share the work
const TIERS = {
  ultra:  { scale: 1,    div: 1.6, steps: 170, stepK: 0.0042, vol: [224, 96, 144], bloom: 7, mesh: [1300, 1100], fast: { div: 2, steps: 110, stepK: 0.0055 } },
  high:   { scale: 1,    div: 2,   steps: 104, stepK: 0.0054, vol: [176, 76, 120], bloom: 7, mesh: [960, 860],   fast: { div: 2.3, steps: 64, stepK: 0.0095 } },
  medium: { scale: 0.80, div: 2.25, steps: 67, stepK: 0.0096, vol: [128, 56, 88],  bloom: 6, mesh: [720, 640] },
  low:    { scale: 0.60, div: 2.5, steps: 46,  stepK: 0.0150, vol: [96, 42, 64],   bloom: 6, mesh: [560, 480] },
};
