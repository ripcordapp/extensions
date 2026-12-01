# Ripcord extensions

Extensions for [Ripcord](https://github.com/ripcordapp/ripcord), the macOS launcher, one folder
each. Ripcord's Store lists them from `index.json` and installs one into
`~/.config/ripcord/extensions/<name>/`.

How an extension is written, and what Ripcord asks of it, is in Ripcord's
[design doc](https://github.com/ripcordapp/ripcord/blob/main/docs/design/extensions.md).

## Adding or changing one

- Give it a folder named as its `ripcord.json` names it: lowercase letters, digits and hyphens.
- Run `scripts/build-index.py` to write `index.json` again; CI fails while it's out of date.
- Add a case to `tests/cases/<name>/`: its `command`, the `request.json` Ripcord sends, and the
  `expected` answer. `sh tests/run.sh` runs them all with macOS's own tools.
- An answer that differs each time, as Dummy Text's, is checked by a script the case's `command`
  names, which prints what has to hold (`tests/dummy-text-lengths.sh` prints lengths).
