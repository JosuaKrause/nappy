# The scene check's pictures are taken without a sound card

**Seen:** `tools/scene-recipes.sh --screenshots` fails on a machine with no sound card.

**The cause:** the script fails a capture whose log has any line starting `ERROR:`, and the engine prints one where it finds no sound device.

**What it takes:** a capture that needs no sound does not ask for a device, or the check lets that one line through and no other.

**What is judged:** the command passes on a machine with no sound card, and still fails on a capture whose log holds a script error.
