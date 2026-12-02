#!/bin/sh
# Dummy Text answers random text, so its case checks lengths instead: for each language and each
# length typed, how many characters it answers to paste, and that the second way answers them to copy. Its request is left unread.
cd "$(dirname "$0")/.." || exit 1
cat > /dev/null
for language in "" en; do
  for length in "" abc 0 6 " 40 " 10000 20000 -3; do
    printf '{"apiVersion":1,"command":"generate","query":"","arguments":{"length":"%s","language":"%s"},"preferences":{},"action":null}\n' \
      "$length" "$language" |
      extensions/dummy-text/bin/dummy-text | sed -e 's/^{"paste":"//' -e 's/"}$//' | tr -d '\n' |
      LC_ALL=en_US.UTF-8 wc -m | tr -d ' '
  done
done
# ⌘Return's way answers the text to copy instead.
printf '{"apiVersion":1,"command":"generate","query":"","arguments":{"length":"3","language":"en"},"preferences":{},"action":"alternate"}\n' |
  extensions/dummy-text/bin/dummy-text | cut -c 1-8
