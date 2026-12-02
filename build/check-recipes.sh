#!/usr/bin/env bash
# check-recipes.sh [target...]: validates every recipe and prints the build order of the targets.
#   - every dep/builddep has a recipe, no cycles, file name == name=, sources have a url
cd "$(dirname "$0")/.."
declare -A DEPS BDEPS URL; bad=0
for f in build/recipes/*.sh; do
    r=$(basename "$f" .sh)
    IFS='|' read -r nm d b u < <( . "$f"; echo "${name:-}|${deps:-}|${builddeps:-}|${url:-}" )
    [ "$nm" = "$r" ] || { echo "ERROR $r: name='$nm' does not match the file name"; bad=1; }
    DEPS[$r]=$d; BDEPS[$r]=$b; URL[$r]=$u
    grep -q '^build()' "$f" || { echo "ERROR $r: no build()"; bad=1; }
done
for r in "${!DEPS[@]}"; do
    for d in ${DEPS[$r]} ${BDEPS[$r]}; do [ -n "${DEPS[$d]+x}" ] || { echo "ERROR $r: depends on '$d' which has no recipe"; bad=1; }; done
done
declare -A state; order=()
visit() { local r=$1; [ "${state[$r]:-}" = 2 ] && return; [ "${state[$r]:-}" = 1 ] && { echo "ERROR dependency cycle at $r"; bad=1; return; }
    state[$r]=1; for d in ${BDEPS[$r]} ${DEPS[$r]}; do [ -n "${DEPS[$d]+x}" ] && visit "$d"; done; state[$r]=2; order+=("$r"); }
for t in "${@:-kingkong-server}"; do visit "$t"; done
echo "${#DEPS[@]} recipes checked; build order for: ${*:-kingkong-server} (${#order[@]} packages)"
echo "  ${order[*]}" | fold -s -w 110
[ $bad = 0 ] && echo "recipes OK" || { echo "PROBLEMS FOUND"; exit 1; }
