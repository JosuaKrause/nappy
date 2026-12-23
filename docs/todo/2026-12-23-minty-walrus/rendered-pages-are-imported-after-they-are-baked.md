# Rendered pages are imported after they are baked

**Seen:** `tools/render-models.sh` installs the pictures and runs `tools/bake-atlases.sh`, and no import pass follows. A windowed run does none of its own, and `tools/shot.sh` sees pages that match their sources, so it does none either.

**Read as** (the assistant's reading of the code, not tried): the next capture shows the pages as they were before the render.

**What it takes:** the render imports what it baked, as `tools/check.sh` does, or says that the check is still to run.

**What is judged:** a capture taken straight after a render that changes a picture shows the new one.
