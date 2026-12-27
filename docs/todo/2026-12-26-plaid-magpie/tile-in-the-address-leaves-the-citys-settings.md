# `tile=` in the address leaves the city's settings

**What there is.** `tile=` in the address means two things. The page's own `tile=97,107` puts her down in the middle of that tile (`game/README.md`), which is why anybody writes it. `base::CitySizes::SETTINGS` reads the same word as a tile's size in px, as in `32x32`, cannot read `97,107`, and refuses the city's settings: the sizes and `up-the-screen` are then the game's own, whatever else the address asks. Nobody meets it with the game's own settings.

**Built when:** an address that says where she is put down and also asks for another size of the city has both.
