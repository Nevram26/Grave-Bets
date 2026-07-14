export const STEP_MS = 1000 / 60;
export const MAX_FRAME_MS = 250;
export const MAX_STEPS = 8;

export function createFixedStepper(update, {
  stepMs = STEP_MS,
  maxFrameMs = MAX_FRAME_MS,
  maxSteps = MAX_STEPS,
} = {}) {
  let lastTimestamp = null;
  let accumulator = 0;
  const epsilon = stepMs * 1e-9;

  function reset() {
    lastTimestamp = null;
    accumulator = 0;
  }

  function advance(timestamp) {
    if (lastTimestamp === null) {
      lastTimestamp = timestamp;
      return 0;
    }

    const elapsed = Math.min(
      maxFrameMs,
      Math.max(0, timestamp - lastTimestamp),
    );
    lastTimestamp = timestamp;
    accumulator += elapsed;

    let steps = 0;
    while (accumulator + epsilon >= stepMs && steps < maxSteps) {
      update();
      accumulator = Math.max(0, accumulator - stepMs);
      steps += 1;
    }

    if (steps === maxSteps && accumulator + epsilon >= stepMs) {
      accumulator = 0;
    }
    return steps;
  }

  return { advance, reset };
}
