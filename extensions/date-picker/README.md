# Date Picker

Pick days on a calendar and paste them as text, in your own format.

**Pick Date** opens a month. The arrow keys move a day or a week, ⌘← and ⌘→ a month, and the bar
at the bottom shows what Return would write:

- one day, as it opens on today: `2026/01/31(Sat)`;
- several, each marked with Space or a ⌘-click: `2026/01/29(Thu), 2026/01/31(Sat)`;
- a range, with ⇧ and the arrows or a ⇧-click: `2026/01/29(Thu)〜2026/01/31(Sat)`.

Return pastes it into the app you came from, and ⌘↵ copies it.

Its options:

- **Format**: how a day is written, one of five, or Custom with a pattern of your own in
  **Custom Format** (`y` year, `M` month, `d` day, `E` weekday).
- **Primary Action**: whether Return pastes or copies; ⌘↵ does the other.
- **Separator**: what goes between days picked one by one (`, ` as it comes).
- **Range Separator**: what goes between a range's two ends (`〜` as it comes), and
  **Spaces Around Range Separator** for a space on each side of it.

The calendar is Ripcord's own, opened by a `calendar` command, which needs Ripcord 0.8.0; an older
one doesn't list the command. Written in Swift, as it is asked each time the days picked change:
its source is in [`native/date-picker`](../../native/date-picker), and Ripcord fetches the
executable built from it when it installs the extension.

Install it from Ripcord's Store. To work on it, build the executable into this folder and link the
folder in, so Ripcord reads your copy:

```sh
swift build -c release --package-path ../../native/date-picker
cp "$(swift build -c release --package-path ../../native/date-picker --show-bin-path)/date-picker" bin/
ln -s "$PWD" ~/.config/ripcord/extensions/date-picker
```
