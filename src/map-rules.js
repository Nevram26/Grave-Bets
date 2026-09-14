export function canTravelToNode(state, index) {
  return Boolean(
    state.isRoomCleared
    && state.mapData?.reachable?.includes(index),
  );
}
