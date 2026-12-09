# Sleep Timer

Sleep Timer as a Ripcord extension: sleeps the Mac, or only turns its display off, when the time
is up, with the commands Ripcord's built-in Sleep Timer had, after Raycast's Sleep Timer.

- **Sleep Timer** takes a time in its first field, `30m`, `1h 30m` or `45s`, a bare number being
  minutes, and in its second whether to Sleep, as it comes, or Turn Off Display.
- **Start 15**, **30**, **45**, **60** and **90 Minute Sleep Timer** sleep the Mac after that
  long.
- **Stop Sleep Timer** stops the one that's set. A timer set while another runs takes its place.

While one is set, the root search pins it with the time left, whose Return stops it, and the menu
bar shows it.

If the Mac sleeps before the time is up, the timer ends, so it doesn't put the Mac back to sleep
as it wakes. Before sleeping the Mac it runs `sudo -n pmset -a disablesleep 0`, as
[Lid Awake](../lid-awake) would otherwise keep the Mac awake through the sleep asked for. Lid
Awake's own permission is what allows that line; without it sleep isn't disabled, the line fails
and nothing more is asked.

Where it differs from the built-in:

- A time typed after the command, as “sleep timer 30m”, is typed in the command's field instead,
  and Sleep or Turn Off Display is chosen in its menu, where the built-in listed a row for each.
- The built-in turned Lid Awake off before sleeping the Mac. This lets the Mac sleep again, and
  Lid Awake turns itself off when it sees that, within half a minute.
- A timer comes back when Ripcord starts again, with the time it had left, unless the Mac
  restarted meanwhile (Ripcord 0.9.9 on).
- Where the built-in beeped, with no timer to stop, Stop Sleep Timer says so.

Its commands run in the background, which needs Ripcord 0.9.0; an older Ripcord doesn't list a
background command, so it has nothing to start. Written in sh and awk, which every Mac has, so
it needs nothing installed. Its `exec` permission is for `pmset` and that `sudo`.

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/sleep-timer
```

Its icon is Raycast's Sleep Timer extension's, by dtmzr; see
[LICENSE-icon.txt](LICENSE-icon.txt).
