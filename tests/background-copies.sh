#!/bin/sh
# extensions/coffee, extensions/sleep-timer and extensions/lid-awake source the same bin/common.sh.
cd "$(dirname "$0")/.." || exit 1
cat > /dev/null
cmp extensions/coffee/bin/common.sh extensions/sleep-timer/bin/common.sh &&
  cmp extensions/coffee/bin/common.sh extensions/lid-awake/bin/common.sh && echo same
