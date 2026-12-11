# Google Chrome

Google Chrome's commands as a Ripcord extension: Open New Window, Open New Incognito Window (with a
URL to open, or text to search) and Search History, the 5,000 pages visited last.

- The window commands drive Chrome with AppleScript; macOS asks once whether Ripcord may control
  Google Chrome.
- Search History reads the Default profile's history file read-only, or a copy of it while Chrome
  holds it locked.

Written in sh, AppleScript and `sqlite3`, so it needs nothing installed. `bin/browser` is the same
file as in `extensions/arc` and `extensions/cra`; the first word after it says which browser.

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/chrome
```

Its icon, shown when Chrome isn't installed, draws Tabler Icons' `browser` on a tile; see
[LICENSE-tabler.txt](LICENSE-tabler.txt). With Chrome installed, Ripcord shows Chrome's own icon.
