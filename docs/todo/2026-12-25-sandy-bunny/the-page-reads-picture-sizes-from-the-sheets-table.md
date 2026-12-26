# The page reads picture sizes from the sheets' table

**What there is:** `game/crates/rows/data/picture_sizes.json`, 1.3 MB, repeats what the baked sheets' own table says of each picture, beside the boxes of the figures, which that table does not hold. The page fetches the sheets' table anyway, so it would download the sizes twice, and reading the file takes 54 ms on a desktop computer in a release build, at the start of the page. The code of `rows` asks a size in three places (`event_pictures::native_size`, `event_boxes`, `look_boxes`): the events' icons and standing pictures, the wheels and the held passer-by.

**Proposed, not asked for:** the page takes the sizes from the sheets' table and ships only the figures' boxes, and the whole file stays for the tests. It is work for the shell or the bake.

**Built when:** what the page downloads holds no size twice, the sizes it reads are the ones the tests read, and it is so before step 1's download is measured.
