#!/bin/sh
# The Bookmarks extension's forms and changes, the built-in's own tests ported
# (Tests/RipcordCoreTests/BookmarksTests.swift): each case writes a bookmarks file in a temporary
# folder, sends the request Ripcord would, and prints the answer, then the file as it's left, its
# carriage returns and byte order mark made visible. $1 picks the cases; `list` only takes this
# folder's path out of a list's answer.
cd "$(dirname "$0")/.." || exit 1
if [ "$1" = list ]; then
  extensions/bookmarks/bin/bookmarks 2>&1 | sed "s|$PWD/tests/cases|CASES|g"
  exit
fi
cat > /dev/null
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
real=$(cd -P "$tmp" && pwd)
folder=$tmp/home
file=$folder/bookmarks.md

# A case's name, and the file it starts from as printf writes it; - for no file and no folder.
given() {
  echo "== $1"
  rm -rf "$folder"
  [ "$2" != - ] || return 0
  mkdir -p "$folder"
  printf -- "$2" > "$file"
}
ask() {
  answer=$(printf '%s\n' "$1" | extensions/bookmarks/bin/bookmarks 2>&1)
  status=$?
  [ -z "$answer" ] || printf '%s\n' "$answer" | sed "s|$real|ROOT|g; s|$tmp|ROOT|g"
  [ $status -eq 0 ] || echo "[exit $status]"
}
send() {
  ask "$1"
  if [ -e "$file" ]; then
    echo "-- file"
    LC_ALL=C awk '{ gsub(/\r/, "<CR>"); if (NR == 1) sub(/^\357\273\277/, "<BOM>"); print }' "$file"
    [ ! -s "$file" ] || [ -z "$(tail -c 1 "$file")" ] || echo "<no final newline>"
  else
    echo "-- no file"
  fi
}
# Requests as Ripcord writes them, their keys sorted; what's typed arrives escaped as JSON.
request() {
  printf '{%s"apiVersion":1,"arguments":{%s},"command":"%s",%s"preferences":{"file":"%s"},"query":""}' \
    "$1" "$2" "$3" "$4" "$file"
}
# A name for a new group chooses New Group…, as the form's dropdown does.
fields() {
  group=$4
  [ -z "$5" ] || group=new
  printf '"description":"%s","group":"%s","newGroup":"%s","title":"%s","url":"%s"' "$3" "$group" "$5" "$1" "$2"
}
at() { printf '"data":{"line":%s,"text":"%s"},' "$1" "$2"; }
# add TITLE URL DESCRIPTION GROUP NEW-GROUP; edit and move take the bookmark's LINE and TEXT first.
add() { send "$(request '"action":"submit",' "$(fields "$@")" add '')"; }
edit() {
  where=$(at "$1" "$2")
  shift 2
  send "$(request '"action":"submit",' "$(fields "$@")" search "$where")"
}
to() { printf '"data":{"group":"%s","line":%s,"text":"%s"},' "$3" "$1" "$2"; }
move() { send "$(request '"action":"to",' '' search "$(to "$1" "$2" "$3")")"; }
delete() { send "$(request '"action":"delete",' '' search "$(at "$1" "$2")")"; }
form() { ask "$(request "\"action\":\"$1\"," '' search "$(at "$2" "$3")")"; }

sample='Notes.\n\n# Docs\n- [Swift](https://swift.org)\n\n## Sub\n- [Sub](https://sub.example)\n\n# Tools\n  * [x] [Raycast](https://raycast.com) - Launcher\n'
swift='- [Swift](https://swift.org)'
raycast='  * [x] [Raycast](https://raycast.com) - Launcher'
text='Links I keep.\n\n# Docs\n- [Swift](https://swift.org) - The language\n- [Bar](https://en.wikipedia.org/wiki/Bar_(law))\nnot a bookmark\n- [](https://empty.example)\n\n## Tools\n* [Raycast](https://raycast.com)'
crlf=$(printf '%s' "$text" | sed 's/\\n/\\r\\n/g')
noted='# Docs\n- [A](https://a.example)\n  - note about A\n# Tools\n- [T](https://t.example)\n'
tip='# A\n- [Japan](https://ja.wikipedia.org/wiki/日本)\n- [Tip](https://t.example "Home")\n'

case $1 in
  add)
    given "after the last bookmark of the group" "$sample"
    add Apple https://apple.com '' 3:Docs ''
    given "right after a heading with only sub-headings under it" '# A\n## B\n- [x](https://x.example)\n'
    add N https://n.example '' 1:A ''
    given "CRLF and no final newline, both kept" '# A\r\n- [a](https://a.example)'
    add b https://b.example '' 1:A ''
    given "a new group in that file, a blank line before it" '# A\r\n- [a](https://a.example)'
    add b https://b.example '' 0 New
    given "a new group in an empty file" ''
    add b https://b.example '' 0 New
    given "no group in an empty file" ''
    add b https://b.example '' 0 ''
    given "no file and no folder yet" -
    add b https://b.example '' 0 ''
    echo "-- folder"
    ls -A "$folder"
    given "no group goes below front matter, above the first heading" '---\ntitle: x\n---\n# Dev\n- [A](https://a.example)\n'
    add N https://n.example '' 0 ''
    given "no group goes to the top of a file that ends in an open code block" 'Notes\n```\ncode\n'
    add N https://n.example '' 0 ''
    given "no group goes after the bookmarks above the first heading" '- [a](https://a.example)\n# H\n'
    add N https://n.example '' 0 ''
    given "through a link to the file it points at, the link left a link" ''
    mv "$file" "$folder/real.md"
    ln -s real.md "$file"
    add b https://b.example '' 0 ''
    echo "-- folder"
    ls -A "$folder"
    echo "-- link to $(readlink "$file")"
    given "after the note indented under the last bookmark" "$noted"
    add B https://b.example '' 1:Docs ''
    given "after the code block indented under the last bookmark" '# Dev\n- [A](https://a.example)\n  ```\n  code\n  ```\n'
    add N https://n.example '' 1:Dev ''
    given "a new group by a name already there goes under that one" "$sample"
    add N https://n.example '' 0 Tools
    given "what's typed is trimmed, and a description follows a hyphen" "$sample"
    add '  Apple ' ' https://apple.com ' ' The company ' 3:Docs ''
    given "a title with a lone bracket that still reads back" "$sample"
    add 'a] [b' https://a.example '' 3:Docs ''
    ;;
  edit)
    given "in place, keeping the line's start" "$sample"
    edit 10 "$raycast" 'Raycast 2' https://raycast.com '' 9:Tools ''
    given "above the first heading stays there" '- [a](https://a.example)\n# H\n'
    edit 1 '- [a](https://a.example)' b https://a.example '' 0 ''
    given "the URL and the description" "$sample"
    edit 4 "$swift" Swift https://www.swift.org 'The language' 3:Docs ''
    given "spaces at the line's end stay" '# A\n- [A](https://a.example)  \n'
    edit 2 '- [A](https://a.example)  ' A2 https://a.example '' 1:A ''
    given "a URL as written, not percent-encoded" "$tip"
    edit 2 '- [Japan](https://ja.wikipedia.org/wiki/日本)' 日本 https://ja.wikipedia.org/wiki/日本 '' 1:A ''
    given "quotes, a backslash and Japanese, there and back" '# 日本\n- [Say "hi"](https://q.example/a\\b) - 説明 \\ "x"\n'
    edit 2 '- [Say \"hi\"](https://q.example/a\\b) - 説明 \\ \"x\"' 'Say \"bye\"' 'https://q.example/a\\b' '説明 \\ \"x\"' 1:日本 ''
    given "a CRLF file" '# A\r\n- [a](https://a.example)\r\n'
    edit 2 '- [a](https://a.example)' b https://a.example '' 1:A ''
    given "to another group, the line's start kept" "$sample"
    edit 10 "$raycast" 'Raycast 2' https://raycast.com Launcher 3:Docs ''
    given "to a new group" "$sample"
    edit 4 "$swift" Swift https://swift.org '' 3:Docs New
    given "to a new group by a name already there, under that one" "$sample"
    edit 4 "$swift" Swift https://swift.org '' 3:Docs Tools
    ;;
  move)
    given "the line as written, the last bookmark out of its group" "$sample"
    move 10 "$raycast" 3:Docs
    given "down past where it was" "$sample"
    move 4 "$swift" 9:Tools
    given "its note goes along" "$noted"
    move 2 '- [A](https://a.example)' 4:Tools
    given "the byte order mark stays at the start" '\357\273\277- [A](https://a.example)\n# Tools\n'
    move 1 '- [A](https://a.example)' 2:Tools
    given "the last line, which has no newline" '# A\n- [a](https://a.example)\n# B\n- [b](https://b.example)'
    move 4 '- [b](https://b.example)' 1:A
    given "a line the form can't edit moves whole" "$tip# B\n"
    move 3 '- [Tip](https://t.example \"Home\")' 4:B
    ;;
  delete)
    given "the first" "$text"
    delete 4 '- [Swift](https://swift.org) - The language'
    given "one in the middle" "$text"
    delete 5 '- [Bar](https://en.wikipedia.org/wiki/Bar_(law))'
    given "the last line, which has no newline" "$text"
    delete 10 '* [Raycast](https://raycast.com)'
    given "one in the middle of a CRLF file" "$crlf"
    delete 5 '- [Bar](https://en.wikipedia.org/wiki/Bar_(law))'
    given "the last line of a CRLF file" "$crlf"
    delete 10 '* [Raycast](https://raycast.com)'
    given "its note goes too, a heading stays" '- [Z](https://z.example)\n- [A](https://a.example)\n  - note about A\n  ## B\n'
    delete 2 '- [A](https://a.example)'
    given "a bookmark indented under it stays" '# Dev\n- [A](https://a.example)\n  - [B](https://b.example)\n'
    delete 2 '- [A](https://a.example)'
    ;;
  refused)
    given "delete: the line holds something else" "$sample"
    delete 4 '- [Other](https://other.example)'
    given "delete: the line is past the end" "$sample"
    delete 99 "$swift"
    given "edit: the line holds something else" "$sample"
    edit 4 '- [Other](https://o.example)' Swift https://swift.org '' 3:Docs ''
    given "move: the line holds something else" "$sample"
    move 4 '- [Other](https://o.example)' 9:Tools
    given "add: the group isn't on its line any more" "$sample"
    add a https://a.example '' 3:Gone ''
    given "no title" "$sample"
    add '' https://a.example '' 3:Docs ''
    given "no URL" "$sample"
    add x '' '' 3:Docs ''
    given "a URL with a space" "$sample"
    add x 'https://a b.example' '' 3:Docs ''
    given "a URL without a scheme" "$sample"
    add x no-scheme '' 3:Docs ''
    given "a URL whose parenthesis doesn't close" "$sample"
    add x 'https://a.example/(open' '' 3:Docs ''
    given "a title that would end the link early" "$sample"
    add 'x](y' https://a.example '' 3:Docs ''
    given "a title that reads back as a task item" "$sample"
    add 'x] [y' https://a.example '' 3:Docs ''
    given "an edit with no title" "$sample"
    edit 4 "$swift" ' ' https://swift.org '' 3:Docs ''
    given "a new group's name that isn't one heading" "$sample"
    add x https://a.example '' 0 'New #'
    given "New Group… chosen with no name" "$sample"
    send "$(request '"action":"submit",' '"description":"","group":"new","newGroup":" ","title":"x","url":"https://x.example"' add '')"
    given "edit: the bookmark moved down a line, and is found again" "Top\\n$sample"
    edit 4 "$swift" Swift2 https://swift.org '' 3:Docs ''
    given "edit: two lines hold its text, so it isn't found" "$sample$swift\\n"
    edit 5 "$swift" Swift2 https://swift.org '' 3:Docs ''
    given "a draft handed back: its group found again by name, the tab not asked for" "$sample"
    ask "$(request '' "$(fields T https://t.example d 7:Tools '')" add '')"
    given "a draft handed back: a new group's name stays, and No group" "$sample"
    ask "$(request '' "$(fields T https://t.example d 0 Fresh)" add '')"
    ask "$(request '' "$(fields T https://t.example d 0 '')" add '')"
    given "edit: re-formed with a new group chosen" "Top\\n$sample"
    edit 4 "$swift" Swift2 https://swift.org '' 3:Docs Fresh
    given "a draft handed back: its group gone becomes a new one" "$sample"
    ask "$(request '' "$(fields T https://t.example d 7:Gone '')" add '')"
    given "a new group in a file that ends in an open code block" '# A\n```\ncode\n'
    add x https://x.example '' 0 New
    given "edit: a line with a link title isn't opened" "$tip"
    form edit 3 '- [Tip](https://t.example \"Home\")'
    given "edit: nor saved over" "$tip"
    edit 3 '- [Tip](https://t.example \"Home\")' 'Tip 2' https://t.example '' 1:A ''
    given "move: no other group" '# A\n- [a](https://a.example)\n'
    form move 2 '- [a](https://a.example)'
    ;;
  data)
    # The default file, as Ripcord sends it with ~ expanded, under a home of the test's own, and
    # the file that was the default before 0.1.5. Each case ends with every file under that home.
    HOME=$folder
    export HOME
    old=$folder/.config/ripcord/bookmarks.md
    new=$folder/.config/ripcord/data/bookmarks/bookmarks.md
    # A case's name, then the old file and the new as printf writes them; - for none.
    home() {
      echo "== $1"
      rm -rf "$folder"
      mkdir -p "$(dirname "$new")"
      [ "$2" = - ] || printf -- "$2" > "$old"
      [ "$3" = - ] || printf -- "$3" > "$new"
      file=$new
    }
    files() {
      (cd "$folder" && find . -type f | sort | while read -r each; do echo "-- $each"; cat "$each"; done)
    }
    b=$(fields b https://b.example '' 0 '')
    was='# Old\n- [o](https://o.example)\n'
    now='# New\n- [n](https://n.example)\n'
    home "only the old file: it's the one listed and added to, and none is made at the new place" "$was" -
    ask "$(request '' '' search '')" | grep -o '"id":"[^"]*","title":"[^"]*"\|"type":"reveal","target":"[^"]*"'
    ask "$(request '"action":"submit",' "$b" add '')"
    files
    home "neither: the first bookmark makes the new file, and its folder" - -
    rmdir "$(dirname "$new")"
    ask "$(request '"action":"submit",' "$b" add '')"
    files
    home "both: the new file, the old one left as it is" "$was" "$now"
    ask "$(request '"action":"submit",' "$b" add '')"
    files
    home "no file in the request: the same default, and the same way back" "$was" -
    ask "{\"action\":\"submit\",\"apiVersion\":1,\"arguments\":{$b},\"command\":\"add\",\"preferences\":{},\"query\":\"\"}"
    files
    home "a file that's set is used as it's set, whatever is at the old place" "$was" -
    file=$folder/mine.md
    ask "$(request '"action":"submit",' "$b" add '')"
    files
    ;;
  forms)
    given "edit: the bookmark's own, its group chosen" "$sample"
    form edit 10 "$raycast"
    given "edit: one above the first heading" '- [a](https://a.example) - "A"\n# H\n'
    form edit 1 '- [a](https://a.example) - \"A\"'
    given "edit: the line holds something else" "$sample"
    form edit 4 '- [Other](https://o.example)'
    given "move: every group but its own" "$sample"
    form move 4 "$swift"
    given "move: one above the first heading" '- [a](https://a.example)\n# H\n'
    form move 1 '- [a](https://a.example)'
    given "add: no browser in front" "$sample"
    ask "$(request '' '' add '')"
    given "add: no file yet" -
    ask "$(request '' '' add '')"
    given "add: a # line in front matter is no group" '---\n# generated\ntitle: x\n---\n# Dev\n'
    ask "$(request '' '' add '')"
    given "add: a rule at the top that never closes is just a rule" '---\n# Docs\n- [A](https://a.example)\n'
    ask "$(request '' '' add '')"
    # A browser in front: stand-ins that answer a page, its title the script they were given, then
    # a new tab, then nothing in time.
    mkdir "$tmp/bin"
    printf '#!/bin/sh\necho "\\"CFBundleIdentifier\\"=\\"com.apple.Safari\\""\n' > "$tmp/bin/lsappinfo"
    printf '#!/bin/sh\necho "https://example.com/a?b=c"\nsed -n "/application id/p; /theTab/p"\n' > "$tmp/bin/osascript"
    chmod 755 "$tmp/bin/lsappinfo" "$tmp/bin/osascript"
    PATH=$tmp/bin:$PATH
    given "add: Safari's tab in front" "$sample"
    ask "$(request '' '' add '')"
    printf '#!/bin/sh\nprintf "chrome://newtab/\\nNew Tab\\n"\n' > "$tmp/bin/osascript"
    given "add: a new tab isn't a bookmark" "$sample"
    ask "$(request '' '' add '')"
    printf '#!/bin/sh\nexec sleep 5\n' > "$tmp/bin/osascript"
    given "add: a browser that doesn't answer" "$sample"
    ask "$(request '' '' add '')"
    ;;
esac
