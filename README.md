<div align="center">
    <picture>
        <source media="(prefers-color-scheme: dark)" srcset="./assets/icon-dark.svg">
        <img src="./assets/icon.svg" alt="Ripcord extensions logo" width="128" height="128">
    </picture>
    <h1>Ripcord extensions</h1>
</div>

Extensions for [Ripcord](https://github.com/ripcordapp/ripcord), the macOS launcher, one folder
each under `extensions/`. Ripcord's Store lists them from `index.json` and installs one into
`~/.config/ripcord/extensions/<name>/`.

How to write one, and everything Ripcord runs today, is in [AGENTS.md](AGENTS.md): it's written
so an agent can make an extension from it alone. Ripcord's
[design doc](https://github.com/ripcordapp/ripcord/blob/main/docs/design/extensions.md) has the
reasons, and what's still to come.

## Making one with an agent

Clone this repository, open your coding agent in it, and ask, for example:

```text
Read AGENTS.md, then make an extension that <does what you want>. Add a test case, rebuild the
index, and make sure scripts/build-index.py --check and tests/run.sh pass.
```

Claude Code reads AGENTS.md through CLAUDE.md; Codex and others read AGENTS.md themselves. Then try
it in Ripcord, as AGENTS.md's last section says, and open a pull request.

## Adding or changing one

- Give it a folder in `extensions/`, named as its `ripcord.json` names it: lowercase letters,
  digits and hyphens. Everything in that folder is copied to the Mac it's installed on, so tests
  and notes go elsewhere.
- Run `scripts/build-index.py` to write `index.json` again; CI fails while it's out of date.
- Add a case to `tests/cases/<name>/`: its `command`, the `request.json` Ripcord sends, and the
  `expected` answer. `sh tests/run.sh` runs them all with macOS's own tools.
- An answer that differs each time, as Dummy Text's, is checked by a script the case's `command`
  names, which prints what has to hold (`tests/dummy-text-lengths.sh` prints lengths).
