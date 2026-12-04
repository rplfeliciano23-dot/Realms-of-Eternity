class_name WFClimateSystem
extends RefCounted
signal day_advanced(day: int, season: StringName, weather: StringName)
signal season_changed(season: StringName)
signal weather_changed(weather: StringName)
const SEASONS: Array[StringName] = [&"spring", &"summer", &"autumn", &"winter"]
const WEATHER_BY_SEASON := {
    &"spring": [&"clear", &"cloudy", &"rain", &"rain", &"storm"],
    &"summer": [&"clear", &"clear", &"cloudy", &"rain", &"storm"],
    &"autumn": [&"clear", &"cloudy", &"rain", &"rain", &"storm"],
    &"winter": [&"clear", &"cloudy", &"snow", &"snow", &"storm"]
}
@export_range(1, 90) var days_per_season: int = 7
var day: int = 1
var season_index: int = 0
var weather: StringName = &"clear"
var seed: int = 27491
var _rng := RandomNumberGenerator.new()
func _init(world_seed: int = 27491) -> void:
    seed = world_seed
    _rng.seed = seed
    _roll_weather()
func season() -> StringName:
    return SEASONS[posmod(season_index, SEASONS.size())]
func day_of_season() -> int:
    return posmod(day - 1, maxi(1, days_per_season)) + 1
func is_raining() -> bool:
    return weather == &"rain" or weather == &"storm"
func is_snowing() -> bool:
    return weather == &"snow"
func temperature_for_biome(biome: StringName) -> float:
    var base := 18.0
    match biome:
        &"desert": base = 34.0
        &"snow", &"mountain": base = -2.0
        &"swamp", &"jungle": base = 27.0
        &"ocean", &"coast", &"beach": base = 21.0
        &"forest", &"plains": base = 19.0
    match season():
        &"spring": base += 2.0
        &"summer": base += 9.0
        &"autumn": base -= 3.0
        &"winter": base -= 11.0
    if weather == &"rain" or weather == &"storm":
        base -= 3.0
    elif weather == &"snow":
        base -= 6.0
    return base
func advance_day() -> Dictionary:
    day += 1
    var previous_season := season()
    season_index = int(floor(float(day - 1) / float(maxi(1, days_per_season)))) % SEASONS.size()
    var previous_weather := weather
    var next_weather := _roll_weather()
    if season() != previous_season:
        season_changed.emit(season())
    if next_weather != previous_weather:
        weather_changed.emit(next_weather)
    day_advanced.emit(day, season(), weather)
    return {"day": day, "season": season(), "weather": weather, "rained": is_raining()}
func _roll_weather() -> StringName:
    var options: Array = WEATHER_BY_SEASON.get(season(), [&"clear"])
    weather = StringName(str(options[_rng.randi_range(0, options.size() - 1)]))
    return weather
func to_save() -> Dictionary:
    return {"day": day, "season_index": season_index, "weather": String(weather), "seed": seed, "rng_state": _rng.state, "days_per_season": days_per_season}
func load_save(data: Dictionary) -> void:
    day = maxi(1, int(data.get("day", 1)))
    days_per_season = clampi(int(data.get("days_per_season", days_per_season)), 1, 90)
    seed = int(data.get("seed", seed))
    season_index = posmod(int(data.get("season_index", floori(float(day - 1) / float(days_per_season)))), SEASONS.size())
    var saved_weather := StringName(str(data.get("weather", "clear")))
    if [&"clear", &"cloudy", &"rain", &"storm", &"snow"].has(saved_weather):
        weather = saved_weather
    else:
        weather = &"clear"
    _rng.seed = seed
    _rng.state = int(data.get("rng_state", _rng.state))
