extends RefCounted

# Returns the uninterrupted progress for a single disabled pilot.
static func advance(progress: float, distance: float, rescuer_alive: bool,
		delta: float, radius: float, duration: float) -> float:
	if not rescuer_alive or distance > radius:
		return 0.0
	return duration if progress + delta >= duration - 0.000001 else progress + delta
