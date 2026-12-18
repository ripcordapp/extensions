#!/bin/sh
# Brightness Control changes the display's brightness, so its case runs it against a stand-in for
# Lunar and prints, for each request, what it answered and what it ran Lunar with.
. "$(dirname "$0")/background.sh"
export RIPCORD_LUNAR="$STUBS/lunar" FAILS=
brightness=extensions/brightness-control/bin/brightness-control

# Answers the cursor's display from a file. $FAILS names what fails: the read as Lunar does for a
# display it doesn't find, on stdout, and a write as for arguments it can't read, on stderr.
stub lunar << 'END'
#!/bin/sh
echo "lunar $*" >> "$STUBS/log"
case $FAILS:$* in
  read:*" --json") echo 'Display Not Found: cursor'; exit 1 ;;
  *" --json") cat "$STUBS/display" ;;
  adaptive:*" adaptive "* | brightness:*" brightness "*)
    printf 'Error: Lunar refused\nUsage: lunar displays [<options>]\n' >&2
    exit 64 ;;
esac
END
# The display under the cursor: its brightness, whether it's adaptive and its name, as JSON. Its
# schedules hold a brightness of their own, as Lunar's do.
display() {
  printf '{\n  "AAAA-1": {"adaptive":%s,"brightness":%s,"name":"%s","schedules":[%s]}\n}\n' \
    "$2" "$1" "$3" '{"brightness":0.7}' > "$STUBS/display"
}

display 47 false Built-in
ask "up" "$brightness up" "$(request up '{}' '{"show-display-name":"false","step":"10"}')"
ask "down, with no options sent" "$brightness down" "$(request down '{}')"
ask "up by 25" "$brightness up" "$(request up '{}' '{"step":"25"}')"
ask "down by a step that isn't one" "$brightness down" "$(request down '{}' '{"step":"0"}')"
ask "set to 60" "$brightness set-brightness" "$(request set-brightness '{"level":" 60 "}')"
for level in abc 101 -5 ''; do
  ask "set to “${level}”" "$brightness set-brightness" \
    "$(request set-brightness "{\"level\":\"$level\"}")"
done
ask "max" "$brightness max-brightness" "$(request max-brightness '{}')"
ask "min" "$brightness min-brightness" "$(request min-brightness '{}')"

display 95 false Built-in
ask "up from 95" "$brightness up" "$(request up '{}')"
display 5 false Built-in
ask "down from 5" "$brightness down" "$(request down '{}')"

display 47 false Built-in
ask "up on the built-in display" "$brightness up" "$(request up '{}' '{"display":"builtin"}')"
ask "max on the built-in display" "$brightness max-brightness" \
  "$(request max-brightness '{}' '{"display":"builtin"}')"
ask "up on a display that isn't an option" "$brightness up" "$(request up '{}' '{"display":"main"}')"

display 47 true '27\" 左'
ask "set to 0, adaptive and named" "$brightness set-brightness" \
  "$(request set-brightness '{"level":"0"}' '{"show-display-name":"true"}')"
ask "up, adaptive and named" "$brightness up" "$(request up '{}' '{"show-display-name":"true"}')"

FAILS=read
ask "a read that fails" "$brightness up" "$(request up '{}')"
FAILS=adaptive
ask "adaptive mode that stays on" "$brightness max-brightness" "$(request max-brightness '{}')"
FAILS=brightness
ask "a change that fails" "$brightness up" "$(request up '{}')"
ask "a level that fails" "$brightness max-brightness" "$(request max-brightness '{}')"
FAILS=
echo '{}' > "$STUBS/display"
ask "no display" "$brightness up" "$(request up '{}')"
ask "no built-in display" "$brightness up" "$(request up '{}' '{"display":"builtin"}')"
rm "$STUBS/lunar"
ask "no Lunar" "$brightness up" "$(request up '{}')"
