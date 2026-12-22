// ---- quality tiers: sample counts, internal resolution and mesh only; the scene is the same on all four
const TIERS = {
  ultra:  { div: 1.6, steps: 170, stepK: 0.0042, vol: [224, 96, 144], bloom: 7, mesh: [1300, 1100] },
  high:   { div: 2,   steps: 120, stepK: 0.0050, vol: [176, 76, 120], bloom: 7, mesh: [960, 860] },
  medium: { div: 2.6, steps: 64,  stepK: 0.0100, vol: [128, 56, 88],  bloom: 6, mesh: [720, 640] },
  low:    { div: 3.5, steps: 44,  stepK: 0.0160, vol: [96, 42, 64],   bloom: 6, mesh: [560, 480] },
};
