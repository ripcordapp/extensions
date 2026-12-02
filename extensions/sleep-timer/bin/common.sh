# Sourced by the script beside it. The same file in Coffee, Sleep Timer and Lid Awake, as each
# extension is installed alone (tests/background-copies.sh). It reads the request and holds what
# the three share.

fail() { echo "$1" >&2; exit 1; }

# Ripcord before 0.9.0 lists the commands that aren't background ones, and can't start or stop
# anything for them. It sets no RIPCORD_DATA, which tells it apart.
[ -n "$RIPCORD_DATA" ] || { echo '{"hud":"Update Ripcord to use this command."}'; exit 0; }

# The request as lines of path=value, as arguments.time=1h 30m or running.caffeinate.endsAt=…:
# every key by its whole path, as `running` repeats `arguments` and `endsAt`. A string is kept as
# it was sent, escapes and all, so it goes back into JSON as it is; an object is path={}.
# These requests hold no arrays, so none is read.
fields=$(LC_ALL=C awk '
  function path(   p, d) { for (d = 1; d <= depth; d++) p = p (d > 1 ? "." : "") name[d]; return p }
  {
    for (i = 1; i <= length($0); i++) {
      c = substr($0, i, 1)
      if (c == "\"") {
        for (j = i + 1; j <= length($0) && substr($0, j, 1) != "\""; j++)
          if (substr($0, j, 1) == "\\") j++
        text = substr($0, i + 1, j - i - 1)
        i = j
        if (key) name[depth] = text; else print path() "=" text
      } else if (c == "{") {
        if (depth) print path() "={}"
        depth++
        key = 1
      } else if (c == "}") depth--
      else if (c == ":") key = 0
      else if (c == ",") key = 1
      else if (c != " ") {
        # A number, true, false or null.
        for (j = i; j < length($0) && substr($0, j + 1, 1) !~ /[,}]/; j++);
        print path() "=" substr($0, i, j - i + 1)
        i = j
      }
    }
  }')
get() { printf '%s\n' "$fields" | sed -n "s/^$1=//p"; }

now=$(date +%s)
# Seconds since 1970 to Ripcord's endsAt and back: UTC, as 2026-12-03T10:00:00Z.
iso() { date -u -r "$1" +%Y-%m-%dT%H:%M:%SZ; }
epoch() { date -j -u -f %Y-%m-%dT%H:%M:%SZ "$1" +%s; }

# Seconds for a time typed as the built-ins took it: 1h 30m, 90m, 1h30m, 45s or 1.5h, a bare
# number being minutes. Nothing for anything else, for no time at all, or for more than a week.
duration() {
  printf '%s\n' "$1" | awk '{
    text = tolower($0)
    gsub(/[ \t]/, "", text)
    number = "([0-9]+\\.?[0-9]*|\\.[0-9]+)"
    if (text ~ "^" number "$") total = text * 60
    else if (text ~ "^(" number "[hms])+$")
      while (match(text, /^[0-9.]+/)) {
        unit = substr(text, RLENGTH + 1, 1)
        total += substr(text, 1, RLENGTH) * (unit == "h" ? 3600 : unit == "m" ? 60 : 1)
        text = substr(text, RLENGTH + 2)
      }
    if (total <= 0 || total > 604800) exit
    whole = int(total)
    print (whole < total ? whole + 1 : whole)
  }'
}

# Sets $end, when the command turns itself off in seconds since 1970, empty for one that goes on
# until it's stopped: after a relaunch what its status last said, so the time left is kept
# rather than started over; else the time in its field.
resume=$(get resume)
ends() {
  end=
  if [ -n "$resume" ]; then
    end=$(get resume.endsAt)
    [ -z "$end" ] || end=$(epoch "$end") || exit 1
    # Its time ran out while Ripcord was away.
    [ -z "$end" ] || [ "$end" -gt "$now" ] || exit 0
    return 0
  fi
  time=$(get arguments.time)
  [ -n "$time" ] || return 0
  left=$(duration "$time")
  [ -n "$left" ] || fail "Type a time, as 1h 30m, 90m or 45s."
  end=$((now + left))
}

# Waits $1 seconds, or until a signal: sh runs a trap only once the command it waits on has
# ended, and `wait` is the one a signal ends. The sleep left behind writes nowhere, so it holds
# no pipe Ripcord reads, and ends by itself.
pause() {
  sleep "$1" > /dev/null 2>&1 &
  wait $!
}
