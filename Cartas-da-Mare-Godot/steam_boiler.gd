extends RefCounted

const CAPACITY := 112.0
const BASE_BURN_RATE := 0.46
const WOOD_HEAT := 27.0
const COAL_HEAT := 53.0
const WOOD_PRICE := 3
const COAL_PRICE := 4

static func stoke(state: Dictionary, fuel: String) -> bool:
	if fuel not in ["wood", "coal"] or state[fuel] <= 0 or state.boiler_heat >= CAPACITY:
		return false
	state[fuel] -= 1
	var heat := WOOD_HEAT if fuel == "wood" else COAL_HEAT
	state.boiler_heat = minf(CAPACITY, state.boiler_heat + heat)
	return true

static func power(state: Dictionary, throttle: float, weather: float, upgraded: bool, delta: float, fuel_multiplier: float = 1.0) -> float:
	if throttle < 0.01:
		state.steam_pressure = move_toward(float(state.steam_pressure), 0.35 if state.boiler_heat > 0.0 else 0.0, delta * 0.22)
		return 0.0
	var burning: bool = state.boiler_heat > 0.0
	var goal := 1.0 if burning else 0.0
	state.steam_pressure = move_toward(float(state.steam_pressure), goal, delta * (0.54 if burning else 0.69))
	if not burning:
		return 0.0
	var efficiency := 0.79 if upgraded else 1.0
	var cost := BASE_BURN_RATE * throttle * (0.30 + 0.70 * throttle) * (1.0 + weather * 0.29) * efficiency
	state.boiler_heat = maxf(0.0, float(state.boiler_heat) - cost * fuel_multiplier * delta)
	return lerpf(0.46, 1.0, float(state.steam_pressure))
