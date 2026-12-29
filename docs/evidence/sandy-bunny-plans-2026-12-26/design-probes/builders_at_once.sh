#!/usr/bin/env bash
# How long a cold build and a proof run of one part take with N builders at once, each with a target folder of its own.
#   builders_at_once.sh <scratch folder> <N>...
# One "part" here is four copies of the trial's crate in one workspace (about 7,000 code lines, a middling part): a cold
# debug build of all four with their tests compiled, then the trial's own proof (a release build and four minutes of
# simulated walking compared with Godot's places). Prints wall seconds per builder, the slowest, and the machine's load.
set -euo pipefail
W="$1"; shift; mkdir -p "$W/tmp"
T="${TRIAL_TOOLS:?the folder build.sh of the trial put its Rust into}"
export RUSTUP_HOME="$T/rustup" CARGO_HOME="$W/cargo-home" PATH="$T/cargo/bin:$PATH" RUSTUP_TOOLCHAIN=1.101.0 TMPDIR="$W/tmp"
part="$W/part"
if [[ ! -d "$part" ]]; then
    mkdir -p "$part"
    printf '[workspace]\nresolver = "2"\nmembers = ["a", "b", "c", "d"]\n[profile.release]\nopt-level = 3\n' > "$part/Cargo.toml"
    for m in a b c d; do
        cp -r "$W/trial-rust" "$part/$m"; rm -f "$part/$m/Cargo.lock"
        sed -i "s/^name = \"walk\"/name = \"walk_$m\"/; s/^name = \"check\"/name = \"check_$m\"/; /^\[profile.release\]/,\$d" "$part/$m/Cargo.toml"
        sed -i "s/walk::/walk_$m::/g; s/use walk /use walk_$m /g" "$part/$m/src/check.rs"
    done
fi
one() {
    local i="$1" s e
    export CARGO_TARGET_DIR="$W/at-once/$i"
    s=$(date +%s.%N)
    (cd "$part" && cargo test --no-run --quiet --offline -j "$JOBS" 2>/dev/null)
    e=$(date +%s.%N); local build; build=$(echo "$e - $s" | bc)
    s=$(date +%s.%N)
    (cd "$part" && cargo run --release --quiet --offline -j "$JOBS" --bin check_a -- "$DATA" >/dev/null 2>&1)
    e=$(date +%s.%N)
    echo "$build $(echo "$e - $s" | bc)"
}
DATA="${DATA:?the data folder of the trial}"
for n in "$@"; do
    rm -rf "$W/at-once"; mkdir -p "$W/at-once"
    JOBS=$(( 24 / n > 0 ? 24 / n : 1 )); export JOBS
    start=$(date +%s.%N)
    for i in $(seq "$n"); do one "$i" > "$W/at-once/$i.out" & done
    peak=0
    while (( $(jobs -r | wc -l) > 0 )); do
        used=$(free -m | awk '/^Mem:/{print $3}'); (( used > peak )) && peak=$used; sleep 0.5
    done
    wait
    end=$(date +%s.%N)
    echo "$n at once (cargo -j $JOBS each): all done after $(echo "$end - $start" | bc) s; memory in use at most $peak MB; load now $(cut -d' ' -f1 /proc/loadavg)"
    cat "$W"/at-once/*.out | awk '{b+=$1; r+=$2; if($1>mb)mb=$1; if($2>mr)mr=$2} END{printf "   cold debug build with tests: mean %.1f s, slowest %.1f s; release build and proof run: mean %.1f s, slowest %.1f s\n", b/NR, mb, r/NR, mr}'
    du -sh "$W/at-once/1" | awk '{print "   one target folder: " $1}'
done
