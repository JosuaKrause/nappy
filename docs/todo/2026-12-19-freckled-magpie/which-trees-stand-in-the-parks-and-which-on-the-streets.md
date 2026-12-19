# Which trees stand in the parks and which on the streets

**What the player gets:** parks with the trees they choose after seeing all of them modelled like the oak, and streets with the street trees they choose, in the game.

**It covers:** the choice, and then its build. The choice is the player's and was asked on the page of pictures #2231 and in the chat. The pick that stands until they answer is the orchestrating session's and open to their overturn: **all six kinds in the parks, the fir at their edges only; the linden, the acacia and the young birch on the streets.**

What the pick rests on, from the evidence README of #2433:
- The oak, the maple and the birch are grown trees, so that a park looks older than the street round it; the oak's crown hides 87 by 59 px of what is behind it, more than anything in the game does today. The fir's boughs reach the ground, so it hides more than a leaf tree: at the edges of a park it leaves the lawn clear of what hides most. The bush is low and loose.
- The street tree is the small one of the plan (3.7): 72 px high, bare up to 46 px, its crown 44 by 26 px, which never hides a whole person. The tree of 5 m is modelled and not used: its crown is about three times the area, and it hides somebody who stands at the wall behind it whole.

The build is step R1 of the plan of sandy-penguin (`src/city/tree_pictures.gd`, `street_trees.gd`). What a picture's size sets must be settled first, as the README says: how far an event keeps from a street tree (`TreePictures.widest_reach()`), how far apart a park's trees stand (`City._min_tree_spacing()`, 50 to 116 px, so ten no longer fit a park), and the 0.75 to 1.25 times a park tree is drawn at today, which the three kinds replace.

**Constraints.** The player's order stands: the other trees are made to look like trees first, and then the player decides; nothing is built before they have chosen, since they said they would decide after seeing them. No tree stands where she needs 28 px on a route's sidewalk or in the ground of a way into a park.

**What is judged:** by the player, on the pictures of the page and then in the game: whether the parks and the streets have the trees they want.
