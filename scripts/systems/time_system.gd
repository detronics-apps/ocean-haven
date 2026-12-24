extends Node
## Autoload "GameClock": the day number and time of day.

signal new_day(day: int)
## The ranger slept through the night (HUD fades and says good morning).
signal slept
## Night falls (BEDTIME_HOUR).
signal dusk

## Sleeping is allowed from this hour until WAKE_HOUR.
const BEDTIME_HOUR := 19.0
const WAKE_HOUR := 6.0

## Real seconds per in-game day (tunable).
const DAY_LENGTH := 600.0
## A year is four seasons of SEASON_DAYS: 60 days, about as long as the whole story takes (the
## owner: a 10-hour game). The ranger lands in late winter, so spring starts on day WINTER_LEFT + 1,
## and a year is up when the season clock's arrow is back where it began (day 61). Players never see
## a day or year number: only the clock (SeasonClock) and words ("a summer morning").
const SEASON_DAYS := 15
const YEAR_DAYS := 60
const WINTER_LEFT := 3
const SEASONS: Array[StringName] = [&"spring", &"summer", &"autumn", &"winter"]

var day := 1
## 0.0 = midnight, 0.25 = 6am, 0.5 = noon. A new game starts at about 7am.
var time_of_day := 0.3


func _process(delta: float) -> void:
	advance(delta)


func advance(seconds: float) -> void:
	var before := time_of_day
	time_of_day += seconds / DAY_LENGTH
	if before < BEDTIME_HOUR / 24.0 and time_of_day >= BEDTIME_HOUR / 24.0:
		dusk.emit()
	while time_of_day >= 1.0:
		time_of_day -= 1.0
		day += 1
		new_day.emit(day)


## Days since the game began, e.g. 3.5 = noon on Day 3. For measuring durations.
func now() -> float:
	return day + time_of_day


func is_night() -> bool:
	var hour := time_of_day * 24.0
	return hour >= BEDTIME_HOUR or hour < WAKE_HOUR


## Which night it is: the day it began on (after midnight, and on waking, still last night's).
func night() -> int:
	return day if time_of_day * 24.0 > WAKE_HOUR + 0.01 else day - 1


## Skips to the next morning (Minecraft-style).
func sleep_until_morning() -> void:
	var wake := WAKE_HOUR / 24.0
	if time_of_day > wake:
		day += 1
		new_day.emit(day)
	time_of_day = wake
	slept.emit()


## Year 1, 2, ... since the ranger landed (days 1-60 are year 1).
func year(on_day := -1) -> int:
	return (_day_or(on_day) - 1) / YEAR_DAYS + 1


## How far round the season clock's arrow is: 0 (the top: the day the ranger landed) to 1.
func year_turn() -> float:
	return fposmod(now() - 1.0, float(YEAR_DAYS)) / YEAR_DAYS


## "spring", "summer", "autumn" or "winter".
func season(on_day := -1) -> StringName:
	return SEASONS[_since_spring(on_day) / SEASON_DAYS]


## Day 1-15 of the season.
func day_of_season(on_day := -1) -> int:
	return _since_spring(on_day) % SEASON_DAYS + 1


func _since_spring(on_day: int) -> int:
	return posmod(_day_or(on_day) - 1 - WINTER_LEFT, YEAR_DAYS)


## The first day `season_name` starts after time `time` (a GameClock.now()), e.g. the next
## spring after a turtle hatched.
func next_season_start(season_name: StringName, time: float) -> int:
	var start := WINTER_LEFT + 1 + SEASONS.find(season_name) * SEASON_DAYS - YEAR_DAYS
	while start <= time:
		start += YEAR_DAYS
	return start


## When game day `on_day` was, in words: "in late winter" (the first days), "in your first spring".
func when_text(on_day: int) -> String:
	var turn := floori(float(on_day - 1 - WINTER_LEFT) / YEAR_DAYS)
	if turn < 0:
		return "in late winter"
	return "in your %s %s" % [["first", "second", "third", "fourth", "fifth"][turn] if turn < 5 else "%dth" % (turn + 1), season(on_day)]


## What the ranger wakes up to: "A summer morning", "A late winter morning" (never a number).
func morning_text() -> String:
	var into := day_of_season()
	var part := "An early " if into <= 4 else "A late " if into > SEASON_DAYS - 4 else "A "
	return part + "%s morning" % season()


func _day_or(on_day: int) -> int:
	return day if on_day < 0 else on_day


## Kid-friendly name for the time of day.
func period() -> String:
	var hour := time_of_day * 24.0
	if hour < 5.0:
		return "Night"
	if hour < 12.0:
		return "Morning"
	if hour < 17.0:
		return "Afternoon"
	if hour < 21.0:
		return "Evening"
	return "Night"
