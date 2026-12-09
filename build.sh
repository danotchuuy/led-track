#!/usr/bin/env bash
# Render the printable parts of one track type to out/<type>/*.stl.
#
#   ./build.sh surface
#   ./build.sh corner length=310 connector=rod
#
# Any parameter of the type's .scad file can be given as name=value.
# Uses a local `openscad` if there is one, otherwise Docker
# (image from $OPENSCAD_IMAGE). $OPENSCAD_FLAGS is passed through.
set -euo pipefail
cd "$(dirname "$0")"

type=${1:?usage: ./build.sh <type> [name=value ...]}
shift
scad="$type/$type.scad"
[ -f "$scad" ] || { echo "no such track type: $type" >&2; exit 1; }

defs=()
connector=key
for kv in "$@"; do
    k=${kv%%=*} v=${kv#*=}
    [ "$k" = connector ] && connector=$v
    if [[ $v =~ ^-?[0-9]*\.?[0-9]+$ || $v == true || $v == false ]]; then
        defs+=(-D "$k=$v")
    else
        defs+=(-D "$k=\"$v\"")
    fi
done

if command -v openscad >/dev/null; then
    run() { openscad "$@"; }
else
    run() {
        docker run --rm -u "$(id -u):$(id -g)" -v "$PWD:/work" -w /work \
            "${OPENSCAD_IMAGE:-openscad/openscad:dev}" openscad "$@"
    }
fi

parts=(track diffuser mount)
[ "$connector" = key ] && parts+=(key)

out="out/$type"
mkdir -p "$out"
for p in "${parts[@]}"; do
    echo "== $type/$p"
    # shellcheck disable=SC2086
    run ${OPENSCAD_FLAGS:-} -o "$out/$p.stl" -D "part=\"$p\"" "${defs[@]}" "$scad"
done
