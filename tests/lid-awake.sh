#!/bin/sh
# Lid Awake disables sleep as root, so its case runs it against tests/background.sh's stand-ins
# and prints, for each request, what it answered, how long it waited and the sudo it would have
# run: above all that sleep is let again however it ends.
. "$(dirname "$0")/background.sh"
lid=extensions/lid-awake/bin/lid-awake
at() { printf '"endsAt":"%s"' "$(/bin/date -u -r $((NOW + $1)) +%Y-%m-%dT%H:%M:%SZ)"; }
disabled() { printf ' SleepDisabled\t\t%s\n sleep                1\n' "$1" > "$STUBS/settings"; }
battery "AC Power" 100
disabled 1

ask "not allowed yet" $lid "$(request lid-awake '{"time":""}')"
touch "$STUBS/allowed"
ask "for a minute, to the end" $lid "$(request lid-awake '{"time":"1"}' '{"low-battery":"10"}')"
ask "no time that reads" $lid "$(request lid-awake '{"time":"soon"}')"

stopped
ask "until turned off, stopped" $lid "$(request lid-awake '{"time":""}' '{"low-battery":"10"}')"
ask "for 2 hours, stopped" $lid "$(request lid-awake '{"time":"2h"}')"
ask "back after a relaunch with 100 seconds left, stopped" $lid \
  "$(request lid-awake '{"time":"2h"}' '' ",\"resume\":{$(at 100)}")"
rm "$STUBS/then"
ask "back after a relaunch with 45 seconds left, to the end" $lid \
  "$(request lid-awake '{"time":"2h"}' '' ",\"resume\":{$(at 45)}")"
ask "back after its time ran out" $lid "$(request lid-awake '{"time":"2h"}' '' ",\"resume\":{$(at -5)}")"

battery "Battery Power" 10
ask "on battery at the limit" $lid "$(request lid-awake '{"time":""}' '{"low-battery":"10"}')"
ask "on battery at the limit, the option unset" $lid "$(request lid-awake '{"time":""}')"
battery "AC Power" 5
stopped
ask "low but charging, stopped" $lid "$(request lid-awake '{"time":""}' '{"low-battery":"10"}')"
battery "Battery Power" 5
ask "low with the limit at Never, stopped" $lid "$(request lid-awake '{"time":""}' '{"low-battery":"0"}')"

# The battery reaches the limit after the first wait.
battery "Battery Power" 11
echo 'sed -i "" "s/11%/10%/" "$STUBS/batt"' > "$STUBS/then"
ask "the battery runs low while it's on" $lid "$(request lid-awake '{"time":""}' '{"low-battery":"10"}')"
battery "AC Power" 100
# Sleep Timer, or anyone, lets the Mac sleep again after the first wait.
echo 'printf " SleepDisabled\t\t0\n" > "$STUBS/settings"' > "$STUBS/then"
ask "sleep is let again from elsewhere" $lid "$(request lid-awake '{"time":"2h"}')"
rm "$STUBS/then"
disabled 1

ask "cleanup" "$lid cleanup" "$(request lid-awake '{"time":""}')"
ask "turn off, while on" $lid \
  "$(request turn-off-lid-awake '{}' '' ',"running":{"lid-awake":{"arguments":{"time":""}}}')"
ask "turn off, while off" $lid "$(request turn-off-lid-awake '{}')"
