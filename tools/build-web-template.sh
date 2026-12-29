#!/usr/bin/env bash
# Builds only the release Web runtime; the development editor stays full-featured.
set -euo pipefail
usage() {
    cat <<'EOF'
usage: tools/build-web-template.sh [--key | --verify] [--jobs N] [--help|-h]

Build the pinned, threadless release template in build/web-template/template.zip.
Requires curl, tar, patch, shasum and uv. Downloads Godot and Emscripten on a cache miss.
Successful builds remove compiler/download scratch and retain the verified template.
Failed builds retain scratch for diagnosis/retry. Concurrent builds in one checkout are refused.
  --key       Print the cache key without downloading or writing anything.
  --verify    Check the current template receipt and hash, without building.
  --jobs N    Positive compile worker count (default 4; build mode only).
  --help, -h  Show this help without work.
Example: tools/build-web-template.sh --jobs 8
EOF
}
mode=build
jobs=4
jobs_given=false
while [[ $# -gt 0 ]]; do
    case "$1" in
        --help|-h) usage; exit 0 ;;
        --key|--verify)
            [[ "$mode" == build ]] || { usage >&2; exit 2; }
            mode="${1#--}"; shift ;;
        --jobs)
            [[ $# -ge 2 && "$2" =~ ^[1-9][0-9]*$ && "$jobs_given" == false ]] || { usage >&2; exit 2; }
            jobs="$2"; jobs_given=true; shift 2 ;;
        *) usage >&2; exit 2 ;;
    esac
done
[[ "$mode" == build || "$jobs_given" == false ]] || { usage >&2; exit 2; }
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
config="$root/tools/web-template"
# This is a tracked constants file, never downloaded shell code.
source "$config/pins.env"
hash() { shasum -a 256 "$1" | awk '{print $1}'; }
# The engine patch is named for its Godot version, so a new version does not build with the old one's patch unread.
# The list beside it holds which classes answer a call themselves, which the patch rests on.
engine_patch=""
own_callp="$config/patches/callp-overrides.txt"
if [[ -n "${ENGINE_PATCH:-}" ]]; then
    engine_patch="$config/patches/$ENGINE_PATCH"
    [[ "$ENGINE_PATCH" == "godot-$GODOT_VERSION-"* ]] || { echo "Engine patch $ENGINE_PATCH is not written for Godot $GODOT_VERSION; see tools/web-template/README.md." >&2; exit 1; }
    [[ -f "$engine_patch" && "$(hash "$engine_patch")" == "$ENGINE_PATCH_SHA256" ]] || { echo "Engine patch missing or not the one pins.env names: $engine_patch" >&2; exit 1; }
    [[ -f "$own_callp" ]] || { echo "Missing beside the engine patch: $own_callp" >&2; exit 1; }
fi
key="$( { uname -sm; cat "$config/pins.env" "$config/profile.args" "$root/tools/build-web-template.sh"; [[ -z "$engine_patch" ]] || cat "$own_callp"; } | shasum -a 256 | awk '{print $1}')"
out="$root/build/web-template"
valid() {
    [[ -f "$out/template.zip" && -f "$out/receipt" ]] || return 1
    [[ "$(cat "$out/receipt")" == "$key $(hash "$out/template.zip")" ]]
}
if [[ "$mode" == key ]]; then echo "$key"; exit 0; fi
if valid; then echo "Verified custom Web template: $key"; exit 0; fi
if [[ "$mode" == verify ]]; then
    echo 'Custom Web template missing, stale or corrupt; run tools/build-web-template.sh.' >&2
    exit 1
fi
# A cache miss holds the downloads, the Emscripten SDK and the engine's objects at once before
# any of it is removed, so the volume must have room for all of them before the first download.
source "$root/tools/lib_disk_headroom.sh"
headroom_preflight tools/build-web-template.sh "$root/build" "" web-template-build || exit 1
command -v uv >/dev/null || { echo 'uv is required to run pinned SCons.' >&2; exit 1; }
[[ -z "$engine_patch" ]] || command -v patch >/dev/null || { echo 'patch is required to put the engine patch on.' >&2; exit 1; }
mkdir -p "$out"
build_lock="$out/.build-lock"
if ! mkdir "$build_lock" 2>/dev/null; then
    echo "Build already owned (or interrupted): $build_lock; inspect its owner before removing the lock." >&2
    exit 1
fi
work="$root/build/web-template-work/$key"
cleanup() {
    local status=$?
    if [[ $status -eq 0 ]]; then
        cd "$root" || return 1
        rm -rf "$work"
    else
        echo "Build scratch retained for diagnosis/retry: $work" >&2
    fi
    rm -f "$build_lock/pid"
    rmdir "$build_lock"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
printf '%s\n' "$$" > "$build_lock/pid"
mkdir -p "$work"
touch "$root/build/.gdignore"
fetch() {
    local url="$1" destination="$2" expected="$3"
    if [[ ! -f "$destination" ]] || [[ "$(hash "$destination")" != "$expected" ]]; then
        curl --fail --location --retry 3 "$url" -o "$destination.part"
        [[ "$(hash "$destination.part")" == "$expected" ]] || { echo "Checksum mismatch: $url" >&2; exit 1; }
        mv "$destination.part" "$destination"
    fi
}
fetch "https://github.com/godotengine/godot/archive/$GODOT_REVISION.tar.gz" "$work/godot.tar.gz" "$GODOT_SHA256"
fetch "https://github.com/emscripten-core/emsdk/archive/$EMSDK_REVISION.tar.gz" "$work/emsdk.tar.gz" "$EMSDK_SHA256"
if [[ ! -d "$work/godot" ]]; then
    # The source gets its name only once it is whole and patched, so a retry never builds on half of it.
    rm -rf "$work/godot.part"
    mkdir "$work/godot.part"
    tar -xzf "$work/godot.tar.gz" --strip-components=1 -C "$work/godot.part"
    if [[ -n "$engine_patch" ]]; then
        # Every class with a callp() of its own is one the patch knows, or somebody has to look first.
        found="$(cd "$work/godot.part" && { grep -rE '^[[:space:]]+(virtual )?Variant callp\(const StringName' --include='*.h' --include='*.cpp' . || true; } \
            | sed 's|^\./||' | grep -v '^tests/' | cut -d: -f1 | sort | uniq -c | awk '{print $1, $2}' | LC_ALL=C sort)"
        diff <(grep -v '^#' "$own_callp" | LC_ALL=C sort) <(printf '%s\n' "$found") >&2 \
            || { echo "Godot's classes with a callp() of their own are not those of $own_callp; read them against the patch (tools/web-template/README.md)." >&2; exit 1; }
        patch -p1 -F0 -f -d "$work/godot.part" < "$engine_patch" || { echo "Engine patch does not go on cleanly: $engine_patch" >&2; exit 1; }
    fi
    mv "$work/godot.part" "$work/godot"
fi
if [[ ! -d "$work/emsdk" ]]; then
    mkdir "$work/emsdk"
    tar -xzf "$work/emsdk.tar.gz" --strip-components=1 -C "$work/emsdk"
fi
"$work/emsdk/emsdk" install "$EMSDK_VERSION"
"$work/emsdk/emsdk" activate "$EMSDK_VERSION"
# emsdk_env.sh refers to optional unset variables.
set +u
source "$work/emsdk/emsdk_env.sh"
set -u
emcc --version
# The engine patch is for one thread and refuses to compile with threads=yes.
args=(platform=web target=template_release arch=wasm32 threads=no production=yes optimize=size lto=thin debug_symbols=no)
while IFS= read -r option; do
    [[ -z "$option" || "$option" == \#* ]] && continue
    [[ "$option" =~ ^[a-z0-9_]+=(yes|no)$ ]] || { echo "Invalid profile option: $option" >&2; exit 1; }
    args+=("$option")
done < "$config/profile.args"
cd "$work/godot"
uv tool run --python 3.14 --from "scons==$SCONS_VERSION" scons -j"$jobs" "${args[@]}"
template="$work/godot/bin/godot.web.template_release.wasm32.nothreads.zip"
[[ -s "$template" ]] || { echo "Missing compiled template: $template" >&2; exit 1; }
cp "$template" "$out/template.zip.part"
mv "$out/template.zip.part" "$out/template.zip"
printf '%s %s\n' "$key" "$(hash "$out/template.zip")" > "$out/receipt"
echo "Built custom Web template: $out/template.zip ($key)"
