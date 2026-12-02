# Clean Keyboard

Raycast's Clean Keyboard as a Ripcord extension: every key press is swallowed for a while, so the
keyboard can be wiped.

**Lock Keyboard** lists the times: 15 or 30 seconds, 1, 2 or 5 minutes, 1 hour, 24 hours, or
Forever. Return on one locks the keyboard, and the list shows the seconds left in its place. It
unlocks at the time, or early with ⌃U. Leaving the list or hiding the panel unlocks it too, so the
keyboard is never off with nothing on screen saying so.

Its options:

- **Default Duration**: lock at once for that time as the command opens, rather than choosing one
  (Always Ask, as it comes).
- **Lock Function Row Keys**: the function row's keys too, media and brightness keys among them
  (on at first).
- **Lock Mouse Clicks**: clicks and drags too, while scrolling still works. Only ⌃U or the time
  running out unlocks it then.

It refuses to lock while another app has secure input on, as a password field has, since macOS
would let keys through. It needs Ripcord allowed under System Settings › Privacy & Security ›
Accessibility.

Written in Swift, since swallowing keys takes an event tap: its source is in
[`native/clean-keyboard`](../../native/clean-keyboard), and Ripcord fetches the executable built
from it when it installs the extension. It runs as Ripcord's own child for as long as the keyboard
is locked, answering a line a second, which needs Ripcord 0.7.0; an older one lists the times and
says to update.

Install it from Ripcord's Store. To work on it, build the executable into this folder and link the
folder in, so Ripcord reads your copy:

```sh
swift build -c release --package-path ../../native/clean-keyboard
cp "$(swift build -c release --package-path ../../native/clean-keyboard --show-bin-path)/clean-keyboard" bin/
ln -s "$PWD" ~/.config/ripcord/extensions/clean-keyboard
```

Its icon is that of Raycast's Clean Keyboard, by ike-gg, under the MIT License in
[LICENSE-icon.txt](LICENSE-icon.txt).
