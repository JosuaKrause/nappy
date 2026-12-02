set -u
cd SCRATCH
G=/Applications/Godot.app/Contents/MacOS/Godot
for round in 1 2; do
  if [ $round = 1 ]; then ORDER="main change"; else ORDER="change main"; fi
  for which in $ORDER; do
    if [ $which = main ]; then ROOT=/Users/krause/workspace/nappy-claude/.claude/worktrees/neighbor-start-main; else ROOT=/Users/krause/workspace/nappy-claude/.claude/worktrees/neighbor-start; fi
    python3 measure.py --root $ROOT --output SCRATCH/out-$which-r$round --mode windowed --plan 10:4242 10:1234 10:67 --repeats 1 --godot $G > SCRATCH/log-$which-r$round.txt 2>&1
  done
done
echo ALLDONE > SCRATCH/done.txt
