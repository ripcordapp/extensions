# Cra

Cra's commands as a Ripcord extension, as Ripcord's built-in and Raycast's Arc extension have them:
Open New Window (with a Space to show), Open New Blank Window, Open New Incognito Window (with a URL
to open, or text to search) and Search History, the 5,000 pages visited last.

- The window commands drive Cra with AppleScript. Open New Blank Window presses File › Blank
  Window through Accessibility, so Ripcord needs to be allowed under System Settings › Privacy &
  Security › Accessibility.
- Search History reads Cra's history file read-only, or a copy of it while Cra holds it locked.

Written in sh, AppleScript, JavaScript for Automation and `sqlite3`, so it needs nothing installed.
`bin/` is the same in `extensions/arc` and `extensions/cra`; the first word after `bin/browser`
says which browser. Arc has its own extension.

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/cra
```

Its icon draws Tabler Icons' `browser` on a tile; see [LICENSE-tabler.txt](LICENSE-tabler.txt).
