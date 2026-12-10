extends City.HomeDoor
## A home door that only records what it is told, for a suite about who swings the door rather than
## what the door draws (`City.HomeDoor`'s own pictures are `tests/test_home_block.gd`'s). Holds no
## atlas, so it draws nothing. A `Node`: the suite that makes one frees it.

## Whether the last thing it was told was to stand open.
var _open := false
## Every swing it was told, in order: `"open"` or `"shut"`.
var _swings: Array[String] = []

## Overrides City.HomeDoor.swing_open.
func swing_open() -> void:
	_open = true
	_swings.append("open")

## Overrides City.HomeDoor.swing_shut.
func swing_shut() -> void:
	_open = false
	_swings.append("shut")

## Whether it stands open now.
func stands_open() -> bool:
	return _open

## The swings it was told, in order.
func swings() -> Array[String]:
	return _swings
