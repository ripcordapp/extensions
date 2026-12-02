#!/bin/sh
# Sleep Timer sleeps the Mac, so its case runs it against tests/background.sh's stand-ins and
# prints, for each request, what it answered, how long it waited and the pmset it would have run.
. "$(dirname "$0")/background.sh"
timer=extensions/sleep-timer/bin/sleep-timer
at() { printf '"endsAt":"%s"' "$(/bin/date -u -r $((NOW + $1)) +%Y-%m-%dT%H:%M:%SZ)"; }
touch "$STUBS/allowed"

ask "sleep in a minute" $timer "$(request sleep-timer '{"action":"","time":"1"}')"
ask "sleep in 90 seconds, as chosen" $timer "$(request sleep-timer '{"action":"sleep","time":"1m 30s"}')"
ask "the display off in a minute" $timer "$(request sleep-timer '{"action":"display","time":"1"}')"
rm "$STUBS/allowed"
ask "sleep with no rule of Lid Awake's" $timer "$(request sleep-timer '{"action":"","time":"7s"}')"
ask "no time" $timer "$(request sleep-timer '{"action":"","time":""}')"
ask "no time that reads" $timer "$(request sleep-timer '{"action":"","time":"soon"}')"

stopped
ask "stopped" $timer "$(request sleep-timer '{"action":"","time":"30m"}')"
rm "$STUBS/then"
# An hour passes over a wait of seconds.
export JUMP=3600
ask "the Mac slept meanwhile" $timer "$(request sleep-timer '{"action":"","time":"30m"}')"
unset JUMP

ask "back after a relaunch with 12 seconds left" $timer \
  "$(request sleep-timer '{"action":"display","time":"30m"}' '' ",\"resume\":{$(at 12)}")"
ask "back after its time ran out" $timer \
  "$(request sleep-timer '{"action":"","time":"30m"}' '' ",\"resume\":{$(at -5)}")"

for minutes in 15 30 45 60 90; do
  ask "start $minutes minutes" $timer "$(request sleep-timer-$minutes '{}')"
done
ask "stop, with one set" $timer \
  "$(request stop-sleep-timer '{}' '' ",\"running\":{\"sleep-timer\":{\"arguments\":{\"time\":\"15\"},$(at 900)}}")"
ask "stop, with none" $timer "$(request stop-sleep-timer '{}')"
