# Bookmarks

Search Bookmarks as a Ripcord extension: the bookmarks in `~/.config/ripcord/bookmarks.md`, one
`- [Title](URL) - Optional description` per line under `# Group` headings, read as the built-in
reads them. Return opens one in the browser; ⌘K copies its URL or title.

Written in sh and awk, so it starts in a few milliseconds and needs nothing installed. Editing,
moving and deleting bookmarks wait for the `form` and `run` actions
([Extensions](https://github.com/ripcordapp/ripcord/blob/main/docs/design/extensions.md)).

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/bookmarks
```
