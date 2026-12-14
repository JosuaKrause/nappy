# Two walks of eight frames in the crowd

**What the player gets:** the crowd's pedestrians are the modelled ones, each walking with one of the two walks, in today's coats and from all eight directions; the foot on the ground stays where it was put down.

**What the game has to take.** A walker has five views in two frames today (`WalkerLook`), a coat tinted per walker and a trim over it. It gets eight frames a cycle in each of two walks, so 160 pictures in place of 20, all on the crowd's atlas page. The frame is still picked by the ground covered (`WalkerLook.GAIT_RATE`), and the two walks cover the same ground a cycle. Who walks with which is drawn from the walker's own seed without moving any other draw, so that a day's crowd stands and walks where it does today.

**What is measured before it lands.** A walker is redrawn when its frame changes, which is four times as often as today. The cost is measured in a full street, before and after (**balance**, **verify**; the lag is merry-walrus's); if it shows, the frames are the first thing to lower.

**What else reads a walker's picture or stride:** the halo's outline, the thought of who stands in front of whom (`entry_clearance()`), the stride the walking strategy prices (`WalkerStrategy.stride_length()`), the mother's own stride, which shares the rate (`Stroller`), and the people who leave a park (`ParkLeaver`).

**What it is judged on:** a busy street, recorded before and after, at the size on screen.
