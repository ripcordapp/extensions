# Git Repos

Ripcord's Git Repositories as an extension, as the built-in had them.

- **Search Repositories**: the Git repositories under the folders you set. Return opens one in
  Finder or the app set for it, ⌘Return, ⌥Return, ⌃Return and ⇧Return each in the app set for
  them, and ⌘K has its remote's page (Open on GitHub), Show in Finder and Copy Path.
- **Clone Repo**: `git clone` a URL into one of those folders, the first when none is picked.
- **Remove Repo**: move a repository to the Trash, after asking. Return refuses while it holds
  changes not committed or commits not pushed; ⇧⌘D (Force Remove) doesn't. Worktrees and
  submodules aren't listed. Nothing is deleted: it can be put back from the Trash.

Its options are the folders to look in, how deep, and an app for each Return. It needs a Ripcord
with those: an older one shows Search Repositories without the path at the right, and Remove Repo
does nothing. A clone is stopped after ten minutes.

Written in sh, `find` and awk, so it lists a hundred repositories in about a tenth of a second and
needs nothing installed.

Install it from Ripcord's Store. To work on it, link this folder in instead, so Ripcord reads
your copy as you edit it:

```sh
ln -s "$PWD" ~/.config/ripcord/extensions/search-repositories
```

Its icon is Raycast's Git Repos extension's, by moored, showing the Git logo by Jason Long; see
[LICENSE-icon.txt](LICENSE-icon.txt).
