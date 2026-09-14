export function canUseGameplayAction(state) {
  return state.gameState === 'playing'
    && !state.isPaused
    && state.player?.hp > 0;
}
