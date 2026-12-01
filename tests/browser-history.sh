#!/bin/sh
# The Chrome extension's Search History reads a Chromium History file, so its case builds one in a
# temporary home: pages with a quote, a tab and a newline in their titles, one without a title, one
# hidden (left out), and their visit times out of order (answered newest first).
cd "$(dirname "$0")/.." || exit 1
cat > /dev/null
home=$(mktemp -d) || exit 1
trap 'rm -rf "$home"' EXIT
folder="$home/Library/Application Support/Google/Chrome/Default"
mkdir -p "$folder"
/usr/bin/sqlite3 "$folder/History" "
  CREATE TABLE urls (id INTEGER PRIMARY KEY, url TEXT, title TEXT, last_visit_time INTEGER, hidden INTEGER);
  INSERT INTO urls (url, title, last_visit_time, hidden) VALUES
    ('https://example.com/a', 'Say \"hi\"', 300, 0),
    ('https://example.org/', 'Tab' || char(9) || 'and' || char(10) || 'line', 500, 0),
    ('http://localhost:3000/x', '', 400, 0),
    ('https://hidden.example/', 'Hidden', 900, 1);"
printf '{"apiVersion":1,"arguments":{},"command":"search-history","preferences":{},"query":""}\n' |
  HOME=$home extensions/chrome/bin/browser chrome search-history
