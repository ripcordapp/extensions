#!/bin/sh
# extensions/arc, extensions/cra and extensions/chrome run the same bin/browser, the browser named
# by its first argument.
cd "$(dirname "$0")/.." || exit 1
cat > /dev/null
cmp extensions/cra/bin/browser extensions/chrome/bin/browser &&
  cmp extensions/cra/bin/browser extensions/arc/bin/browser && echo same
