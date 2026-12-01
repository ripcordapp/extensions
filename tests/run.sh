#!/bin/sh
# Runs each case in tests/cases/<name>/: `command` is the executable and its arguments, from the
# repository's root; `request.json` is what Ripcord writes on its stdin, $CASE standing for the
# case's folder; `expected` is its answer, byte for byte. tests/bin comes first on PATH, with an
# `open` that prints what it would open.
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
failed=0
for dir in "$root"/tests/cases/*/; do
  dir=${dir%/}
  name=$(basename "$dir")
  set -- $(cat "$dir/command")
  executable=$1
  shift
  sed "s|\$CASE|$dir|g" "$dir/request.json" |
    PATH="$root/tests/bin:/usr/bin:/bin" "$root/$executable" "$@" > "$dir/.actual" 2>&1
  if cmp -s "$dir/.actual" "$dir/expected"; then
    echo "ok   $name"
  else
    echo "FAIL $name"
    diff "$dir/expected" "$dir/.actual" | head -20
    failed=1
  fi
  rm -f "$dir/.actual"
done
exit $failed
