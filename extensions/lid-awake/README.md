# Lid Awake

Lid Awake as a Ripcord extension: keeps the Mac awake with its lid closed, on battery too, as
Ripcord's built-in Lid Awake did. macOS sleeps a closed Mac on battery whatever an app asks,
unless `pmset -a disablesleep 1` is set, which takes root.

- **Lid Awake** turns it on until it's turned off, or for the time typed in its field: `2h`,
  `1h 30m` or `45s`, a bare number being minutes.
- **Turn Off Lid Awake** lets the Mac sleep again.

While it's on, the Mac doesn't sleep at all. The root search pins “Lid Awake Is On” with the time
left, whose Return turns it off, and the menu bar shows it.

It needs a one-time administrator password: **Allow…** under Settings › Extensions › Lid Awake
installs a sudoers rule for exactly the two lines its permissions name,
`/usr/bin/pmset -a disablesleep 0` and `1`, so it can turn itself off unattended. A Mac that
allowed the built-in needs no password again. **Remove…** takes the rule out.

Its option, **Turn Off at Low Battery**: on battery, it turns itself off at this charge (10% as
it comes, or Never), so a closed Mac doesn't run flat, and it doesn't turn on that low.

Sleep is let again however it ends: when its time is up, when it's stopped, when Ripcord quits or
the extension is turned off, updated or removed, and, after a crash, when Ripcord next starts.
It also turns itself off when something else lets the Mac sleep again, as
[Sleep Timer](../sleep-timer) does before it sleeps the Mac.

Where it differs from the built-in:

- A time typed after the command, as “lid awake 2h”, is typed in the command's field instead.
- Lid Awake run while it's on starts it again, with the time typed, where the built-in turned it
  off. Turn Off Lid Awake, or Return on its pinned row, turns it off.
- The battery and the time are looked at every 30 seconds, not every second.
- It comes back when Ripcord starts again, with the time it had left, unless the Mac restarted
  meanwhile (Ripcord 0.9.9 on).
- Turn Off Lid Awake run while it's off lets the Mac sleep again all the same, where the built-in
  beeped.

Its commands run in the background, which needs Ripcord 0.9.0; an older Ripcord doesn't list a
background command, so it has nothing to start. Written in sh and awk, which every Mac has, so
it needs nothing installed. Its `exec` permission is for `pmset` and `sudo`.

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/lid-awake
```

Its icon draws Tabler Icons' `sun` on a tile; see [LICENSE-tabler.txt](LICENSE-tabler.txt).
