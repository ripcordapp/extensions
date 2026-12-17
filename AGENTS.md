# Writing a Ripcord extension

This file is for whoever writes an extension here, an agent or a person. It holds everything
Ripcord runs today, so an agent can make one from it alone. Ripcord's
[design doc](https://github.com/ripcordapp/ripcord/blob/main/docs/design/extensions.md) also
describes modes and actions that are still to come; this file lists only what works now.

## What an extension is

A folder, `extensions/<name>/`, which the Store copies whole to `~/.config/ripcord/extensions/<name>/`:

```
extensions/<name>/
  ripcord.json     the manifest
  bin/<name>       the executable its commands run
  icon.png         128 × 128
  README.md        what it does, and where its icon came from
```

- `<name>` is lowercase letters, digits and hyphens, and the folder has the name its manifest gives.
- Everything in the folder reaches the user's Mac, so tests and notes go elsewhere (`tests/`).
- Start from the extension that's closest to yours (see the table at the end).

## ripcord.json

A `run` command with fields:

```json
{
  "apiVersion": 1,
  "name": "dummy-text",
  "title": "Lorem Ipsum JP",
  "description": "Paste Japanese or English filler text of an exact length into the app you were in.",
  "version": "0.1.0",
  "author": "meltin",
  "icon": "icon.png",
  "permissions": [],
  "commands": [
    { "name": "generate", "title": "Generate Dummy Text",
      "description": "As many characters as the field says, in the language chosen.",
      "mode": "run", "run": "bin/dummy-text",
      "arguments": [
        { "name": "length", "type": "text", "placeholder": "Number of characters", "optional": true },
        { "name": "language", "type": "dropdown", "placeholder": "Language", "optional": true,
          "data": [{ "title": "Japanese", "value": "ja" }, { "title": "English", "value": "en" }] }
      ] }
  ]
}
```

A `list` command with an option:

```json
{
  "apiVersion": 1,
  "name": "bookmarks",
  "title": "Bookmarks",
  "description": "Search the bookmarks kept in a Markdown file, as links under # headings.",
  "version": "0.1.0",
  "author": "meltin",
  "icon": "icon.png",
  "permissions": ["files:~/.config/ripcord/data/bookmarks/bookmarks.md"],
  "preferences": [
    { "name": "file", "type": "file", "title": "Bookmarks File",
      "description": "One “- [Title](URL)” per line under “# Group” headings.",
      "default": "~/.config/ripcord/data/bookmarks/bookmarks.md" }
  ],
  "commands": [
    { "name": "search", "title": "Search Bookmarks", "keyword": "book",
      "description": "Find a bookmark by its title, address or description.",
      "mode": "list", "run": "bin/bookmarks" }
  ]
}
```

- Required: `apiVersion` (1), `name`, `title`, `commands`, and in each command `name`, `title`,
  `mode` and `run`. Give the rest too, as the examples do: the Store and Settings show them.
- `version` starts at `0.1.0`. Raise it with each change, so the Store offers it as an update.
- `author` is the GitHub username of whoever wrote it. `Ripcord` is kept for the extensions
  Ripcord's own maintainers keep: the Store shows those as "Official".
- `mode` is `list`, `run`, `form`, `calendar` (Ripcord 0.8.0) or `background` (0.9.0). A command
  of another mode is left out, as a `calendar` or `background` one is by an older Ripcord.
- `run` is the executable, relative to the folder, and its arguments, split at spaces.
- `app` is optional, beside `icon`: the bundle identifier of the app the extension is for
  (`"app": "com.google.Chrome"` for Chrome's commands). Ripcord's onboarding offers such an
  extension only on a Mac with that app; the Store lists it for everyone. Its commands stay out
  of the root search on a Mac without the app.
- `categories` is optional: the Store's filter lists the extension under each. Use Raycast's
  names: Applications, Communication, Data, Design Tools, Developer Tools, Documentation, Finance,
  Fun, Media, News, Productivity, Security, System, Web, Other.
- `keyword` is optional: a short word that finds the command in the root search.
- `timeout` is optional: seconds the command may take to answer, up to 10; 2 when left out. Ask
  for more only when it must wait on something slow, as Cra's window commands wait for Cra to start.
  A `run` command, which shows nothing that waits on it, may ask for up to 600 (Git Repos' Clone
  Repo), and say what it's doing meanwhile with `"running": "Cloning…"`; an older Ripcord stops it
  at 10. Ripcord stops only your executable: end what it started yourself, with a `trap`.
- `arguments` are fields beside the search bar: `text`, `password` or `dropdown` (with `data`).
  - A field sends what it shows, so one left alone sends `""`. A dropdown left alone also sends
    `""`, so pick your default yourself.
  - A required field (`optional` left out) that's empty is asked for before the command runs.
  - A dropdown with `"preference": "folders"` in place of `data` lists that `folders` option's
    folders as they're set, its value a full path. An older Ripcord shows it empty, so fall back.
- `preferences` are optional: the extension's Options in Settings › Extensions. Their `type` is
  `text` or `file`, both a text field, or `app`, a dropdown of the installed apps whose value is
  the app's path, or `dropdown`, one of its `data` (`title` and `value`, as an argument's); an
  older Ripcord draws both as a text field. `folders` is a list of folders with Add Folder…, its
  value their paths, comma-separated, and `number` a stepper from `min` to `max`; an older Ripcord
  draws these as text fields too. `checkbox` is a switch, sent as `"true"` or `"false"`; give
  it a `default`, and read a missing key as false, as an older Ripcord draws a text field and
  sends nothing until it's typed in. Each command gets them as set there, or at their
  `default`, with `~` expanded.

## Running a command

Ripcord starts the executable with the extension's folder as its working folder, and writes one
line of JSON, its keys sorted, to its stdin:

```json
{"apiVersion":1,"arguments":{"language":"","length":"40"},"command":"generate","preferences":{},"query":""}
```

- A command that needs nothing from the request may leave stdin unread.
- PATH is the user's login shell's. `RIPCORD_EXTENSION` holds the extension's name.
  `RIPCORD_DATA` (Ripcord 0.9.0) holds the folder for what it keeps (see Where data goes).
- While a `background` command of the extension is on, every request to its other commands says
  so: `"running": {"caffeinate": {"endsAt": "2026-12-03T10:00:00Z", "arguments": {…}}}`, by
  command name, with the arguments it was started with and, when its status gave one, when it
  ends. The key is left out with none on.
- It has **2 seconds** to answer on stdout, or the command's `timeout`. Later, Ripcord stops it
  and shows "It didn't answer in time".
- Exit with a non-zero status to fail. Ripcord shows the last line written to stderr.

### A `list` command

Answer the rows. Ripcord filters them as the user types, by title, subtitle and keywords, so
answer them all and ignore `query`.

```json
{ "sections": [
  { "title": "Work", "items": [
    { "id": "gh", "title": "GitHub", "subtitle": "github.com", "keywords": ["code"], "tags": ["dev"],
      "actions": [
        { "title": "Open in Browser", "type": "open", "target": "https://github.com" },
        { "title": "Open in Visual Studio Code", "type": "open", "target": "~/dev/ripcord",
          "app": "/Applications/Visual Studio Code.app" },
        { "title": "Copy URL", "type": "copy", "text": "https://github.com" }
      ] }
  ] }
] }
```

- An item needs `id` (unique in the answer; it keeps the selection) and `title`. `subtitle`,
  `keywords` and `tags` (small pills at the row's end) are optional.
- A section's `title` is optional; without one it takes the extension's title. `"title": ""` gives it no
  heading at all, as rows above a file's first heading have none.
- An item's `"icon": {"dot": "blue"}` draws a filled dot in that color in place of the extension's
  icon: blue, green, yellow, orange, red, purple, pink or gray. Use it to mark a row's kind, as
  `extensions/http-status-codes` marks each code's class.
  `"icon": {"color": "#FF8800"}` draws a swatch of any color there (six hex digits, the `#`
  optional), as `extensions/color-picker` shows a color; it wins over `dot`. An older Ripcord
  ignores it and draws the `dot` if there's one.
- An item's `"icon": {"name": "clock"}` draws that glyph on a gray tile, as a built-in row's: a name
  from the icons an action's `icon` takes, with `stopwatch`, `hourglass` and `infinity` besides. A
  `color` or a `dot` beside it is what's drawn, and a name Ripcord doesn't have, or a Ripcord before 0.7.0, leaves
  the extension's icon. `extensions/clean-keyboard` tells its durations' units apart with it.
- An item's `"icon": {"link": "https://example.com/page"}` draws that page's site's favicon once
  Ripcord has fetched it, over the rest of the icon, as `extensions/bookmarks` does. A Ripcord
  before 0.9.3, or one with Show Visual Information for Links off, draws the rest. Only for rows
  someone put there: a list of visited pages would have Ripcord call on every site in it.
- `open` takes any URL with a scheme (`https:`, `mailto:`, `x-apple.systempreferences:` …) or a
  path (`/…` or `~/…`). With `app`, an app's path, it opens there.
- `copy` copies `text`. `reveal` selects the file or folder at `target`, a path, in Finder.
- `paste` puts `text` into the app the user was in. `menu` opens its own `actions` where the
  row's were (`{"title": "Copy as…", "type": "menu", "actions": […]}`), each with only the
  `shortcut` it gives; a `menu` inside one is left out. An older Ripcord leaves both types out and
  the actions after them move up, so put a `copy`, `open` or `run` first.
- A `run` action can answer `{"copy": "text"}`: the text goes on the clipboard and the panel
  closes, as after a `copy` action, with your `hud` if you give one. An older Ripcord ignores it
  and stays on the list.
- An action of type `run` calls your executable again, with `"action"` (the name you gave it) and
  `"data"` (any JSON you gave it) in the request; a plain request has neither key. Answer the new
  list (`sections`), a `hud` line, both, a `form`, or nothing: with no list, Ripcord asks for the
  list again. `"style": "destructive"` draws it red; `"confirm": "Delete “X”?"` asks first.
  Identify a row by something you can check again (`extensions/bookmarks` hands back the line's
  number and text, and refuses when the file no longer matches), since the list may be old.
- A `run` action can also answer `{"confirm": {"title": "Remove “x”?", "message": "…", "action":
  {…}}}`: a question asked once you've looked, whose yes runs that `run` action, its title the
  button's (see Git Repos' Remove Repo, which checks for unsaved work first). An older Ripcord
  asks nothing and runs nothing. Check again in the action it runs: its `data` came back from
  Ripcord, so `extensions/search-repositories` only trashes a repository under the folders set.
- An item's `"accessory"` is text at the row's right end, cut at its head when long, as a
  repository's path; a row is found by what it holds. From Ripcord 0.9.3 a `"subtitle"` beside
  it stays after the title (before, it wasn't shown), and a section's `"subtitle"` is drawn
  after its title, as `extensions/bookmarks` counts a group's bookmarks. An action's `"shortcut"` of Return takes
  any modifier (`opt+return`). Ripcord ends every row's menu with Configure Command….
- A `run` action can also answer `{"menu": {"title": "Move to Group", "actions": […]}}`: those
  actions take the ⌘K menu's place, as a submenu does. Read what they're made from as it's asked
  for, not into every row (see `extensions/bookmarks`' Move to Group…).
- An action's `"icon"` names its icon in the menu (`pencil`, `link`, `safari`, `folder`, `trash`,
  `number`, `arrow.turn.up.right` … the names in Ripcord's `Tabler.swift`); without one, or with a
  name Ripcord doesn't have, it gets its type's. `"section": true` draws a line above it.
- Beside `sections`, a list can give its own words: `"placeholder"` for the search field,
  `"empty"` for a list with no rows and `"noMatch"` for one where nothing matches, `{query}` in it
  standing for what's typed. `"match": "contains"` keeps the rows that hold what's typed, in your
  order, rather than matching fuzzily with the best first: use it for a list read in a file's
  order. `"emptyTitle"` is the heading over `empty`, "No Results" without it; a list you answer
  with no rows shows both whatever is typed.
- A command with `"live": true` in the manifest searches by itself: while its list is open it is
  run again each time what's typed changes, with that as `query`, and its rows are shown as
  answered, with no filtering or ordering of Ripcord's (`match` does nothing). It runs once per
  key, so answer in a few hundredths of a second. An older Ripcord asks once with `""` and
  filters the rows itself, so answer something sensible for `""`.
- A `list` command asked for its list, and a row's `run` action, may **answer more than once**
  while it runs (Ripcord 0.7.0), as Clean Keyboard counts down in its list: each answer a whole
  JSON object on a line of its own, flushed, each shown in the place of the one before. The
  timeout counts only until the first. From then on Ripcord stops the command with SIGTERM when
  the list is left, the panel hides or Ripcord quits, so `exec` what a wrapper starts, and end
  when your parent goes. Its request then holds `"lines": true`: an older Ripcord sends none,
  waits for the exit and reads one answer, so answer once without it. A command that fails
  after it showed answers has its list left.
- An action of type `background` starts a `background` command of the same extension and closes
  the panel: `{"type": "background", "title": "Caffeinate While Running", "command":
  "caffeinate", "arguments": {"pid": "4242"}}`, as Coffee's Caffeinate While lists the running
  apps. A `run` action that answers `background` leaves the list open instead.
- No other action type runs yet. A row whose actions all have other types is left out.
- A **calendar** command opens Ripcord's own month, where days are picked one by one or as a
  range; it has no query. It's asked as the calendar opens and each time the days picked change,
  with `"dates"`: `{"days": ["2026-01-29", "2026-01-31"]}`, earliest first, or
  `{"from": "2026-01-29", "to": "2026-01-31"}` for a range, each day `yyyy-MM-dd` as the user's
  calendar has it. Answer a list: its first item's `title` shows in the bar at the bottom, and its
  actions are Return's, ⌘↵'s and ⌘K's (`paste`, `copy`, `open`, `reveal`; not `run`). Return waits
  for the answer to the days as picked, so be quick: you're asked on every change.
  `extensions/date-picker` is one.
- A **form** is what a `form` command answers, or a `run` action:
  `{"form": {"submit": "Save", "data": {…}, "fields": [{"name": "title", "type": "text", "title":
  "Title", "placeholder": "…", "value": "…"}, {"type": "separator"}, …]}}`. Field types are
  `text`, `textarea`, `dropdown` (with `options` of `title` and `value`) and `checkbox` (`"true"`
  or `"false"`, with a `label`). ⌘Return runs you again with `"action": "submit"`, the values
  as `arguments` and the form's `data`. Answer `{"errors": {"title": "Enter a title."}}` to keep
  the form with a line under a field, a `hud`, a list, or nothing; or a `form` again, with a `hud`
  saying why, when what the form was made from changed meanwhile: it takes the open one's place, so
  fill it with the `arguments` you were sent. A field's `"when": {"group": "new"}` shows it only
  while the field `group` holds `new`; an option's `"section": true` draws a line above it. A
  `form` command's unfinished form is kept as a draft and listed under Drafts: you're then asked
  for the form with what it held as `arguments`, and fill it from them. Write files through a temporary
  file beside them and `mv`, and write nothing when you answer errors (see `extensions/bookmarks`).
- An action may give a `shortcut`, as `"cmd+shift+c"` (modifiers `ctrl`, `opt`, `shift`, `cmd`,
  then one key; ⌘ or ⌃ must be among them). It shows in the ⌘K menu and runs from the list. The
  first action is always Return's; the second is ⌘Return's unless it gives its own. Use the keys
  Raycast's command of the same kind uses (Copy URL ⇧⌘C, Copy Title ⌥⌘C in a browser's history).
- While something is typed, Ripcord keeps the rows whose title, subtitle or keywords match and
  puts the best match first; answer the rows in the order to show with nothing typed.
- The first action is Return and the second ⌘Return. The rest are in ⌘K, without keys.
- Action titles are shown as given. Name what happens: "Open in Browser", "Copy URL".

### A `run` command

The panel closes before it runs. Answer one of these:

- nothing;
- `{"hud": "Copied"}`, a line shown over the screen;
- `{"paste": "text"}`, pasted into the app the user was in (the clipboard is put back after);
- `{"copy": "text"}`, put on the clipboard;
- a `hud` with either.

Beside a `hud`, here or in a `run` action's answer, `"color": "#FF8800"` leads the line with a
swatch of that color. An older Ripcord ignores it.

Its manifest may name what Return does (`"action": "Paste Dummy Text"`, shown in the footer and
⌘K) and a second way on ⌘Return (`"alternate": "Copy Dummy Text"`), which runs it with
`"action": "alternate"` in the request. An older Ripcord shows neither.

A `run` command may name a picture in the extension's folder (`"image": "wheel.png"`): the panel
stays and shows it, centered, while the command runs, and closes when it answers, as
`extensions/color-picker` keeps its wheel in the panel to pick from with the loupe. Its pixels are
taken as 2x, so one 600 across is drawn 300 wide. Set `timeout` too: the default 2 seconds would
end the command under the picture. Leaving the screen first stops the command with SIGTERM and
drops what it still answers; a command that gives up by itself exits 0 with no output, which
closes the panel and shows nothing. An older Ripcord ignores `image` and runs it with the panel
closed.

Its answer, or a `run` action's, may also ask for a `background` command of the same extension
by name: `{"background": {"stop": "caffeinate"}}`, or `{"background": {"start": "caffeinate",
"arguments": {"time": "1h 30m"}}}`, whose arguments needn't be fields the manifest declares, all
of them strings. With a `hud` beside it, only that line is shown; without one a stop says
"Stopped" and the command's title, and a start says what the process's first line does. Check
what's typed before answering a start, as it takes the place of the one that's on.

### A `background` command

It keeps something going after the panel has closed, as Coffee keeps the Mac awake (Ripcord
0.9.0):

```json
{ "name": "lid-awake", "title": "Lid Awake", "mode": "background",
  "run": "bin/lid-awake", "cleanup": "bin/lid-awake cleanup",
  "arguments": [{ "name": "time", "type": "text", "placeholder": "Time (e.g. 2h)", "optional": true }] }
```

- Ripcord starts its process and owns it: one per command, and starting it again takes the
  place of the one that's on, once that has ended and cleaned up. It's listed in the root search
  with its fields, as any command.
- The request is a `run` command's, and stdin then closes. There's no time limit.
- The process says what it's doing in lines on stdout, each a whole JSON object, flushed:
  `{"status": {"title": "Coffee Is On", "endsAt": "2026-12-03T10:00:00Z", "icon": {"name":
  "coffee"}}, "hud": "Caffeinate is on"}`. While it runs, Ripcord pins the status as a row in the
  root search's Active section, whose Return stops it, and shows it in the menu bar. The row's
  second line is `subtitle`, or the time left until `endsAt`, counted down by Ripcord, or the
  extension's title. `icon` is a name as an item's; `hud` is a line over the screen.
- `endsAt` is UTC, as above, and only shown: the process itself ends at that time. Keep time by
  the clock, not by adding up waits, which stop while the Mac sleeps.
- The process ending is the command going off. Ripcord stops it with SIGTERM: from its row or
  the menu bar, on a `stop`, when Ripcord quits, and when the extension is turned off, updated
  or removed. So `exec` the program that does the work, or `trap` TERM and put things back. sh
  runs a trap only once the command it waits on has ended: wait with `sleep 30 & wait $!`, which
  a signal ends. A non-zero exit shows the last line written to stderr.
- A command that was on when Ripcord quit, or went without quitting, is started again at the
  next launch, with `"resume": {"endsAt": "…"}` in its request: when its status last said it
  ends, or `{}` when it gave no end. Go on with what's left of the time rather than starting
  over, and say no `hud`.
- `cleanup` is optional: an executable and its arguments, as `run`. It gets the command's
  request, has 5 seconds, and runs after the process has ended for any reason, at launch after
  Ripcord went without quitting, and before the extension is turned off, updated or removed.
  Put back there what mustn't be left behind even when the process was killed outright, as Lid
  Awake lets the Mac sleep again.
- `"launch": "start-on-launch"` names a `checkbox` option of the extension: while it's on,
  Ripcord starts the command as it starts itself, with no arguments (`"arguments": {}`).
- A field left empty arrives as `""`; read both as unset.
- Other commands of the extension turn it on and off through `background` in their answers,
  above, and tell whether it's on from `running` in their requests (Coffee's Toggle Caffeinate
  and Caffeinate Status). Its own request leaves its own name out of `running`.

## Writing the executable

- Use only what every Mac has: `sh`, `sed`, `awk`, `find`, the tools in `/usr/bin`, and
  JavaScript for Automation (`#!/usr/bin/osascript -l JavaScript`). Don't use Python, Node or
  Homebrew in an extension; a Mac without the developer tools has none of them. (This
  repository's own scripts use Python; they run only here and in CI.)
- A compiled executable is for what none of those can do, as `extensions/color-picker` shows
  macOS's loupe, and only for the extensions kept here. Its source is a Swift package in
  `native/<name>`, tested by CI; nothing built is committed. Pushing a `<name>-<version>` tag
  builds it for Apple silicon and Intel and releases it. The manifest then names that file,
  `"binary": {"path": "bin/<name>", "url": "<the release file's URL>", "sha256": "<its
  SHA-256>"}`, and declares `native`: Ripcord fetches it when installing and refuses one whose
  SHA-256 differs. Run it through a `sh` wrapper that says to update Ripcord when the file isn't
  there, as an older Ripcord doesn't fetch it (see `extensions/color-picker/bin/run`).
- `/bin/sh` on a Mac is bash 3.2. Run your script as Ripcord does, by its path
  (`./extensions/<name>/bin/<name>`), not with `sh`, which may be a newer shell of yours. bash 3.2
  misreads a here-document inside `$( … )` when its text holds an apostrophe or a parenthesis, and
  quietly does nothing: keep AppleScript or JavaScript in their own files beside the script (see
  `extensions/cra/bin`).
- Write `${name}` rather than `$name` right before a non-ASCII character: in a UTF-8 locale bash 3.2
  reads `$name”` as one variable's name, and prints nothing for it.
- AppleScript that uses an app's own terms (`window`, `space` …) compiles only with the app named
  in its source: write the bundle identifier in, and pass what the user typed as arguments
  (`osascript - "$text"`, read with `on run argv`), never inside the source.
- To call a C function from JavaScript for Automation, such as Accessibility's, bind it with its
  types first: `ObjC.bindFunction('AXUIElementCopyAttributeValue', ['int', ['id', 'id', 'id*']])`
  (see `extensions/cra/bin/blank-window.js`).
- Ripcord's own macOS permissions (Accessibility, Automation) cover what its extensions run.
- macOS's `awk` counts bytes, not characters. To count Japanese text, use JavaScript for
  Automation (see `extensions/dummy-text`).
- Read the request:
  - in sh, a flat string value can be read with `sed`, as `extensions/cleanshot` reads its field;
  - anything more needs JavaScript for Automation and `JSON.parse`.
- Escape every value you write as JSON: `\`, `"`, tabs and newlines. `extensions/bookmarks` and
  `extensions/search-repositories` each have an awk `json()` function to copy.
- A list must answer in well under 2 seconds on a real Mac. Walk folders with `find`, not a loop
  per folder (see `extensions/search-repositories`).
- Don't rely on the working folder in a way the tests can't see: `tests/run.sh` runs from the
  repository's root.
- Make the executable executable: `chmod 755 bin/<name>`.

### Where data goes

What an extension keeps (a history, a file the user edits) goes in
`~/.config/ripcord/data/<name>/`, never in the extension's own folder, which is replaced on every
update. Ripcord 0.9.0 makes that folder before each run and names it in `RIPCORD_DATA`; an older
Ripcord sets nothing, so fall back to the path and make the folder yourself. A file the user may
point elsewhere is a `file` option whose default is in that folder, as `extensions/bookmarks` has
it; declare it under `files:`.

## Permissions

Declare what the extension does. They are shown before it's installed. Ripcord doesn't enforce
them, so be honest and complete.

| Permission | Declare it when |
| --- | --- |
| `exec` | it starts a program that acts outside the extension: `open`, `osascript` driving an app, `pbcopy` |
| `network` | it talks to the internet |
| `files:<path>` | it reads or writes that file or folder; one for each default an option names |
| `clipboard` | it runs `ripcord clipboard` |
| `native` | it has a compiled executable, built from `native/<name>` (see below) |
| `background` | it has a `background` command |
| `privileged:<command line>` | it runs exactly that line as root with `sudo -n`, as `privileged:/usr/bin/pmset -a disablesleep 1` |

- `privileged:` is only for the extensions whose `author` is `Ripcord`. Its line is an absolute
  path and its arguments, of letters, digits and `/._-`. Settings › Extensions then offers
  Allow…, which asks for the administrator password once and installs a sudoers rule for exactly
  the lines declared, and Remove…. Check `sudo -n -l <the line>` before relying on it, and say
  where to allow it when it fails (see `extensions/lid-awake`).

- Reading its own input with `sed`, `awk` or `find` isn't `exec`.
- Opening, copying and pasting through Ripcord's actions and answers need no permission.

## Icon

- `icon.png` is 128 × 128 pixels, with a transparent background around the shape, as the others.
- Make it with what macOS has: draw it in JavaScript for Automation with AppKit, into an
  `NSBitmapImageRep` of 128 × 128 (not `NSImage.lockFocus`, which doubles on a Retina screen), made
  current with `NSGraphicsContext.setCurrentContext(…)`. Assigning `currentContext` does nothing.
- Then look at the PNG. A blank image still passes a size check.
- Don't redraw Apple's artwork or use SF Symbols. [Tabler Icons](https://tabler.io/icons) (MIT) are
  fine, credited as below.

## README.md

Follow the others:

1. a title and what it does, in a paragraph;
2. what it's written in, and that it needs nothing installed;
3. the install section (from the Store, or `ln -s` to work on it);
4. where its icon and anything else from elsewhere came from.

If something comes from someone else's work, put its license beside it as `LICENSE-<what>.txt` and
name the author in the README (see `extensions/dummy-text`). An icon you drew for it needs no
license file; say so in the README.

## Tests

Each case is a folder, `tests/cases/<case>/`, holding:

- `command`: the executable and its arguments, from the repository's root;
- `request.json`: what Ripcord writes on its stdin, with `$CASE` standing for the case's folder;
- `expected`: its answer, byte for byte, trailing newline included;
- any files the request names through `$CASE` (see `tests/cases/bookmarks/`).

`sh tests/run.sh` runs them all:

- PATH is only `tests/bin:/usr/bin:/bin`, not a login shell's.
- stderr is part of the answer, so a warning breaks the comparison.
- `tests/bin` stands in for what a test mustn't really do: `open` prints what it would open,
  `osascript` prints the app and arguments an AppleScript would get (JavaScript for Automation still
  runs), and `mdfind` answers one fixed app path. Add one there rather than driving a real app.
- A `list` answer's actions are only compared, never run.

Make `expected` by running the case as `run.sh` does, then read it:

```sh
sed "s|\$CASE|$PWD/tests/cases/<case>|g" tests/cases/<case>/request.json |
  PATH="$PWD/tests/bin:/usr/bin:/bin" extensions/<name>/bin/<name> > tests/cases/<case>/expected 2>&1
```

When the answer can't be byte-exact, make `command` a script under `tests/` that prints what has
to hold:

- random output: `tests/dummy-text-lengths.sh` prints lengths;
- a folder tree, which git can't keep (git won't keep a `.git` folder):
  `tests/search-repositories.sh` builds one in a temporary folder, and
  `tests/search-repositories-actions.sh` real repositories with git, with no network;
- something that mustn't happen in a test: `tests/bin/osascript` prints the folder a script would
  move to the Trash;
- a command that changes the Mac it runs on, as Coffee, Sleep Timer and Lid Awake run
  `caffeinate`, `pmset` and `sudo`: take each such program from a variable
  (`${RIPCORD_PMSET:-/usr/bin/pmset}`), as an absolute path isn't found on PATH, and run the
  script only through a test that sets them. `tests/background.sh` makes the stand-ins, with a
  clock that only its `sleep` moves, and prints what each was run with. Never run such a script
  by hand, by the line above or as "Try the executable alone" below.

## Before opening a pull request

1. `python3 scripts/build-index.py` writes `index.json` again, and
   `python3 scripts/build-index.py --check` passes. CI runs the check.
2. `sh tests/run.sh` passes.
3. Try the executable alone: `echo '{"arguments":{},"preferences":{}}' | extensions/<name>/bin/<name>`.
4. Try it in Ripcord, if it's running on this Mac. Link the folder in, so Ripcord reads your copy
   as you edit it:

   ```sh
   mkdir -p ~/.config/ripcord/extensions
   ln -s "$PWD/extensions/<name>" ~/.config/ripcord/extensions/<name>
   ```

   Or copy it in, as the Store would: `ripcord ext install extensions/<name>`.

## The extensions here, as examples

| Extension | Shows how to |
| --- | --- |
| `bookmarks` | read a file named by an option, and answer a `list` with sections, in sh and awk |
| `cleanshot` | answer nothing from many `run` commands, opening a URL scheme, with dropdown fields |
| `dummy-text` | `paste` from a `run` command, counting characters in JavaScript for Automation |
| `search-repositories` | walk folders fast, `open` in a chosen app, and test against a built tree |
| `http-status-codes` | answer a fixed list from data in the script, with sections and a colored dot per row |
| `coffee` | `exec` a program from a `background` command, start and stop it from `run` commands and a list's rows, and answer from `running` |
| `sleep-timer` | wait by the clock in a `background` command, and go on with the time left after a relaunch |
| `lid-awake` | put things back with a `trap` and `cleanup`, and run a `privileged:` line |
| `arc`, `cra`, `chrome` | drive an app with AppleScript and Accessibility, ask for more time, read a SQLite file with `sqlite3`'s JSON, and share one script between three extensions |
| `brightness-control` | run an app's own command line from JavaScript for Automation, read the JSON it prints, and fail with one plain line |
