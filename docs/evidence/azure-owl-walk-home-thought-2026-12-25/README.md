# The walk-home thought, the two candidate pictures

Claim: with the baby asleep, the bubble over her holds a picture and her line of words says "She's
asleep. I should head back home." The pram with its sleeping mark is the picture built; her own house's
door is the other candidate, kept to be compared with it. Limit: one moment of one walk on a narrow
screen, on a sidewalk of day 4 reached with a seeded meter, not a played day.

Source revision: a78a9c07400dba29f443bac38abbc393223c5d58. The pram still is that code. The door still is
that code with a temporary change, not committed: `HintPictures.of()` answering the region
`illustrated/house-fronts/her_door_shut`, its drawn part (62 by 69 px from 0,20), for the walk home, and
`ThoughtBubble.GROUPS` holding `CityKit.ATLAS_GROUP`.

Command, both stills (a 390 by 844 window asked, 390 by 693 given):

    RESOLUTION=390x844 tools/shot.sh --png out.png 12.6 --seed 4242 --day 4 --touch \
        --meters 97 0 --walk 0.45s20w --press key:4 1

The game draws sideways on a phone held upright, so each capture is turned a quarter to read, cropped to
310 by 270 px round her and doubled. She fell asleep at 7.1 s of the day; the turn-back thought went up
over the new one at once, and this is its second showing, from 11.2 s.

- `walk-home-thought-pram.webp`: the bubble as built.
- `walk-home-thought-door.webp`: the same moment with the door.
