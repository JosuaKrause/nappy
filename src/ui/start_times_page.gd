class_name StartTimesPage
extends RefCounted
## What `StartTimes` asks of the page the game runs on: its clock, what its browser tells of the
## start, the next picture drawn, and the line with its save button. Every answer is the browser's,
## through `JavaScriptBridge`; a test hands in a fake.
##
## The line is an element of the page's own over the canvas, not a game control: it is read at the
## phone's own text size, whatever the game's picture is scaled to, and a tap on its button neither
## steers her nor loses the tap the browser requires for a download. A touch anywhere else on it
## reaches the game under it.
##
## It is small enough to stand clear of the title's buttons on a phone held upright, where the
## picture is turned and one of them comes within about 70 px of the top of the page.

## The id of the element, by which a later start of the same page knows the first one had its line.
const _ID := "nappy-start-times"

## Seconds of the browser's clock since it began to open the page, or -1 where it has none.
func seconds_since_the_page_opened() -> float:
	var milliseconds: Variant = _ask("performance.now()")
	if milliseconds is float:
		var value: float = milliseconds
		return value / 1000.0
	return -1.0

## Calls `callback` once, when the next picture has been drawn.
func after_the_next_picture(callback: Callable) -> void:
	RenderingServer.frame_post_draw.connect(callback, CONNECT_ONE_SHOT)

## What the browser tells of this start, each null where it does not say: the bytes its own files
## came as (the page, the engine and the game's file), the seconds until the last of them had
## arrived, whether any came from its cache, the screen's size and the browser's own name.
func facts() -> Dictionary:
	var answer: Variant = _ask("""(function () {
		var files = performance.getEntriesByType('navigation').concat(
			performance.getEntriesByType('resource').filter(function (entry) {
				var at = new URL(entry.name, location.href);
				return at.origin === location.origin && /[.](js|wasm|pck)$/.test(at.pathname);
			}));
		var bytes = null, last = null, cached = null;
		files.forEach(function (entry) {
			last = Math.max(last || 0, entry.responseEnd / 1000);
			if (typeof entry.transferSize !== 'number') return;
			bytes = (bytes || 0) + entry.transferSize;
			cached = cached || (entry.encodedBodySize > 0 && entry.transferSize < entry.encodedBodySize);
		});
		return JSON.stringify({
			download_bytes: bytes,
			download_seconds: last,
			from_cache: cached,
			screen: {width: screen.width, height: screen.height, pixel_ratio: window.devicePixelRatio,
				window_width: window.innerWidth, window_height: window.innerHeight},
			browser: navigator.userAgent
		});
	})()""")
	var parser := JSON.new()
	if answer is String and parser.parse(answer as String) == OK and parser.data is Dictionary:
		return parser.data
	return {}

## Whether the page already has the line of a first start, shown or put away.
func has_its_line() -> bool:
	var answer: Variant = _ask("document.getElementById('%s') ? 'yes' : 'no'" % _ID)
	return answer is String and answer == "yes"

## Puts `line` at the top of the page with a button named `button` beside it, which saves `text` as
## the file `file_name` through the browser's download.
func show_figures(line: String, button: String, file_name: String, text: String) -> void:
	_ask("""(function (id, line, label, name, text) {
		var box = document.createElement('div');
		box.id = id;
		var style = box.style;
		style.position = 'fixed';
		style.top = '0';
		style.left = '50%%';
		style.transform = 'translateX(-50%%)';
		style.zIndex = '10';
		style.pointerEvents = 'none';
		style.display = 'flex';
		style.flexWrap = 'wrap';
		style.alignItems = 'center';
		style.justifyContent = 'center';
		style.gap = '2px 10px';
		style.width = 'max-content';
		style.maxWidth = '100vw';
		style.boxSizing = 'border-box';
		style.padding = '2px 8px';
		style.background = 'rgba(0,0,0,0.85)';
		style.color = '#fff';
		style.fontFamily = 'sans-serif';
		style.fontSize = '16px';
		style.lineHeight = '20px';
		var words = document.createElement('span');
		words.textContent = line;
		var save = document.createElement('button');
		save.textContent = label;
		save.style.fontSize = '16px';
		save.style.padding = '2px 10px';
		save.style.pointerEvents = 'auto';
		save.onclick = function () {
			var link = document.createElement('a');
			link.href = URL.createObjectURL(new Blob([text], {type: 'application/json'}));
			link.download = name;
			link.click();
			setTimeout(function () { URL.revokeObjectURL(link.href); }, 60000);
			var canvas = document.querySelector('canvas');
			if (canvas) canvas.focus();
		};
		box.appendChild(words);
		box.appendChild(save);
		document.body.appendChild(box);
	})(%s, %s, %s, %s, %s)""" % [JSON.stringify(_ID), JSON.stringify(line), JSON.stringify(button),
			JSON.stringify(file_name), JSON.stringify(text)])

## Takes the line off the screen for good. The element stays, and is made empty and unseen where no
## line was put up yet, so that the page knows its first start is over.
func put_figures_away() -> void:
	_ask("""(function (id) {
		var box = document.getElementById(id);
		if (!box) {
			box = document.createElement('div');
			box.id = id;
			document.body.appendChild(box);
		}
		box.style.display = 'none';
	})(%s)""" % JSON.stringify(_ID))

## Runs `script` on the page and answers its value, or null off the web.
func _ask(script: String) -> Variant:
	if OS.get_name() != "Web":
		return null
	return JavaScriptBridge.eval(script)
