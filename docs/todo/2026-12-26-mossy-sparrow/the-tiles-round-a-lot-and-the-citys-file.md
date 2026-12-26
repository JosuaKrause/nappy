# The tiles round a lot and the city's file

**What there is,** in the crate `facts`, whose bodies are in pull request #2942, still open (the city's map comes to it from #2932):
- The last corner and the right side of `perimeter_tiles()`, the walkable tiles round a lot.
- A park forced open and a court's passages, as the city's file writes and reads them.

Each is held by a recording of the old game alone.

**Built when:** each fails a test of its own with the recordings taken away.
