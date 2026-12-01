# Git Repos

Search Repositories as a Ripcord extension: the Git repositories under the folders you set, found
as Ripcord's built-in finds them. Return opens one in Finder or the app set for it, ⌘Return in a
second app, and ⌘K has its remote's page (Open on GitHub) and Copy Path.

Its options are the folders to look in (comma-separated, `~` allowed), how deep, and the app for
Return and for ⌘Return, by path (`/Applications/Visual Studio Code.app`). Naming an app needs a
Ripcord whose `open` action takes `app`; an older one opens the folder in Finder.

Written in sh, `find` and awk, so it lists a hundred repositories in about a tenth of a second and
needs nothing installed.

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/search-repositories
```

Its icon is Raycast's Git Repos extension's, by moored, showing the Git logo by Jason Long; see
[LICENSE-icon.txt](LICENSE-icon.txt).
