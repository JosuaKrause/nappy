class_name StartTimes
extends RefCounted
## The seconds one start of the page took, shown in a line on the page and offered as a file to save,
## under the page's `?starttimes=1` alone. It is what the new game's page shows too, so that the two
## starts are compared by the same two moments (docs/TELEMETRY.md, "The page's start, in seconds").
##
## Both figures are seconds of the browser's own clock since it began to open the page
## (`performance.now()`, counted from `performance.timeOrigin`), since most of the wait comes before
## the game's first line. The two moments:
##
## - **The city stands** (`city_stands()`): the run's city is generated and its scene built, and the
##   day is not yet planned.
## - **She could walk** (`she_can_walk_from_the_next_picture()`): the first picture drawn once the
##   start's work is done and what opens play is on the screen (the title, or the escape's title or
##   brief). The player's time on that screen is not counted, nor day 1's opening shot, which starts
##   at their press.
##
## The line stands on the screen that opens play and goes when play begins (`play_begins()`), since no
## place on the picture is free of the day's buttons and meters at every window shape.
##
## Counted once a page: a reload of the scene reads no clock. View layer: the root tells it the two
## moments and the start of play, and it listens to nothing else.

## What the page's clock answered for each moment, or -1 for one that did not happen.
var _city_seconds := -1.0
var _walk_seconds := -1.0
var _page: StartTimesPage

func _init(page: StartTimesPage) -> void:
	_page = page

## The figures of this start, or null where there are none to take: the page's address did not ask,
## in which case `page` is not asked anything, or the page has already put up those of its first start.
static func for_this_start(config: RunConfig, page: StartTimesPage) -> StartTimes:
	if not config.asks_for_start_times() or page.has_put_up_figures():
		return null
	return StartTimes.new(page)

## The run's city is built.
func city_stands() -> void:
	_city_seconds = _page.seconds_since_the_page_opened()

## The start's work is done: the next picture drawn is the first she could walk from, and the line is
## put up as it is drawn.
func she_can_walk_from_the_next_picture() -> void:
	_page.after_the_next_picture(_she_can_walk)

## Play begins: the line is put away. The figures were read and saved on the screen before it.
func play_begins() -> void:
	_page.put_figures_away()

func _she_can_walk() -> void:
	_walk_seconds = _page.seconds_since_the_page_opened()
	var file_name := "nappy-start-times-%s.json" \
			% Time.get_datetime_string_from_system().replace(":", "-")
	_page.show_figures(_line(), Texts.START_TIMES_SAVE, file_name, _file_text())

## The line the page shows. A start that built no city (the escape resumed in its building) says only
## the second figure.
func _line() -> String:
	if _city_seconds < 0.0:
		return Texts.START_TIMES_NO_CITY % _walk_seconds
	return Texts.START_TIMES % [_city_seconds, _walk_seconds]

## The file: the build, the two figures and what the browser tells of the download, the screen and
## itself. Nothing about the player and nothing of their run.
func _file_text() -> String:
	var figures := {
		"schema": "nappy-start-times",
		"schema_version": 1,
		"build": BuildInfo.build_text(),
		"city_stands_seconds": _rounded(_city_seconds),
		"she_can_walk_seconds": _rounded(_walk_seconds),
	}
	figures.merge(_page.facts())
	return JSON.stringify(figures, "  ")

static func _rounded(seconds: float) -> Variant:
	if seconds < 0.0:
		return null
	return snappedf(seconds, 0.001)
