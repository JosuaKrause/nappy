class_name DoorHolds
extends RefCounted
## **Today's checkpoint huts, as the crowd holds them** (`WalkerDoorHold`): what an event figure that
## queues for a hut as a walker does asks to find them. The crowd makes its huts every morning, so
## they are asked for each time, through the provider the builder hands in (`use()`), and none is kept
## here. A day with no provider, or no hut, has none.

var _provider := Callable()

## Hands in where the huts are asked for: a `func() -> Array[WalkerDoorHold]`, the crowd's own.
func use(provider: Callable) -> void:
	_provider = provider

## Today's huts, in the day's order; none before the crowd has made them.
func huts() -> Array[WalkerDoorHold]:
	var found: Array[WalkerDoorHold] = []
	if _provider.is_valid():
		found = _provider.call()
	return found
