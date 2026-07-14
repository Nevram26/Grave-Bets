import test from 'node:test';
import assert from 'node:assert/strict';
import {
  MAX_STEPS,
  STEP_MS,
  createFixedStepper,
} from '../src/fixed-step.js';

function runFrames(frameCount, frameMs) {
  let updates = 0;
  const stepper = createFixedStepper(() => { updates += 1; });
  stepper.advance(0);
  for (let frame = 1; frame <= frameCount; frame++) {
    stepper.advance(frame * frameMs);
  }
  return updates;
}

test('60 Hz and 120 Hz rendering produce equal simulation work', () => {
  const at60Hz = runFrames(60, 1000 / 60);
  const at120Hz = runFrames(120, 1000 / 120);
  assert.equal(at60Hz, at120Hz);
  assert.ok(at60Hz >= 59 && at60Hz <= 60);
});

test('a delayed frame is capped to the maximum step count', () => {
  let updates = 0;
  const stepper = createFixedStepper(() => { updates += 1; });
  stepper.advance(0);
  const steps = stepper.advance(1000);
  assert.equal(steps, MAX_STEPS);
  assert.equal(updates, MAX_STEPS);
});

test('excess catch-up time is discarded after the cap', () => {
  let updates = 0;
  const stepper = createFixedStepper(() => { updates += 1; });
  stepper.advance(0);
  stepper.advance(1000);
  const nextSteps = stepper.advance(1000 + STEP_MS);
  assert.equal(nextSteps, 1);
  assert.equal(updates, MAX_STEPS + 1);
});

test('reset prevents stale elapsed time from entering a new run', () => {
  let updates = 0;
  const stepper = createFixedStepper(() => { updates += 1; });
  stepper.advance(0);
  stepper.advance(100);
  stepper.reset();
  assert.equal(stepper.advance(5000), 0);
});
