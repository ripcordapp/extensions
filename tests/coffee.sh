#!/bin/sh
# Coffee runs caffeinate and keeps time, so its case runs it against tests/background.sh's
# stand-ins and prints, for each request, what it answered and the caffeinate it would have run.
. "$(dirname "$0")/background.sh"
coffee=extensions/coffee/bin/coffee
# Two apps with a Dock icon and one without; the second is the one in front.
stub lsappinfo << 'EOF'
#!/bin/sh
[ "$1" = front ] && { echo "ASN:0x0-0x3003:"; exit; }
cat << 'LIST'
 1) "loginwindow" ASN:0x0-0x1001:
    bundleID="com.apple.loginwindow"
    pid = 464 token=[sess=100023 pid=464 uid:0,0,4294967295 g:0,0 pV:1042] type="UIElement" flavor=3 Version="1" fileType="APPL" creator="lgnw" Arch=ARM64
 2) "Xcode" ASN:0x0-0x2002:
    bundleID="com.apple.dt.Xcode"
    pid = 4242 token=[sess=100023 pid=4242 uid:501,501,501 g:20,20 pV:1] !signalled type="Foreground" flavor=3 Version="1" fileType="APPL" creator="????" Arch=ARM64
 3) "A "B" \ メモ" ASN:0x0-0x3003: (in front)
    bundleID="com.example.notes"
    pid = 77 token=[sess=100023 pid=77 uid:501,501,501 g:20,20 pV:1] !signalled type="Foreground" flavor=3 Version="1" fileType="APPL" creator="????" Arch=ARM64
LIST
EOF

at() { printf '"endsAt":"%s"' "$(/bin/date -u -r $((NOW + $1)) +%Y-%m-%dT%H:%M:%SZ)"; }
timed=",\"running\":{\"caffeinate\":{\"arguments\":{\"time\":\"2h\"},$(at 5400)}}"
untimed=',"running":{"caffeinate":{"arguments":{"time":""}}}'
while=',"running":{"caffeinate":{"arguments":{"app":"Xcode","pid":"4242"}}}'

ask "until stopped, with the options as they come" $coffee "$(request caffeinate '{"time":""}')"
ask "started at launch, with no arguments" $coffee "$(request caffeinate '{}' \
  '{"prevent-display":"true","prevent-disk":"true","prevent-sleep-on-ac":"false","prevent-system":"true","start-on-launch":"true"}')"
ask "every option off" $coffee "$(request caffeinate '{}' \
  '{"prevent-display":"false","prevent-disk":"false","prevent-sleep-on-ac":"false","prevent-system":"false"}')"
ask "the display left to sleep, awake on AC" $coffee "$(request caffeinate '{}' \
  '{"prevent-display":"false","prevent-disk":"true","prevent-sleep-on-ac":"true","prevent-system":"true"}')"
ask "for 25 seconds, to the end" $coffee "$(request caffeinate '{"time":"25s"}')" caffeinate

stopped
for time in "1h 30m" 90m 1H30M 1.5h 45 .5 168h; do
  ask "for $time, stopped" $coffee "$(request caffeinate "{\"time\":\"$time\"}")" caffeinate
done
rm "$STUBS/then"
for time in "1h 30" 0 abc 1e3 1.2.3h 169h; do
  ask "for $time" $coffee "$(request caffeinate "{\"time\":\"$time\"}")"
done

# The clock says 10:00.
stopped
for time in 5pm "5:30 PM" 17:30 5 11 09:00 12am 24 " 7 "; do
  ask "until $time, stopped" $coffee "$(request caffeinate "{\"until\":\"$time\"}")" caffeinate
done
rm "$STUBS/then"
for time in 25 5:7 12:60 noon; do
  ask "until $time" $coffee "$(request caffeinate "{\"until\":\"$time\"}")"
done

ask "while an app runs" $coffee "$(request caffeinate '{"app":"Xcode","pid":"4242"}')"
ask "while an app that has quit" $coffee "$(request caffeinate '{"app":"Notes","pid":"77"}')"
ask "while what isn't a pid" $coffee "$(request caffeinate '{"app":"x","pid":"1; true"}')"

# What's left of the time is kept, not the time first asked for; the command's own `running`
# is another's, here made to differ.
stopped
ask "back after a relaunch with 100 seconds left" $coffee \
  "$(request caffeinate '{"time":"2h"}' '' ",\"resume\":{$(at 100)},\"running\":{\"other\":{\"arguments\":{\"time\":\"9h\"},$(at 9000)}}")" caffeinate
rm "$STUBS/then"
ask "back after a relaunch, until stopped" $coffee "$(request caffeinate '{"time":""}' '' ',"resume":{}')"
ask "back after its time ran out" $coffee "$(request caffeinate '{"time":"2h"}' '' ",\"resume\":{$(at -5)}")"
ask "back after its app quit" $coffee "$(request caffeinate '{"app":"Notes","pid":"77"}' '' ',"resume":{}')"

for command in decaffeinate toggle-caffeinate caffeinate-status; do
  ask "$command, off" $coffee "$(request $command '{}')"
  ask "$command, on until stopped" $coffee "$(request $command '{}' '' "$untimed")"
  ask "$command, on for 1h 30m more" $coffee "$(request $command '{}' '' "$timed")"
  ask "$command, on while Xcode runs" $coffee "$(request $command '{}' '' "$while")"
done

ask "for 1 hour 30 minutes" $coffee "$(request caffeinate-for '{"hours":"1","minutes":" 30 ","seconds":""}')"
ask "for 90 seconds" $coffee "$(request caffeinate-for '{"hours":"","minutes":"","seconds":"90"}')"
ask "for nothing" $coffee "$(request caffeinate-for '{"hours":"","minutes":"","seconds":""}')"
ask "for half an hour" $coffee "$(request caffeinate-for '{"hours":"0.5","minutes":"","seconds":""}')"
ask "for too long" $coffee "$(request caffeinate-for '{"hours":"169","minutes":"","seconds":""}')"
ask "until 5pm" $coffee "$(request caffeinate-until '{"time":"5pm"}')"
ask "until whenever" $coffee "$(request caffeinate-until '{"time":"later"}')"
ask "the apps to stay awake for" $coffee "$(request caffeinate-while '{}')"
