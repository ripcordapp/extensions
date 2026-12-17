# Sourced by the cases of Coffee, Sleep Timer, Lid Awake and Brightness Control, first thing. No
# test keeps this Mac awake, puts it to sleep or asks sudo for anything: it makes a folder of
# stand-ins and points the extensions at them, through the variables they take their commands from
# and through PATH. Each writes what it was run with to a log, which `ask` prints under the answer.
cd "$(dirname "$0")/.." || exit 1
cat > /dev/null
STUBS=$(mktemp -d) || exit 1
trap 'rm -rf "$STUBS"' EXIT
export STUBS TZ=UTC
export RIPCORD_DATA="$STUBS/data" RIPCORD_PMSET="$STUBS/pmset" RIPCORD_SUDO="$STUBS/sudo" RIPCORD_CAFFEINATE="$STUBS/caffeinate"
PATH=$STUBS:$PATH

stub() {
  cat > "$STUBS/$1"
  chmod 755 "$STUBS/$1"
}
# The clock: 2026-12-03 10:00:00 UTC, which only the stand-in for sleep moves.
NOW=1796292000
stub date << 'EOF'
#!/bin/sh
[ "$*" = +%s ] && exec cat "$STUBS/now"
exec /bin/date "$@"
EOF
# Takes no time and moves the clock on instead, by $JUMP when the Mac is to have slept
# meanwhile. Then what the file `then` says happens: $PPID there is the script that waits.
stub sleep << 'EOF'
#!/bin/sh
echo $(($(cat "$STUBS/now") + ${JUMP:-$1})) > "$STUBS/now"
[ ! -e "$STUBS/then" ] || . "$STUBS/then"
EOF
# The battery and the settings are read from files; anything else is only logged.
stub pmset << 'EOF'
#!/bin/sh
case $* in
  "-g batt") cat "$STUBS/batt" ;;
  -g) cat "$STUBS/settings" ;;
  *) echo "pmset $*" >> "$STUBS/log" ;;
esac
EOF
# Allowed while the file `allowed` is there. Runs nothing.
stub sudo << 'EOF'
#!/bin/sh
echo "sudo $*" | sed "s|$STUBS/||" >> "$STUBS/log"
[ -e "$STUBS/allowed" ]
EOF
stub caffeinate << 'EOF'
#!/bin/sh
echo "caffeinate${*:+ $*}" >> "$STUBS/log"
EOF
# The app with pid 4242 runs; no other does.
stub ps << 'EOF'
#!/bin/sh
[ "$*" = "-p 4242" ]
EOF

battery() {
  printf "Now drawing from '%s'\n -InternalBattery-0 (id=1)\t%s%%; discharging; 3:10 remaining present: true\n" \
    "$1" "$2" > "$STUBS/batt"
}

# Runs a script as Ripcord would, with the request $3, from the clock's start: prints what it
# answered, how it ended when it failed, how far the clock moved and what it ran. $4 is a line
# the log is waited for, when what writes it is left running beside the script.
ask() {
  printf '%s\n' "-- $1"
  echo $NOW > "$STUBS/now"
  : > "$STUBS/log"
  # The shell's own line about a script that was stopped, which names its pid, isn't kept.
  { printf '%s\n' "$3" | $2 2>&1; } 2> /dev/null
  status=$?
  [ $status -eq 0 ] || echo "exit $status"
  moved=$(($(cat "$STUBS/now") - NOW))
  [ $moved -eq 0 ] || echo "clock +$moved"
  tries=0
  until [ -z "${4:-}" ] || grep -q "$4" "$STUBS/log" || [ $tries -ge 50 ]; do
    /bin/sleep 0.1
    tries=$((tries + 1))
  done
  # A caffeinate that waits for the script itself names a pid that differs each time.
  sed 's/-w 4242$/-w APP/; s/-w [0-9]*$/-w ITSELF/; s/-w APP$/-w 4242/' "$STUBS/log"
  echo
}
# As Ripcord's Stop: SIGTERM to the script, at its first wait.
stopped() { echo 'kill -TERM $PPID' > "$STUBS/then"; }
# The request for the command $1 with the arguments $2, then the preferences and what follows
# `query`, as `resume` and `running`.
request() {
  printf '{"apiVersion":1,"arguments":%s,"command":"%s","preferences":%s,"query":""%s}' \
    "$2" "$1" "${3:-$none}" "${4:-}"
}
none='{}'
