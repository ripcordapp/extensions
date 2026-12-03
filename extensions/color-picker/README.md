# Color Picker

Ripcord's Color Picker as an extension, as the built-in had it.

- **Pick Color**: macOS's loupe, over any screen. A click copies the color in the format set and
  keeps it; Esc leaves without one.
- **Color Wheel**: every hue in the panel, with the loupe to pick one from it.
- **Color History**: the colors picked, newest first, the favorites above them. Return copies one
  and ⌘Return pastes it; ⌘K has Copy as… with every format, Add to Favorites (⇧⌘F), Delete Color
  (⌃X) and Delete All Colors (⌃⇧X), which asks first and keeps the favorites.
- **Favorite Colors**: only the favorites.
- **Color Names**: CSS's 148 named colors. Type a hex (`#00ff00`) for the names nearest it. Return
  copies the name and ⌘Return its hex.
- **Convert Color**: a CSS color typed or pasted (`#FF6363`, `rgb(255 99 99)`, `tomato`,
  `color(display-p3 1 0 0)`) in every format, the one copied last first.

Its options are the format colors are copied in, and whether a pick names the nearest CSS color.
The colors are kept in `~/.config/ripcord/data/color-picker/colors.json` from 0.1.1. Those in
`~/Library/Application Support/Ripcord/colors.json`, where the built-in and 0.1.0 kept them, are
still there: that file is read until the first change, which writes them all to the new one, and
is left as it is.

Written in Swift, since the loupe is AppKit's: its source is in
[`native/color-picker`](../../native/color-picker), and Ripcord fetches the executable built from
it when it installs the extension. It needs a Ripcord that does; an older one says to update.

Install it from Ripcord's Store. To work on it, build the executable into this folder and link the
folder in, so Ripcord reads your copy:

```sh
swift build -c release --package-path ../../native/color-picker
cp "$(swift build -c release --package-path ../../native/color-picker --show-bin-path)/color-picker" bin/
ln -s "$PWD" ~/.config/ripcord/extensions/color-picker
```

Its icon is Raycast's Color Picker extension's, by thomas; see
[LICENSE-icon.txt](LICENSE-icon.txt).
