#!/bin/sh
# extensions/arc and extensions/cra run the same bin/, the browser named by its first argument.
cd "$(dirname "$0")/.." || exit 1
cat > /dev/null
diff -r extensions/arc/bin extensions/cra/bin && echo same
