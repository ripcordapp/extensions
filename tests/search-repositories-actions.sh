#!/bin/sh
# Clone Repo and Remove Repo act on folders, so their case builds them first, with git itself and
# no network: a bare repository to clone from, a clone of it left clean, one with a file not
# committed, one with a commit not pushed, and a worktree (not listed to remove). It prints each
# answer, with that tree's path as ROOT. tests/bin/osascript prints what would go to the Trash.
cd "$(dirname "$0")/.." || exit 1
cat > /dev/null
root=$(mktemp -d) || exit 1
trap 'rm -rf "$root"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
{
  git init -q --bare "$root/origin.git"
  mkdir "$root/code"
  git clone -q "$root/origin.git" "$root/code/clean"
  git -C "$root/code/clean" commit -q --allow-empty -m first
  git -C "$root/code/clean" push -q origin HEAD
  git clone -q "$root/origin.git" "$root/code/dirty"
  touch "$root/code/dirty/new"
  git clone -q "$root/origin.git" "$root/code/ahead"
  git -C "$root/code/ahead" commit -q --allow-empty -m second
  git -C "$root/code/clean" worktree add -q "$root/code/linked"
  mkdir -p "$root/elsewhere/.git"
} > /dev/null 2>&1
ask() {
  printf '%s\n' "-- $1"
  printf '{"apiVersion":1,"command":"%s","query":"","arguments":%s,"preferences":{"folders":"%s/code, %s/missing","depth":"3","open-with":""},"action":%s,"data":%s}\n' \
    "$2" "$3" "$root" "$root" "$4" "$5" |
    extensions/search-repositories/bin/search-repositories 2>&1 | sed "s|$(cd -P "$root" && pwd)|ROOT|g; s|$root|ROOT|g"
  echo
}
at() { printf '{"path":"%s/%s"}' "$root" "$1"; }
ask "remove lists" remove '{}' null null
ask "remove a clean one" remove '{}' '"remove"' "$(at code/clean)"
ask "remove one with changes" remove '{}' '"remove"' "$(at code/dirty)"
ask "remove one with commits not pushed" remove '{}' '"remove"' "$(at code/ahead)"
ask "force" remove '{}' '"force"' "$(at code/dirty)"
ask "trash" remove '{}' '"trash"' "$(at code/dirty)"
ask "trash outside the folders" remove '{}' '"trash"' "$(at elsewhere)"
ask "trash by a path that climbs out" remove '{}' '"trash"' "$(at code/../elsewhere)"
ask "clone" clone "{\"url\":\" $root/origin.git \",\"into\":\"\"}" null null
[ -d "$root/code/origin/.git" ] && echo "cloned into the first folder"
ask "clone what git would read as an option" clone '{"url":"--upload-pack=x","into":""}' null null
ask "clone what isn't there" clone "{\"url\":\"$root/none.git\",\"into\":\"$root/code\"}" null null
