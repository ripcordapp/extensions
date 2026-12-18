# Brightness Control

Changes the brightness of the display the cursor is on, or of the Mac's built-in display, with the
commands of Raycast's Brightness Control.

- **Brightness Up** and **Brightness Down** change it by 10%, or by the step size you set.
- **Set Brightness** takes a whole number from 0 to 100 in its field.
- **Max Brightness** sets it to 100%, and **Min Brightness** to 0%.

It needs [Lunar](https://lunar.fyi) in the Applications folder, and runs the command line inside
that app. Without Lunar, the commands say where to get it. The manifest doesn't name Lunar as its
`app`, as Ripcord would then draw Lunar's icon on the commands in place of this extension's.

Set, Max and Min Brightness turn Lunar's adaptive mode off for that display when it's on, as
Raycast's do, since Lunar would move the brightness again. They leave it off: turn it back on in
Lunar. Brightness Up and Brightness Down don't touch it.

Its options:

- **Display**: the display the commands change. **Under the Cursor**, as it comes, is the one the
  cursor is on. **Built-in Display** is the Mac's own, wherever the cursor is, so the commands run
  on an external display change the built-in one.
- **Step Size**: how many percent Brightness Up and Brightness Down change it by, 10 as it comes.
- **Show Display Name**: the message names the display, as `Built-in: 57%`. Off as it comes.

Where it differs from Raycast's:

- It doesn't install Lunar, which Raycast's does with Homebrew.
- After Set, Max and Min, Raycast's reads the brightness back and tries again when it isn't what was
  asked for. This doesn't: the message gives the brightness asked for, or what Lunar said when it
  failed.
- When Lunar doesn't turn its adaptive mode off, Raycast's goes on to the brightness. This stops
  there and says what Lunar said.
- Every command's message gives the new brightness alone. Raycast's Set Brightness can give the one
  before it too, and its Max and Min have messages of their own.
- Raycast's changes only the display the cursor is on.
- Its options are set once for all the commands, not for each.
- It has no Close Raycast option, as Ripcord's panel closes before these commands run.

Written in JavaScript for Automation, which every Mac has, so it needs nothing installed but
Lunar. Its `exec` permission is for Lunar.

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/brightness-control
```

Its icon is Raycast's Brightness Control extension's, by cali; see
[LICENSE-icon.txt](LICENSE-icon.txt).
