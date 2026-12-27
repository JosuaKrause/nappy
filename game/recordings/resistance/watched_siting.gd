extends SpawnSiting
## The old siting with its answers written down while the director it is handed is watched. A question asked of several
## rules at once is written once, with the answer of all of them.

const Watched := preload("watched.gd")
const Writer := preload("../facts/city_file.gd")

var _director: Watched
var _writer := Writer.new()
var _within := false


func watch_for(director: Watched) -> void:
	_director = director


func allows(rule: SpawnSiting.Rule, asked: SpawnSiting.Ask, at: Vector2) -> bool:
	var answer := super(rule, asked, at)
	if _director.watching and not _within:
		var word := "?"
		match rule:
			SpawnSiting.Rule.LEGAL_GROUND:
				word = "legal"
			SpawnSiting.Rule.GROUND_EVEN_IF_HELD:
				word = "held"
			SpawnSiting.Rule.OPEN_TO_IT:
				word = "open"
		_director.asked.append("[\"%s\",%s,%s]" % [word, _writer._place(at), _writer._yes(answer)])
	return answer


func allows_every(rules: Array[SpawnSiting.Rule], asked: SpawnSiting.Ask, at: Vector2) -> bool:
	var was := _within
	_within = true
	var answer := super(rules, asked, at)
	_within = was
	if _director.watching and not _within:
		var word := "guard" if rules == SpawnSiting.CONTACT_GROUND else "?"
		_director.asked.append("[\"%s\",%s,%s]" % [word, _writer._place(at), _writer._yes(answer)])
	return answer
