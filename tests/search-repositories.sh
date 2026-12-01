#!/bin/sh
# Search Repositories reads folders, so its case builds them first: repositories with SSH and https
# origins (credentials and a port to drop), one inside another, one too deep, one in a hidden folder
# and one in node_modules (neither found), a worktree whose .git is a file, and a second folder
# inside the first (its repository listed once). It prints the answer with that tree's path as ROOT.
cd "$(dirname "$0")/.." || exit 1
cat > /dev/null
root=$(mktemp -d) || exit 1
trap 'rm -rf "$root"' EXIT
repo() { mkdir -p "$root/$1/.git" && printf '%s' "$2" > "$root/$1/.git/config"; }
repo alpha '[core]
	bare = false
[remote "origin"]
	url = git@github.com:owner/alpha.git
	fetch = +refs/heads/*:refs/remotes/origin/*
'
repo beta '[remote "upstream"]
	url = https://example.com/other/beta.git
[remote "origin"]
	url = https://user:token@git.example.com:8443/team/beta.git
'
repo alpha/vendor/inner '[remote "origin"]
	url = git@github.com:owner/inner.git
'
repo deep/one/two/three '[remote "origin"]
	url = git@github.com:owner/three.git
'
repo deep/one/gamma ''
repo .hidden/secret ''
repo node_modules/pkg ''
mkdir -p "$root/alpha/.git/worktrees/wt" "$root/wt"
printf 'gitdir: ../alpha/.git/worktrees/wt\n' > "$root/wt/.git"
printf '../..\n' > "$root/alpha/.git/worktrees/wt/commondir"
printf '{"apiVersion":1,"command":"search","query":"","arguments":{},"preferences":{"folders":"%s, %s/deep, %s/missing","depth":"3","open-with":"","open-with-alternate":"/Applications/Visual Studio Code.app"},"action":null}\n' \
  "$root" "$root" "$root" |
  extensions/search-repositories/bin/search-repositories | sed "s|$(cd -P "$root" && pwd)|ROOT|g; s|$root|ROOT|g"
