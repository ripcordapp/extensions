# Bookmarks

Bookmarks as a Ripcord extension: the bookmarks in `~/.config/ripcord/data/bookmarks/bookmarks.md`,
one `- [Title](URL) - Optional description` per line under `# Group` headings, read and changed as
the built-in reads and changes them.

The file was `~/.config/ripcord/bookmarks.md` before 0.1.5. One that's there is still the one read
and changed, for as long as there's none at the new place; nothing is moved. To move it yourself,
`mkdir -p ~/.config/ripcord/data/bookmarks && mv ~/.config/ripcord/bookmarks.md ~/.config/ripcord/data/bookmarks/`.
A file set under Settings › Extensions › Bookmarks is used as it's set.

- **Search Bookmarks** lists them under their headings. Return opens one in the browser; ⌘K has
  Copy URL (⌘C), Copy Title (⇧⌘C), Edit Bookmark (⌘E), Move to Group… (⌘M), Delete Bookmark (⌃X,
  after a question) and Show Bookmarks File's Folder in Finder (⇧⌘O).
- **Add Bookmark** is a form: Title, URL, Description and Group. With Safari, Chrome, Arc or Cra
  in front, Title and URL start from its tab.

A change rewrites only the lines it touches: the file's line endings, a missing final newline,
front matter, prose and the lines indented under a bookmark stay as written. The file, and its
folder, are made by the first bookmark. A line or a group that changed after the list or the form
was opened is left alone, with a message to open it again.

Where it differs from the built-in:

- Move to Group… opens a form with the groups to choose from, where the built-in has a submenu.
- New Group is a field that's always in the form, where the built-in shows it for the choice
  “New Group…”: a name typed there goes before the Group chosen.
- The last action opens the bookmarks file's folder, where the built-in selects the file in Finder.
- Delete Bookmark asks first.
- Add Bookmark closes the panel once saved, where the built-in shows the list.

The forms and the actions that change the file need a Ripcord that draws an extension's forms;
an older one lists the bookmarks, to open and copy.

Written in sh and awk, with AppleScript for the browser's tab, so it starts in a few milliseconds
and needs nothing installed. Its `exec` permission is for that tab: `lsappinfo` names the app in
front and `osascript` asks the browser, which macOS allows Ripcord once per browser (Automation).
Until it's allowed, or with another app in front, the form starts empty.

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/bookmarks
```
