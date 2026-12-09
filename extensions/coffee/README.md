# Coffee

Coffee as a Ripcord extension: keeps the Mac awake with macOS's `caffeinate`, with the commands
Ripcord's built-in Coffee had, after Raycast's Coffee.

- **Caffeinate** keeps it awake until Decaffeinate, or for the time typed in its field: `1h 30m`,
  `90m`, `45s` or `1.5h`, a bare number being minutes.
- **Decaffeinate** lets it sleep again, and **Toggle Caffeinate** does whichever applies.
- **Caffeinate for ...** takes whole hours, minutes and seconds.
- **Caffeinate Until** takes a time of day: `5pm`, `5:30 pm`, `17:30`, or a bare `5` for
  whichever of 5:00 and 17:00 comes next.
- **Caffeinate While** lists the running apps, the one you were in first; Return keeps the Mac
  awake while that one runs.
- **Caffeinate Status** says whether it's on, and for how long.

While it's on, the root search pins “Coffee Is On” with the time left, whose Return turns it off,
and the menu bar shows it.

Its options, as the built-in's: **Prevent Display Sleep** (`-d`), **Prevent System Sleep** (`-i`),
**Prevent Disk Sleep** (`-m`), all three on at first, **Prevent System Sleep on AC Power** (`-s`,
for example with the lid closed), and **Start Caffeination When Ripcord Starts**.

Where it differs from the built-in:

- A time typed after the command, as “caffeinate 1h 30m”, is typed in Caffeinate's field instead.
- Caffeinate While is a list, where the built-in had a menu beside the search bar, and it waits
  for the one app picked, not for every copy of it.
- An option changed while Coffee is on is taken the next time it starts.
- Quitting Ripcord no longer ends Coffee for good: it comes back at the next launch with the
  time it had left, as it did only after a crash. Not after the Mac restarts (Ripcord 0.9.9 on),
  as Raycast's is off then.
- Where the built-in beeped, with nothing to turn off, Decaffeinate says “Not caffeinated”.
- A time of day is counted in days of 24 hours, so it's an hour off across a clock change.

Its commands run in the background, which needs Ripcord 0.9.0; an older Ripcord doesn't list a
background command, so it has nothing to start. Written in sh and awk, which every Mac has, so
it needs nothing installed. Its `exec` permission is for `caffeinate`, and for `lsappinfo`, which
names the running apps.

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/coffee
```

Its icon draws Tabler Icons' `coffee` on a tile; see [LICENSE-tabler.txt](LICENSE-tabler.txt).
