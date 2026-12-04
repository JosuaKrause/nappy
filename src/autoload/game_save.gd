class_name GameSave
extends Node
## Persists a run to disk so the game can be closed and picked up again — see docs/MECHANICS.md,
## "Saving and resuming". Not an autoload and no static holds its state: **one `GameSave` is
## held by the `Sitting`**, which outlives the scene reloads that free the `main` using it, because
## the web flush below, the operation ids and the file's path outlive those reloads. `main` hands it
## the run's configuration each boot (`configure()`) and uses it; a suite builds its own, at a
## scratch path (`GameSave.new(path)`), and hands it to the boot it drives (`main.use_save()`). The
## pure policy and format (the `Result` words, `_file_data()`, `moment_result()`) stay `static`. **It is
## handed the run it reads or writes** (`run: RunState`) on every call that touches one — `main` hands
## the run it plays, a test whichever run it built, and `RunState` itself for its checkpoint — and
## names no autoload for it. Kept apart from the symbol that announces a write (`src/ui/`): a save
## module is data, the symbol is presentation, and the two only meet through `EventBus`.
##
## **The save is the run, never the moment inside a day.** The run's registered parts
## (`RunState.run_parts()`) say what a run holds and where in the file each part sits; this file
## only adds the facts a run does not know about itself — whether a day was under way when the
## file was written, which section of the escape it is in, and which build
## wrote it — and turns the result into JSON. *Asked for "that exact state", the crowd included, and overturned by the player to a
## restart at dawn that costs a nerve* — see docs/MECHANICS.md, "Saving and resuming", for what
## that costs and why.
##
## **Whether a walk was under way rides beside them too**, in one of two keys: `"day_under_way"` for a
## day, which a resume charges a nerve for, and `"section_under_way"` for a section of the escape,
## which a resume charges nothing for since the section's brief is its checkpoint. Either one flags the
## run's total time as short (`RunFacts.total_time_is_short()`), since the stretch walked is lost
## whichever it was.
##
## **The escape's section rides beside those, not inside the snapshot.** `"escape_section"` is a
## top-level key like `"day_under_way"`, so a file written before the escape was a run's ending is
## still a complete snapshot (`RunState.snapshot_is_complete()` asks only about `"state"`) and
## still resumes, reading as `DaySpec.Section.NONE` by absence. Putting it in
## the snapshot instead would have made every save on disk unreadable for the sake of one int.
## `"completed_resistance_alley_tiles"` rides the same way, for the same reason, reading as "none
## recorded" by absence. `"fenced_park"`/`"fenced_park_act"` ride the same way too: a save from
## before the one calm area a run could fence existed loads with none chosen, which is exactly what
## a run that has not reached act III looks like anyway.
##
## **The mode and the checkpoint ride the same way.** `"hard_mode"` is absent from a save
## written before there were two modes, which reads as normal mode; `"checkpoint"` is absent
## from one written before there were checkpoints, which reads as checkpoint zero, day 1 of the
## same city — see `RunCalendar.checkpoint()`. **A checkpoint is the run in exactly the
## shape the file carries it** (`RunStateRegistry.run_data()`, every key below but the ones
## about the file itself), so a field a later build adds to the save is in every checkpoint the
## moment it is in `run_data()`, and `RunStateRegistry.restore_run_data()` is the one function
## that reads both back.
##
## **One save, no slots.** `player_path()` is the only file this ever reads or writes on a real
## run, `_DEFAULT_PATH` for a release and a file of its own for a release candidate; a suite hands
## the constructor a scratch path instead, and
## `_uses_save()` is the one gate every read and write goes through so a dev flag, a headless boot
## or the test runner never touches either.
##
## **A write is not a save until the storage behind `user://` has kept it.** *(cozy-pelican,
## 2026-10-02: "we should show it until it is fully confirmed saved. also, if saving is
## unavailable it should show up with a strike through".)* Off the web the file closing is that
## confirmation. On the web the file lives in Emscripten's in-memory filesystem until a flush copies
## it into the browser's IndexedDB, so `write()` answers `Result.PENDING` and the flush's own
## callback settles it later — see `_flush()`. Like a deletion, a write tells `EventBus` that it began
## (`save_written`) and then whether it was kept (`save_write_settled`, at once off the web and
## after the flush on it), and `SaveIndicator` listens: the answer to a web save arrives seconds
## later, possibly after a scene reload has freed the `main` that saved, and a callable bound to
## `main` would then be dropped and leave the symbol shown for good.
##
## **Deleting the save is a change in the save state, and answers the same way.**
## *(cozy-pelican, 2026-10-02: "show deleting the save file with a save symbol as well. every
## change in the save state needs to show the symbol".)* `clear()` answers a `Result` like
## `write()` does and, on the web, is not kept until IndexedDB has dropped the file too, which
## only a flush's own answer says — see `_flush()`. It tells `EventBus` that it began (`save_deleted`)
## and then whether it was kept (`save_deletion_settled`, at once off the web and after the flush
## on it), which is how the symbol shows a deletion made when a run ends
## (`clear_when_a_run_ends()`), which cannot reach `main`'s indicator.
##
## **Every write and every deletion is one operation with its own id**, from `_new_operation()`,
## carried on its announcement and on its later answer alike. *(golden-otter, 2026-10-02: "if a new
## save succeeds it doesn't really matter if an old save failed. only the latest save action
## matters".)* The id is what lets the symbol tell which change an answer belongs to: only the
## change begun last decides what it shows, and an answer to a change a symbol never began — one
## announced before a scene reload, to a symbol that did not survive it — settles nothing there.

## Bumped only when the shape `RunStateRegistry.run_data()` writes changes, or when the city a seed
## generates changes (a save names the blocks, tiles and arcs of its seed's city, which a different
## generator no longer builds) — never for an ordinary release. **This is the whole of what makes a
## save "the running build cannot read": a newer build with the same format keeps finding an older
## build's save, and only a format change drops one.** The build string below is recorded for a
## person to read, not for this comparison.
const FORMAT_VERSION := 3

## The name `main` gives it under the `Sitting`, and what the next boot looks for there.
const NODE_NAME := "GameSave"

const _DEFAULT_PATH := "user://save.json"

## The release candidate's own save, the build of `main` at the site's `/rc/` (`player_path()`).
const _CANDIDATE_PATH := "user://save-rc.json"

## What one save moment came to — a write's or a deletion's, as `write()` and `clear()` return it.
## The bus carries the change's beginning and then whether it was kept (`EventBus.save_written` and
## `save_write_settled`, `save_deleted` and `save_deletion_settled`), never this enum.
enum Result {
	## Nothing was attempted: `_uses_save()` refused the run, the run has already ended (a write), or
	## there is no file to delete (a deletion). The symbol draws nothing, since nothing was meant
	## to change.
	REFUSED,
	## Written or deleted, and handed to the browser, which has not yet said whether it kept the
	## change. The answer arrives later, on `EventBus.save_write_settled` or
	## `EventBus.save_deletion_settled` with the same operation id the announcement carried, and
	## through the `settled` callable `write()` or `clear()` was given, if any.
	PENDING,
	## Kept: off the web the file closed or was removed; on the web IndexedDB reported the flush
	## done.
	CONFIRMED,
	## Meant to be kept and not kept: the file could not be written or removed, the page's storage
	## was refused at boot, or the flush failed after its one retry or never answered.
	FAILED,
}

## How long a web flush may go unanswered before it counts as failed. A flush of a save this size
## normally answers within a fraction of a second, and its one retry (see `_FLUSH_JS`) reopens
## the database first, which takes longer on a phone; past this the browser is not going to answer,
## and the symbol, held fully shown the whole time, would otherwise stay up for the rest of the
## session. It is several times the symbol's own one-second minimum
## (`SaveIndicator.MIN_SHOWN_SECONDS`) and longer than its fade, so a slow but working flush is not
## mistaken for a failed one; and it is short enough that the struck picture a timeout raises,
## fully shown for ten seconds from the strike (`SaveIndicator.MIN_STRUCK_SECONDS`), starts to
## fade fifteen seconds after the save began. **Counted in frames, each clamped to
## `MAX_FLUSH_STEP_SECONDS`**, not on the wall clock: a hidden tab runs no frames, and the first one
## after it comes back reports the whole time it was away, which would time out a flush the browser
## was never given the chance to run — and strike through a save that IndexedDB then reports kept,
## since a flush answers only once. A page left in the background and brought back is the very case
## the retry exists for. A flush the browser really never answers still times out, after this many
## seconds of frames actually drawn.
const FLUSH_TIMEOUT_SECONDS := 5.0

## The most one frame adds to a flush's wait — a quarter second, several times a slow frame on a
## phone and far under `FLUSH_TIMEOUT_SECONDS`, so no single frame, however long since the last
## one, can by itself time a flush out.
const MAX_FLUSH_STEP_SECONDS := 0.25

## The page-side half of a web flush, defined once on `window` by `_flush()`. **Evaluated in
## `JavaScriptBridge.eval()`'s default, non-global context on purpose**: that is a direct `eval`
## inside the engine's own JavaScript module, which is the only scope where Emscripten's `FS` and
## `IDBFS` are visible at all — they are module-level variables, not properties of `window`. The
## function it defines closes over that scope, so calling it later from `window` still reaches
## them.
##
## `FS.syncfs(false, …)` pushes the in-memory filesystem into IndexedDB. A failure is retried once
## after closing and forgetting every connection Emscripten has cached in `IDBFS.dbs`, since it
## opens one per mount for the page's lifetime and never reopens one the browser has dropped —
## iOS Safari drops it from a page left in the background, and every later flush then fails until
## a reload. Only the second failure is reported as one. `answer(token, "")` is success;
## any other message is the failure's own text.
const _FLUSH_JS := """
window.nappySaveFlush = function (token, answer) {
	if (typeof FS === 'undefined' || typeof IDBFS === 'undefined') {
		answer(token, 'FS or IDBFS is not reachable');
		return;
	}
	function describe(err) {
		return String((err && (err.message || err.name)) || err || 'unknown error');
	}
	function attempt(retry) {
		function failed(err) {
			if (!retry) {
				answer(token, describe(err));
				return;
			}
			for (var name in IDBFS.dbs) {
				try { IDBFS.dbs[name].close(); } catch (e) {}
			}
			IDBFS.dbs = {};
			attempt(false);
		}
		try {
			FS.syncfs(false, function (err) {
				if (err) { failed(err); } else { answer(token, ''); }
			});
		} catch (e) {
			failed(e);
		}
	}
	attempt(true);
};
"""

## The two page-side objects a web flush needs, made once and **held for the page's lifetime**: a
## `JavaScriptObject` made by `create_callback()` stops answering the moment GDScript lets go of
## it, silently, so a callback held only by a local would never settle a flush.
var _window: JavaScriptObject = null
var _flush_answer: JavaScriptObject = null

## Every flush still waiting for its answer — see `Flushes`.
var _flushes := Flushes.new()
## The id `_new_operation()` handed out last. Only ever grows, for the life of this node. In the
## game that is the life of the process, because the `Sitting` that holds the node is never freed
## and `main` parks it across every reload; a second `GameSave` (every suite builds its own) starts
## again at 0. A larger id is always a change begun later — which is how `SaveIndicator` knows the
## newest — and no id is reused across the scene reloads a held restart and the day-14 hand-over make.
var _last_operation := 0
## When the last frame ticked the flushes' clocks, in `Time.get_ticks_usec()`. Set when the first
## flush begins waiting, so the step it first counts is the time since then.
var _last_tick_usec := 0

## Where this save lives: the player's own, which `main` hands in (`player_path()`), or another
## the one that makes it hands in. A suite makes its own with a scratch file and hands it to the boot it drives
## (`main.use_save()`), so an agent's run never lands in a saved game — see the **writing-tests**
## skill.
var _file_path: String

## A save at `file_path`: the player's own (`player_path()`) in the game, a scratch file in a suite.
func _init(file_path: String) -> void:
	_file_path = file_path

func _path() -> String:
	return _file_path

## The player's own save for the build `channel` names (`BuildInfo.exported_channel()`, which `main`
## hands here, so a developer's checkout keeps the release's whatever `git` describes):
## `_DEFAULT_PATH`, or `_CANDIDATE_PATH` for the release candidate, the build of `main` at the site's
## `/rc/` (`BuildInfo.is_the_release_candidate()`). The candidate is served beside the release on
## the same site, where `user://` is one IndexedDB for both pages, so a file of its own keeps a try
## of a new feature from overwriting the day a player reached on the release, and keeps a save a
## newer build wrote from ever reaching the release's resume. A person who tries the candidate
## starts it from day 1 rather than from their release day, and every later build of `main`
## resumes the last one's day.
static func player_path(channel: String) -> String:
	return _CANDIDATE_PATH if BuildInfo.is_the_release_candidate(channel) else _DEFAULT_PATH

## The run's configuration, handed in by `main` at boot (`configure()`), or `null` before then,
## which `_uses_save()` answers with no save at all: nothing reads or writes the player's save
## before the run has said which flags it carries.
var _config: RunConfig

func configure(config: RunConfig) -> void:
	_config = config

## Where its `save` lines go: the boot's run trace, which `main` hands it each boot
## (`use_trace()`), since the save outlives the boot under the sitting while the trace is the
## boot's; one nobody handed writes nowhere. Handed on to the flushes, which write the browser's
## answers.
var _trace := RunTrace.new()

## Hands the save the trace its `save` lines are written to, and on to the flushes.
func use_trace(sink: RunTrace) -> void:
	_trace = sink
	_flushes.trace = sink

## The one function every read and write of the player's save goes through. The main checkout and
## any worktree without an `override.cfg` (one not made by `tools/agent-setup.sh`, or made before the
## file existed) use the player's `user://`, so a dev flag, a headless run, the test runner and
## `tools/check.sh`'s boot must all fall through to an ordinary, unsaved run rather than any of
## them reading or writing what may be the player's own day 9.
##
## `config.is_headless()` answers the null display server a headless run boots against (see the
## **verify** skill on `AutoScreenshot._capture()`'s headless guard, the same check), read once at boot by
## `RunConfig.at_boot()` — checked first and unconditionally, since a headless boot carries no dev
## flag at all and would otherwise read as an ordinary release run. A test that wants the saving of
## a windowed run hands `configure()` a config parsed with `headless_display` false. On a debug build any dev flag at all keeps the run off
## the save (`config.dev_flag_words()` is not empty), which reaches `--seed`, `--day`, `--walk` and the
## rest by construction rather than by naming each one again; `--no-save` and a flagless debug
## run's own empty argument list are the two ways a *windowed* debug session still answers "no" —
## the first because it asked to, the second because nothing here can tell a bare `tools/run.sh`
## apart from the player's own desktop build otherwise, and the flag exists exactly so an agent
## can ask for one anyway.
##
## **A web page keeps its ordinary save too, debug build or release, unless it actually used one
## of the release-safe bundle's own parameters** (M193, the live page's ?debug=1 reaches the debug
## flags: "a visitor who tries `?day=12` does not lose their own day 3").
## `config.used_a_web_debug_flag()` answers that — `false` for the ordinary release page everyone else
## gets, and for `?debug=1` alone with none of the bundle's own parameters named, since neither one
## is a run built any differently from the one every other visitor gets.
func _uses_save() -> bool:
	if _config == null or _config.is_headless():
		return false
	if not _config.is_debug_build():
		return not _config.used_a_web_debug_flag()
	return _debug_run_uses_save(_config.dev_flag_words(), _config.refuses_saving()) \
			and not _config.used_a_web_debug_flag()

## The one piece of `_uses_save()`'s policy that does not depend on the live environment — pulled
## out so the debug build's policy reads in one place, whichever shape `OS.is_debug_build()` answers
## under the runner. Called only on a debug build, so
## a release build's own empty argument list never reaches this at all.
static func _debug_run_uses_save(args: PackedStringArray, no_save: bool) -> bool:
	return not no_save and args.is_empty()

## Whether a save file is currently on disk.
func _has_save() -> bool:
	return FileAccess.file_exists(_path())

## Deletes the save, if there is one, and answers what the deletion came to — which is also what
## the save symbol shows, through `EventBus.save_deleted`. `clear_when_a_run_ends()`'s
## subscriber (a run that is over) and `main._restart_run()` (the held restart) both call this;
## a run that is over or has been thrown away leaves nothing to resume.
##
## `Result.REFUSED` for a dev run or a headless run (`_uses_save()`) and when there is no file to
## delete: a restart after the run already ended and deleted the save changes nothing, so it draws
## nothing. *(cozy-pelican, 2026-10-02: "A restart with no save left to delete ... changes nothing,
## so it shows nothing.")* `Result.PENDING` on the web while the browser has not yet said whether
## IndexedDB dropped the file, in which case `settled` is called later with `Result.CONFIRMED` or
## `Result.FAILED`, exactly once, and only if its object still exists then — `EventBus`
## `save_deletion_settled` says the same to anything listening, which is how a symbol outlives the
## `main` that raised it. `settled` is never called for any other answer.
func clear(settled := Callable()) -> Result:
	if not _uses_save() or not _has_save():
		return Result.REFUSED
	var operation := _new_operation()
	var on_web := OS.has_feature("web")
	var persistent := OS.is_userfs_persistent()
	var removed := _clear_now()
	var result := moment_result(removed, on_web, persistent)
	if result == Result.FAILED:
		_trace.note("save", "the deletion was not kept (%s)"
				% ("the file could not be removed" if not removed else "the browser refused storage"))
	# Before the flush starts, so a symbol has begun by the time any answer reaches it.
	EventBus.save_deleted.emit(operation)
	if result == Result.PENDING:
		_flush(operation, settled, true)
	else:
		EventBus.save_deletion_settled.emit(operation, result == Result.CONFIRMED)
	return result

## The ungated mechanics `clear()` calls through. Returns whether the file is gone; a file that was
## not there to begin with is already gone, so that is `true` and writes nothing to the run log.
func _clear_now() -> bool:
	if not _has_save():
		return true
	var removed := DirAccess.remove_absolute(ProjectSettings.globalize_path(_path())) == OK
	if not removed:
		push_warning("GameSave: could not remove %s" % _path())
		return false
	_trace.note("save", "deleted the save")
	return true

## Writes `run` to disk and answers what the save moment came to, which is also
## what the save symbol shows, through `EventBus.save_written` — `main._save_now()` is just the one
## place the game calls this from, and relays nothing. `Result.REFUSED` for a dev run, a headless
## run and a run that has already ended, which draw nothing for a write that was never meant to
## happen and announce and settle nothing; `Result.PENDING` on the web while the browser has not yet
## answered, in which case `EventBus.save_write_settled` carries the answer later, and `settled`, if
## given, is called with `Result.CONFIRMED` or `Result.FAILED`, exactly once, and only if its object still
## exists then. `settled` is never called for any other answer. **The symbol is answered by the bus,
## not by `settled`**, because a scene reload may free the caller before the browser answers.
## `section_under_way` says the save is written as a section of the escape begins its walk: it
## charges no nerve on a resume and only flags the run's total time (see the class doc).
func write(run: RunState, day_under_way: bool, settled := Callable(),
		section_under_way := false) -> Result:
	if not _uses_save() or _run_has_ended(run):
		return Result.REFUSED
	var operation := _new_operation()
	var on_web := OS.has_feature("web")
	# Read at every save moment rather than once, so the answer is the engine's own at the moment
	# the save is meant to be kept.
	var persistent := OS.is_userfs_persistent()
	var wrote := _write_now(run, day_under_way, section_under_way)
	var result := moment_result(wrote, on_web, persistent)
	if result == Result.FAILED:
		_trace.note("save", "the save was not kept (%s)"
				% ("the file could not be written" if not wrote else "the browser refused storage"))
	# Before the flush starts, so a symbol has begun by the time any answer reaches it.
	EventBus.save_written.emit(operation)
	if result == Result.PENDING:
		_flush(operation, settled)
	else:
		EventBus.save_write_settled.emit(operation, result == Result.CONFIRMED)
	return result

## What a save moment comes to before any browser has answered — the pure half of `write()` and of
## `clear()`, public so the web's branches can be asked from a desktop runner, which `OS.has_feature("web")` keeps
## `write()` from reaching. `done` is
## the file write's or removal's own answer, `persistent` is `OS.is_userfs_persistent()`:
## false on a web page whose browser refused IndexedDB at boot, where Godot carries on from memory
## alone and a flush would report success for a copy no reload will ever find — so a page in that
## state is a failed change without ever flushing. For a deletion that is the right answer too: a
## stored copy this page could not reach is one a later visit can bring back.
static func moment_result(done: bool, on_web: bool, persistent: bool) -> Result:
	if not done:
		return Result.FAILED
	if not on_web:
		return Result.CONFIRMED
	if not persistent:
		return Result.FAILED
	return Result.PENDING

## A fresh id for one write or deletion — see the class doc. Called only for a change that is
## announced, never for a refused one, which announces nothing.
func _new_operation() -> int:
	_last_operation += 1
	return _last_operation

## Whether `run` has an ending, after which nothing is written — see `write()`, where the refusal lives.
static func _run_has_ended(run: RunState) -> bool:
	return run.header().ending() != GameEnums.Ending.NONE

## Starts a web flush for `operation` and settles it through `settled` — see `_FLUSH_JS` for the
## page's half and `FLUSH_TIMEOUT_SECONDS` for the backstop. The operation id is the flush's token,
## so the answer and the timeout settle the flush they belong to, whichever arrives first.
## `deleting` says the flush carries a removal, which it names as a deletion in the run log. Either
## kind is settled on `EventBus` too (`save_deletion_settled` or `save_write_settled`, with the
## operation id), which is what reaches a symbol when the `settled` callable's object is gone.
##
## Godot's web platform also flushes a persistent path on its own, after a file open for writing is
## closed and after a file is removed alike (the engine's `OS_Web` marks the store for a sync from
## both notifications, `file_access_close_callback` and `dir_access_remove_callback`), but only on
## the *next* main-loop iteration, and it reports the outcome to nobody. So a deletion would reach
## IndexedDB without this flush too; this one starts at once and **is the one whose answer the
## symbol waits for**, for a write and a deletion alike — without it there would be nothing to say
## whether the browser kept the change. `FS.syncfs(false, …)` reconciles the stored copy with the
## in-memory filesystem in both directions, dropping what is gone from it.
## **Neither is a guarantee against a tab killed with no JavaScript tick left to run at all** — that
## gap is why every write carries the whole run rather than a change to it: the next write lands
## during the next ordinary session, long before the following quit, so a save that never reached
## IndexedDB on one close is caught up by the time the game is closed again.
func _flush(operation: int, settled: Callable, deleting := false) -> void:
	var token := _flushes.register(operation, settled, deleting)
	_start_the_clock()
	if _flush_answer == null:
		JavaScriptBridge.eval(_FLUSH_JS)
		_window = JavaScriptBridge.get_interface("window")
		_flush_answer = JavaScriptBridge.create_callback(_flushes.answer)
	if _window == null or _flush_answer == null:
		# Deferred, so the answer never arrives before the caller has been handed `PENDING` and
		# had the chance to begin whatever waits for it — an answer to nothing begun is dropped.
		_flushes.fail.call_deferred(token, "the page's JavaScript is not reachable")
		return
	_window.call("nappySaveFlush", token, _flush_answer)

## Starts counting frames for the flushes' timeout, if no flush is already being counted. The
## `SceneTree`'s `process_frame` fires every frame whether or not the tree is paused, so a flush
## started as the summary pauses the tree still times out. The connection is on this node, which
## survives the held restart's scene reload because `main` parks it with the `Sitting`.
func _start_the_clock() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.process_frame.is_connected(_tick):
		return
	_last_tick_usec = Time.get_ticks_usec()
	tree.process_frame.connect(_tick)

func _tick() -> void:
	var now := Time.get_ticks_usec()
	var elapsed := float(now - _last_tick_usec) / 1000000.0
	_last_tick_usec = now
	_flushes.advance(elapsed)
	if _flushes.is_empty():
		var tree := Engine.get_main_loop() as SceneTree
		if tree and tree.process_frame.is_connected(_tick):
			tree.process_frame.disconnect(_tick)

## The flushes waiting for the browser's answer, as a table of their own: **registered** when a
## write or deletion hands its change to the browser, **answered** by the page's callback or
## **timed out** by the frames that pass, whichever comes first. Apart from `GameSave`'s fields
## and the `JavaScriptBridge`, so a desktop run, or a test, drives the whole of a flush's life
## by registering one and giving it the page's answer or the frames' time: `GameSave` holds the one
## the game uses, and each flush is keyed by the operation id of its change, which is also the token
## the page's answer names.
class Flushes extends RefCounted:
	## Per token: `{"settled": Callable, "deleting": bool, "waited": float}`, the callable its
	## `write()` or `clear()` was given, whether the flush carries a deletion, and the seconds of
	## clamped frames it has waited so far. The first of the answer and the timeout to arrive
	## removes the entry; the second finds nothing and does nothing.
	var _waiting: Dictionary = {}
	## Where the browser's answers are written down, the save's own trace (`GameSave.use_trace()`).
	var trace := RunTrace.new()

	## Puts `operation`'s flush in the table, and answers its token, which is the operation id itself.
	func register(operation: int, settled: Callable, deleting := false) -> int:
		_waiting[operation] = {"settled": settled, "deleting": deleting, "waited": 0.0}
		return operation

	func is_empty() -> bool:
		return _waiting.is_empty()

	## The page's answer to one flush: `[token, message]`, `message` empty on success.
	func answer(args: Array) -> void:
		if args.size() < 2:
			return
		var message := str(args[1])
		if message.is_empty():
			_settle(int(args[0]), Result.CONFIRMED, "")
		else:
			_settle(int(args[0]), Result.FAILED, message)

	## `token`'s flush failed for `reason` without the page having answered it.
	func fail(token: int, reason: String) -> void:
		_settle(token, Result.FAILED, reason)

	## Adds one frame's time to every flush's wait — however long it was since the last frame, no
	## more than `MAX_FLUSH_STEP_SECONDS`, and never a negative step — and fails the ones past
	## `FLUSH_TIMEOUT_SECONDS`.
	func advance(elapsed_seconds: float) -> void:
		var step := clampf(elapsed_seconds, 0.0, MAX_FLUSH_STEP_SECONDS)
		for token: int in _waiting.keys():
			var entry: Dictionary = _waiting[token]
			entry["waited"] = float(entry["waited"]) + step
			if float(entry["waited"]) >= FLUSH_TIMEOUT_SECONDS:
				_settle(token, Result.FAILED, "no answer within %.0fs" % FLUSH_TIMEOUT_SECONDS)

	## Settles one pending flush, once: whichever of the page's answer and the timeout arrives second
	## finds the token gone and does nothing, so a flush that answers after timing out stays failed
	## rather than flipping the symbol it already struck through. A `settled` whose object is gone —
	## a held restart reloads `main` while a flush is still out — is skipped. **The answer always
	## goes out on `EventBus` first** (`save_deletion_settled` for a deletion, `save_write_settled`
	## for a write, each with the operation id), which is what reaches the symbol that outlived the
	## `main` a reload freed.
	func _settle(token: int, result: Result, reason: String) -> void:
		if not _waiting.has(token):
			return
		var entry: Dictionary = _waiting[token]
		var settled: Callable = entry["settled"]
		var deleting: bool = entry["deleting"]
		_waiting.erase(token)
		var kept := result == Result.CONFIRMED
		if deleting:
			if kept:
				trace.note("save", "the browser dropped the deleted save")
			else:
				trace.note("save", "the browser did not drop the deleted save (%s)" % reason)
			EventBus.save_deletion_settled.emit(token, kept)
		else:
			if kept:
				trace.note("save", "the browser kept the save")
			else:
				trace.note("save", "the browser did not keep the save (%s)" % reason)
			EventBus.save_write_settled.emit(token, kept)
		if settled.is_valid():
			settled.call(result)

## The ungated mechanics `write()` calls through. `write()` has already refused a run whose
## `run.header().ending()` is set (`_run_has_ended()`), the one path to the file, so this does not
## check again: a stray write between the ending firing and the player being shown it must not
## resurrect a file that `clear_when_a_run_ends()` deleted, and `write()` is where that is held.
##
## Returns whether the file was written and closed; on the web that is not yet a kept save — see
## `write()`.
func _write_now(run: RunState, day_under_way: bool, section_under_way: bool) -> bool:
	var file := FileAccess.open(_path(), FileAccess.WRITE)
	if not file:
		push_warning("GameSave: could not open %s for writing" % _path())
		return false
	var stored := file.store_string(JSON.stringify(_file_data(run, day_under_way, section_under_way)))
	file.close()
	if not stored:
		push_warning("GameSave: could not write %s" % _path())
		return false
	var state_word := "day under way" if day_under_way \
			else "section under way" if section_under_way else "between days"
	_trace.note("save", "wrote the save (%s)" % state_word)
	return true

## Everything the save file holds of `run`, as the plain JSON-safe dictionary `_write_now()`
## stringifies: `RunStateRegistry.run_data()`, plus the facts about the file and the run's mode
## rather than about where the run stands — the format and the build that wrote it, whether a
## day was under way, the mode, and the checkpoint.
static func _file_data(run: RunState, day_under_way: bool, section_under_way := false) -> Dictionary:
	var data := run.run_parts().run_data()
	data["format_version"] = FORMAT_VERSION
	data["build"] = BuildInfo.build_text()
	data["day_under_way"] = day_under_way
	data["section_under_way"] = section_under_way
	data["hard_mode"] = run.calendar().in_hard_mode()
	data["checkpoint"] = run.calendar().checkpoint().duplicate(true)
	return data

## Connects the deletion of the save to the end of a run: **a finished run leaves no save**,
## since a save that named an ended run would have to be specially refused on load rather than
## simply not existing. `main` calls this once a boot, before anything can end the run, and a
## suite that ends a run calls it too; connecting twice changes nothing. (`main._restart_run()`
## also clears the save, for the held restart that abandons a run before it ends on its own.)
func clear_when_a_run_ends() -> void:
	if not EventBus.run_ended.is_connected(_on_run_ended):
		EventBus.run_ended.connect(_on_run_ended)

func _on_run_ended(_ending: GameEnums.Ending) -> void:
	clear()

## Tries to resume a run into `run`. Returns `{}` when there is nothing to resume — no file, a
## file this build cannot read, or a dev/headless run `_uses_save()` already refused — and
## `{"day_under_way": bool}` once `run` has been overwritten with the save's own fields. The
## caller (`main._ready()`) still owns what a `true` costs: the same lost-day path an ordinary
## loss takes, through `RunCalendar.finish_day()`, so this function only ever reads and
## restores, never spends a nerve.
func try_resume(run: RunState) -> Dictionary:
	if not _uses_save():
		return {}
	return _read_now(run)

## The ungated mechanics `try_resume()` calls through.
##
## Every way a file fails to become a resumable run answers the same "drop it for a fresh title
## screen" the design asks for, rather than a half-loaded run: no file at that path, text that is
## not valid JSON, JSON that is not an object, a `format_version` this build does not carry, or a
## `"state"` missing a field this build's own `RunStateRegistry.run_data()` writes there — see
## `RunState.snapshot_is_complete()`. Only past every one of those does `run` actually change.
func _read_now(run: RunState) -> Dictionary:
	var path := _path()
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var text := file.get_as_text()
	file.close()
	# A garbled save is expected input here, not a defect — the whole point of this function is to
	# drop one for a fresh title screen. `JSON.parse_string()` reports the same failure by printing
	# an engine `ERROR: Parse JSON failed…` on its way to returning null, which is right for code
	# that never expects bad JSON and wrong here; the instance form reports through its own return
	# value instead and prints nothing, the same shape `GroundRecipe` already uses
	# for a manifest file that also may not parse.
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return {}
	var parsed: Variant = parser.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = parsed
	if int(data.get("format_version", -1)) != FORMAT_VERSION:
		return {}
	if typeof(data.get("state", null)) != TYPE_DICTIONARY:
		return {}
	var state: Dictionary = data["state"]
	if not run.snapshot_is_complete(state):
		return {}
	return _apply(run, data)

## Everything a readable save puts back on `run`, from `_read_now()`'s file and from
## `load_in_memory()`'s copy alike, and what it says about the day: `{"day_under_way": bool}`.
## A save written while a day or a section was being walked flags the run
## (`RunFacts.note_a_reload_mid_day()`), whatever build wrote it; one written at a brief or a summary
## leaves the flag as the save holds it, and a save without the key holds it unflagged. The answer is
## about the day alone: a section's walk charges nothing.
static func _apply(run: RunState, data: Dictionary) -> Dictionary:
	run.run_parts().restore_run_data(data)
	# The mode and the checkpoint, the same way again: a save from before there were two modes is a
	# normal run, and one from before there were checkpoints goes back to day 1 of its own city.
	run.calendar().restore_mode(bool(data.get("hard_mode", false)))
	var kept: Variant = data.get("checkpoint", {})
	run.calendar().restore_checkpoint(_usable_checkpoint(run, kept))
	var under_way := bool(data.get("day_under_way", false))
	# A save written while a day or a section was being walked lost that stretch of the run's play
	# time: the run carries the flag from here on, and the dawn write that follows keeps it in the file.
	if under_way or bool(data.get("section_under_way", false)):
		run.facts().note_a_reload_mid_day()
	return {"day_under_way": under_way}

## `run` written out the way a save is and read straight back into it the way a save is —
## through JSON and `_apply()` — without touching the disk. **A normal run sent back to its
## checkpoint boots on this** (`main._carry_the_run_into_the_next_boot()`): the scene is reloaded,
## so no node remembers anything after the checkpoint, and the run it boots on is exactly what a
## load would give it, on every run, a dev-flagged or headless one with no save at all included.
## Never reads the file, so a write the storage did not keep cannot hand the reload an older run.
func load_in_memory(run: RunState) -> void:
	var parser := JSON.new()
	if parser.parse(JSON.stringify(_file_data(run, false))) != OK:
		push_error("GameSave: the run could not be written out as JSON")
		return
	_apply(run, parser.data)

## A checkpoint read off disk, kept only when it could be given back: a dictionary whose `"state"`
## carries every field this build's snapshot does. Anything else — absent, garbled, or from a
## snapshot shape this build no longer reads — falls back to checkpoint zero (`{}`) rather than a
## half-applied run, the same answer `_read_now()` gives a whole save it cannot read.
static func _usable_checkpoint(run: RunState, raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var kept: Dictionary = raw
	var state: Variant = kept.get("state", null)
	if not state is Dictionary or not run.snapshot_is_complete(state):
		return {}
	return kept
