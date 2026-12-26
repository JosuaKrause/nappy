extends RefCounted
## `StartTimes`, the seconds a start of the page took, on a fake page: that the word in the address,
## and nothing else, asks for them; that the two moments are read off the page's clock as each comes;
## and what the line and the file say. That `main` tells it the two moments is `tests/test_main.gd`'s,
## and that the browser's own page shows the line is `tools/web-template/browser-check.mjs`'s.

const Page := preload("res://tests/start_times_page_fake.gd")

func run(t: TestRunner) -> void:
	_test_the_word_alone_asks(t)
	_test_without_the_word_nothing_is_asked_of_the_page(t)
	_test_a_reload_counts_nothing(t)
	_test_the_two_moments_make_the_line_and_the_file(t)
	_test_a_start_with_no_city_says_the_second_figure(t)
	_test_the_starts_end_puts_the_line_away(t)
	_test_a_start_over_before_its_picture_shows_nothing(t)

## A release page's configuration under `query`.
static func _page_config(query: String) -> RunConfig:
	return RunConfig.parse(PackedStringArray(), query, false)

func _test_the_word_alone_asks(t: TestRunner) -> void:
	t.check(_page_config("?starttimes=1").asks_for_start_times(),
			"?starttimes=1 asks on a release page with no ?debug=1")
	t.check(_page_config("?seed=4&starttimes=1").asks_for_start_times(),
			"?starttimes=1 asks beside another parameter")
	for query: String in ["", "?debug=1", "?starttimes=0", "?starttimes", "?framerecord=1"]:
		t.check(not _page_config(query).asks_for_start_times(), "'%s' does not ask" % query)

func _test_without_the_word_nothing_is_asked_of_the_page(t: TestRunner) -> void:
	var page := Page.new()
	t.check(StartTimes.for_this_start(_page_config("?debug=1"), page) == null,
			"a page without the word has no figures to take")
	t.check(page.asked.is_empty(), "and nothing is asked of it (asked: %s)" % [page.asked])

func _test_a_reload_counts_nothing(t: TestRunner) -> void:
	var page := Page.new()
	page.has_line = true
	t.check(StartTimes.for_this_start(_page_config("?starttimes=1"), page) == null,
			"a page that has its first start's line takes no other figures")

func _test_the_two_moments_make_the_line_and_the_file(t: TestRunner) -> void:
	var page := Page.new()
	page.told = {"download_bytes": 26500000, "download_seconds": 28.5, "from_cache": false,
			"screen": {"width": 393, "height": 852}, "browser": "a browser"}
	var times := StartTimes.for_this_start(_page_config("?starttimes=1"), page)
	page.now = 31.2504
	times.city_stands()
	page.now = 40.0
	times.she_can_walk_from_the_next_picture()
	t.check(page.shown.is_empty() and page.readings.size() == 1,
			"nothing is shown and the second moment is not read until a picture is drawn")
	page.now = 41.5
	page.draw()
	t.check(page.shown.size() == 1, "one line is put up (%d)" % page.shown.size())
	var line: String = page.shown[0][0]
	t.check(line == Texts.START_TIMES % [31.2504, 41.5] and "31.3" in line and "41.5" in line,
			"the line gives the city's seconds and the walk's: '%s'" % line)
	var file_name: String = page.shown[0][2]
	t.check(file_name.begins_with("nappy-start-times-") and file_name.ends_with(".json"),
			"the file is named for what it is: %s" % file_name)
	var figures: Dictionary = JSON.parse_string(page.shown[0][3] as String)
	var keys := figures.keys()
	keys.sort()
	t.check(keys == ["browser", "build", "city_stands_seconds", "download_bytes",
			"download_seconds", "from_cache", "schema", "schema_version", "screen",
			"she_can_walk_seconds"], "the file holds the figures and nothing else: %s" % [keys])
	t.check(figures["city_stands_seconds"] == 31.25 and figures["she_can_walk_seconds"] == 41.5,
			"the file's two figures are the two readings: %s, %s"
			% [figures["city_stands_seconds"], figures["she_can_walk_seconds"]])
	t.check(figures["download_bytes"] == 26500000.0 and figures["from_cache"] == false,
			"what the browser told of the download goes in as told")

func _test_a_start_with_no_city_says_the_second_figure(t: TestRunner) -> void:
	var page := Page.new()
	var times := StartTimes.for_this_start(_page_config("?starttimes=1"), page)
	page.now = 12.0
	times.she_can_walk_from_the_next_picture()
	page.draw()
	var line: String = page.shown[0][0]
	t.check(line == Texts.START_TIMES_NO_CITY % 12.0, "the line says the walk alone: '%s'" % line)
	var figures: Dictionary = JSON.parse_string(page.shown[0][3] as String)
	t.check(figures["city_stands_seconds"] == null, "the file says no city stood")

func _test_the_starts_end_puts_the_line_away(t: TestRunner) -> void:
	var page := Page.new()
	var times := StartTimes.for_this_start(_page_config("?starttimes=1"), page)
	times.she_can_walk_from_the_next_picture()
	page.draw()
	times.the_first_start_is_over()
	times.the_first_start_is_over()
	t.check(page.asked.back() == "away" and page.asked.count("away") == 1,
			"the start's end takes the line off the screen, once: %s" % [page.asked])

func _test_a_start_over_before_its_picture_shows_nothing(t: TestRunner) -> void:
	var page := Page.new()
	var times := StartTimes.for_this_start(_page_config("?starttimes=1"), page)
	times.she_can_walk_from_the_next_picture()
	times.the_first_start_is_over()
	page.draw()
	t.check(page.shown.is_empty(), "no line is put up after the start is over: %s" % [page.asked])
