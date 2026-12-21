// ---- quality tiers: sample counts and internal resolution only; the scene is the same on all four
const TIERS = {
  ultra:  { div: 1.5, steps: 150, stepK: 0.0042, vol: [224, 96, 144], bloom: 7 },
  high:   { div: 2,   steps: 150, stepK: 0.0045, vol: [176, 76, 120], bloom: 7 },
  medium: { div: 2.6, steps: 80,  stepK: 0.0090, vol: [128, 56, 88],  bloom: 6 },
  low:    { div: 3.5, steps: 60,  stepK: 0.0130, vol: [96, 42, 64],   bloom: 6 },
};
