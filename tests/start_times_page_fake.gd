extends StartTimesPage
## A page a test holds: a clock it sets, a picture it draws by hand, facts it answers and a record of
## what it was asked and shown.

## What the clock answers next; each reading moves it on by `step`.
var now := 0.0
var step := 0.0
## Called at each reading of the clock, when given.
var on_reading := Callable()
## What `facts()` answers.
var told := {}
## Whether the page has already put up the figures of a first start.
var put_up := false
## Every call, by name, in order.
var asked: Array[String] = []
## Every clock reading handed out.
var readings: Array[float] = []
## What was shown: one `[line, button, file_name, text]` a call.
var shown: Array = []
var _waiting: Array[Callable] = []

## Overrides StartTimesPage.seconds_since_the_page_opened.
func seconds_since_the_page_opened() -> float:
	asked.append("clock")
	if on_reading.is_valid():
		on_reading.call()
	var reading := now
	now += step
	readings.append(reading)
	return reading

## Overrides StartTimesPage.after_the_next_picture.
func after_the_next_picture(callback: Callable) -> void:
	asked.append("picture")
	_waiting.append(callback)

## Draws the picture everything that waits for one is waiting for.
func draw() -> void:
	var due := _waiting
	_waiting = []
	for callback: Callable in due:
		callback.call()

## Overrides StartTimesPage.facts.
func facts() -> Dictionary:
	asked.append("facts")
	return told

## Overrides StartTimesPage.has_put_up_figures.
func has_put_up_figures() -> bool:
	asked.append("put up?")
	return put_up

## Overrides StartTimesPage.show_figures.
func show_figures(line: String, button: String, file_name: String, text: String) -> void:
	asked.append("show")
	shown.append([line, button, file_name, text])

## Overrides StartTimesPage.put_figures_away.
func put_figures_away() -> void:
	asked.append("away")
