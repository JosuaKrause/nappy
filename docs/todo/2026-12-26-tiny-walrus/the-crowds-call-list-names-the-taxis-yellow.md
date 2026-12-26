# The crowd's call list names the taxis' yellow

**What there is:** which car of the crowd is a taxi is known to the car's look alone, in the crate `figures`, which paints a taxi yellow whatever paint the car rolled (pull request #2948). `game/calls/her-crowd-and-seen.tsv`, the list of what one part asks of another, still answers the crowd's call of `AgentLook.paint` with `base::palette::TAXI_PAINT` beside `ports::CrowdSeen::coat`. Whoever writes the crowd from that line writes the rule of which car is a taxi a second time.

**Built when:** the line's answer names the paint the car rolled alone, and `tools/game_contracts.py`'s check passes.
