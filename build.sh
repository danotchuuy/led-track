#!/usr/bin/env bash
# Render the printable parts of one track type.
#
#   ./build.sh surface
#   ./build.sh corner length=310 connector=rod
#   ./build.sh surface pattern=hex run=310,310,180
#
# Any parameter of the type's .scad file can be given as name=value. Also:
#
#   run=L1,L2,...  the lengths of the sections of one run, in order. Builds a
#                  track and diffuser for each, with the pattern carried on
#                  from one section to the next.
#   out=DIR        where to write (default out/<type>)
#
# A diffuser with a pattern comes out as a .3mf holding the diffuser and the
# pattern as two parts of one object, plus each part as an .stl. Everything
# else is .stl.
#
# Uses a local `openscad` if there is one, otherwise Docker (image from
# $OPENSCAD_IMAGE). $OPENSCAD_FLAGS is passed through. The .3mf step needs
# python3.
set -euo pipefail
cd "$(dirname "$0")"

type=${1:?usage: ./build.sh <type> [name=value ...]}
shift
scad="$type/$type.scad"
[ -f "$scad" ] || { echo "no such track type: $type" >&2; exit 1; }

defs=()
connector=key
pattern=none
offset=0
run_lengths=
out="out/$type"
for kv in "$@"; do
    k=${kv%%=*} v=${kv#*=}
    case $k in
        run) run_lengths=${v//,/ }; continue ;;
        out) out=$v; continue ;;
        pattern_offset) offset=$v; continue ;;
        connector) connector=$v ;;
        pattern) pattern=$v ;;
    esac
    if [[ $v =~ ^-?[0-9]*\.?[0-9]+$ || $v == true || $v == false ]]; then
        defs+=(-D "$k=$v")
    else
        defs+=(-D "$k=\"$v\"")
    fi
done

if command -v openscad >/dev/null; then
    openscad_() { openscad "$@"; }
else
    openscad_() {
        docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD:/work" -w /work \
            "${OPENSCAD_IMAGE:-openscad/openscad:dev}" openscad "$@"
    }
fi

# render <file> <part> [extra -D ...]
render() {
    local file=$1 part=$2
    shift 2
    echo "== $file"
    # shellcheck disable=SC2086
    openscad_ ${OPENSCAD_FLAGS:-} -o "$file" -D "part=\"$part\"" "${defs[@]}" "$@" "$scad"
}

# diffuser <name> [extra -D ...]
diffuser() {
    local name=$1
    shift
    if [ "$pattern" = none ]; then
        render "$out/$name.stl" diffuser "$@"
    else
        render "$out/$name-body.stl" diffuser "$@"
        render "$out/$name-pattern.stl" pattern "$@"
        echo "== $out/$name.3mf"
        python3 tools/stl_to_3mf.py -o "$out/$name.3mf" \
            "diffuser=$out/$name-body.stl" "pattern=$out/$name-pattern.stl"
    fi
}

mkdir -p "$out"
if [ -z "$run_lengths" ]; then
    render "$out/track.stl" track
    diffuser diffuser -D "pattern_offset=$offset"
else
    n=0
    done_tracks=" "
    for len in $run_lengths; do
        n=$((n + 1))
        case $done_tracks in
            *" $len "*) ;;
            *)
                render "$out/track-$len.stl" track -D "length=$len"
                done_tracks+="$len "
                ;;
        esac
        diffuser "diffuser-$n" -D "length=$len" -D "pattern_offset=$offset"
        offset=$(awk "BEGIN { print $offset + $len }")
    done
fi
render "$out/mount.stl" mount
[ "$connector" = key ] && render "$out/key.stl" key
exit 0
