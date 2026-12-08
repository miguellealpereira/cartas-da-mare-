extends RefCounted

const CAPACITY := 112.0
const WOOD_HEAT := 27.0
const COAL_HEAT := 53.0
const WOOD_PRICE := 3
const COAL_PRICE := 4

static func use_fuel(state: Dictionary) -> bool:
	if state.boiler_heat > 0.5:
		return true
	if state.wood > 0 and (state.prefer_wood or state.coal == 0):
		state.wood -= 1
		state.boiler_heat = WOOD_HEAT
	elif state.coal > 0:
		state.coal -= 1
		state.boiler_heat = COAL_HEAT
	else:
		return false
	return true

static func power(state: Dictionary, throttle: float, weather: float, upgraded: bool, delta: float) -> float:
	if throttle < 0.01:
		state.steam_pressure = move_toward(float(state.steam_pressure), 0.35 if state.boiler_heat > 0.0 else 0.0, delta * 0.22)
		return 0.0
	var burning := use_fuel(state)
	var goal := 1.0 if burning else 0.0
	state.steam_pressure = move_toward(float(state.steam_pressure), goal, delta * (0.54 if burning else 0.69))
	if not burning:
		return 0.0
	var efficiency := 0.79 if upgraded else 1.0
	var cost := throttle * (0.30 + 0.70 * throttle) * (1.0 + weather * 0.29) * efficiency
	state.boiler_heat = maxf(0.0, float(state.boiler_heat) - cost * delta)
	return lerpf(0.46, 1.0, float(state.steam_pressure))

static func stock_seconds(state: Dictionary) -> float:
	return state.boiler_heat + state.wood * WOOD_HEAT + state.coal * COAL_HEAT
