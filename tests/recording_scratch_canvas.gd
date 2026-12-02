extends ScratchCanvas
## **A scratch canvas that writes down each draw it is asked for and draws nothing**: each item
## opened, each string written into it with the size and outline it was handed, and each item
## closed, in the order asked. A helper, not a suite: the runner loads only `test_*.gd`.

## Every call, in order: `["open"]`, `["write", text, font_size, outline_size, oversampling]` and `["close"]`.
var _calls: Array[Array] = []

## Overrides ScratchCanvas.open.
func open() -> RID:
	_calls.append(["open"])
	return RID()

## Overrides ScratchCanvas.write.
func write(_item: RID, _font: Font, text: String, font_size: int, outline_size: int,
		oversampling: float) -> void:
	_calls.append(["write", text, font_size, outline_size, oversampling])

## Overrides ScratchCanvas.close.
func close(_item: RID) -> void:
	_calls.append(["close"])

## The calls made since the last answer, in order; answering forgets them.
func calls() -> Array[Array]:
	var made := _calls
	_calls = []
	return made

## The strings written since the last answer, each with the size, outline and oversampling it was drawn at.
func written() -> Array[Array]:
	var strings: Array[Array] = []
	for call in calls():
		if call[0] == "write":
			strings.append([call[1], call[2], call[3], call[4]])
	return strings
