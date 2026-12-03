# bookmarks.md read and changed for bin/bookmarks, as the built-in does it
# (Sources/RipcordCore/Bookmarks.swift): every line is kept with its own ending, so a change
# rewrites only the lines it touches. Run in the C locale: it works on bytes.
# shortcut: only a space and a tab are blank, where the built-in takes any Unicode space.

function json(s) {
  gsub(/\\/, "\\\\", s); gsub(/"/, "\\\"", s); gsub(/\t/, "\\t", s)
  gsub(/\r/, "\\r", s); gsub(/\n/, "\\n", s)
  return "\"" s "\""
}
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function fail(message) { print message > "/dev/stderr"; exit 1 }
# The line isn't where the list had it: nothing is written, and the list shows the file as it is.
function changed() {
  printf "{\"hud\":%s,", json(ENVIRON["NAME"] " changed since it was read; the list now shows it as it is.")
  sections(); print "}"
  exit 0
}
# The Group a form's fields chose, against the file as it is now: the heading on that line, or
# the first of that name; one that's gone becomes a new group of its name, as the built-in has it.
function regroup(    group, line, title, k) {
  group = V["arguments.group"]; newgroup = V["arguments.newGroup"]
  if (group == "" || group == "0" || group == "new") return group == "" ? "0" : group
  line = group + 0; title = substr(group, length(line) + 2)
  if (is_heading(line, title)) return group
  for (k = 1; k <= nh; k++) if (HT[HL[k]] == title) return HL[k] ":" title
  newgroup = title
  return "new"
}
# The form again with what was typed, set against the file as it is now so ⌘↵ can save: the
# bookmark being edited found by its line, or as the one line with its text.
function reform(editing,    i, found, count, group, data) {
  found = 0; count = 0
  if (editing) {
    for (i = 1; i <= n; i++) if ((i in bookmarked) && T[i] == V["data.text"]) { count++; if (!found || i == line) found = i }
    if (count > 1 && found != line) found = 0
  }
  group = regroup()
  data = found ? sprintf("\"data\":{\"line\":%d,\"text\":%s},", found, json(T[found])) : ""
  form(data, V["arguments.title"], V["arguments.url"], V["arguments.description"], group, newgroup, \
    ENVIRON["NAME"] (editing && !found ? " changed, and the bookmark being edited isn't in it any more. Saving now adds it as a new one." : " changed since the form opened. Check the group, then save again."))
  exit 0
}
# What's wrong with a field, shown under it; the form stays and nothing is written.
function invalid(name, message) { printf "{\"errors\":{\"%s\":%s}}\n", name, json(message); exit 0 }

# The request's values by their path ("arguments.title"), strings unescaped.
function skip() { while (substr(J, P, 1) ~ /^[ \t\r\n]$/) P++ }
function hex(s,    i, v) {
  v = 0
  for (i = 1; i <= length(s); i++) v = v * 16 + index("0123456789abcdef", tolower(substr(s, i, 1))) - 1
  return v
}
function utf8(c) {
  if (c < 128) return sprintf("%c", c)
  if (c < 2048) return sprintf("%c%c", 192 + int(c / 64), 128 + c % 64)
  return sprintf("%c%c%c", 224 + int(c / 4096), 128 + int(c / 64) % 64, 128 + c % 64)
}
function string(    s, c) {
  s = ""; P++
  while ((c = substr(J, P++, 1)) != "\"" && c != "") {
    if (c == "\\") {
      c = substr(J, P++, 1)
      if (c == "n") c = "\n"; else if (c == "t") c = "\t"; else if (c == "r") c = "\r"
      else if (c == "b" || c == "f") c = " "
      # shortcut: no surrogate pairs; Ripcord escapes control characters only, the rest comes as UTF-8.
      else if (c == "u") { c = utf8(hex(substr(J, P, 4))); P += 4 }
    }
    s = s c
  }
  return s
}
# shortcut: no arrays, which a request never holds: its data is what this script answered.
function value(path,    c) {
  skip(); c = substr(J, P, 1)
  if (c == "{") {
    P++; skip()
    if (substr(J, P, 1) == "}") { P++; return }
    do { skip(); c = string(); skip(); P++; value(path == "" ? c : path "." c); skip() } while (substr(J, P++, 1) == ",")
  } else if (c == "\"") V[path] = string()
  else { match(substr(J, P), /^[^,}\]]*/); V[path] = substr(J, P, RLENGTH); P += RLENGTH }
}

# The host, as URL.host() gives it, or "" for a URL with none (mailto:).
function host(url,    h) {
  if (url !~ /^[A-Za-z][A-Za-z0-9+.-]*:\/\//) return ""
  h = url; sub(/^[^:]*:\/\//, "", h); sub(/[\/?#].*$/, "", h); sub(/^.*@/, "", h)
  sub(/:[0-9]*$/, "", h)
  return h
}
function heading(t,    count, rest, words, i, title) {
  count = match(t, /^#+/) ? RLENGTH : 0
  if (count < 1 || count > 6) return ""
  rest = substr(t, count + 1)
  if (rest !~ /^[ \t]/) return ""
  count = split(rest, words, /[ \t]+/)
  # Closing hashes are dropped, as CommonMark does.
  while (count > 0 && (words[count] == "" || words[count] ~ /^#+$/)) count--
  title = ""
  for (i = 1; i <= count; i++) if (words[i] != "") title = title (title == "" ? "" : " ") words[i]
  return title
}
function marker(t) { return index(t, "```") == 1 ? "```" : index(t, "~~~") == 1 ? "~~~" : "" }
# `- [Title](url) - description` into B, with what comes before the link as its prefix; 0 for a
# line that isn't one.
function parse(text, B,    t, item, rest, i, c, ch, depth, stop, after) {
  t = trim(text)
  if (t !~ /^[-*] /) return 0
  item = substr(t, 3)
  for (i = 1; i <= 3; i++)
    if (index(item, "[" substr(" xX", i, 1) "] ") == 1) { item = substr(item, 5); sub(/^[ \t]+/, "", item) }
  if (substr(item, 1, 1) != "[") return 0
  rest = substr(item, 2)
  i = index(rest, "](")
  if (i < 2) return 0
  B["title"] = substr(rest, 1, i - 1)
  rest = substr(rest, i + 2)
  # The URL may hold its own parentheses, as Wikipedia's do.
  depth = 1; stop = 0
  for (c = 1; c <= length(rest); c++) {
    ch = substr(rest, c, 1)
    if (ch == "(") depth++
    else if (ch == ")") { depth--; if (depth == 0) { stop = c; break } }
  }
  if (!stop) return 0
  # A link title (`[T](https://x.com "Tip")`) follows the URL after a space.
  B["url"] = substr(rest, 1, stop - 1); sub(/[ \t].*$/, "", B["url"])
  # shortcut: a scheme is all that's asked of a URL, where the built-in asks Foundation's URL.
  if (B["url"] !~ /^[A-Za-z][A-Za-z0-9+.-]*:/) return 0
  after = trim(substr(rest, stop + 1))
  B["description"] = index(after, "- ") == 1 ? trim(substr(after, 3)) : ""
  match(text, /^[ \t]*/)
  B["prefix"] = substr(text, 1, RLENGTH + length(t) - length(item))
  return 1
}

# One pass over the lines for the headings (HL, their titles in HT by line) and the bookmarks
# (BL, their parts by line, BG the line of the heading above, 0 for none).
function scan(    i, t, fence, group, closed, title, B) {
  nh = nb = 0; fence = ""; group = 0; closed = 0
  split("", bookmarked)
  for (i = 2; i <= n; i++) if (trim(T[i]) == "---") closed = 1
  for (i = 1; i <= n; i++) {
    t = trim(T[i])
    # Front matter only when a second --- closes it.
    if (i == 1 && t == "---" && closed) { fence = "---"; continue }
    if (fence != "") { if (index(t, fence) == 1) fence = ""; continue }
    if ((fence = marker(t)) != "") continue
    if ((title = heading(t)) != "") { group = i; HL[++nh] = i; HT[i] = title }
    else if (parse(T[i], B)) {
      BL[++nb] = i; bookmarked[i] = 1; BG[i] = group
      BT[i] = B["title"]; BU[i] = B["url"]; BD[i] = B["description"]; BP[i] = B["prefix"]
    }
  }
  unclosed = fence != ""
}
function is_heading(line, title,    k) {
  for (k = 1; k <= nh; k++) if (HL[k] == line && HT[line] == title) return 1
  return 0
}
# Whether the line holds only what the form shows, so an edit loses nothing written on it,
# such as a link title or a note after the link.
function editable(line,    text) {
  text = T[line]; sub(/[ \t]+$/, "", text)
  return text == BP[line] "[" BT[line] "](" BU[line] ")" (BD[line] == "" ? "" : " - " BD[line])
}

function indented(i, indent) {
  if (T[i] ~ /^[ \t]*$/) return 0
  match(T[i], /^[ \t]*/)
  return RLENGTH > indent
}
# The last line of the bookmark's block: the lines indented under it (a note, sub-items) go with it.
function block(line,    indent, stop, t, mark, shut, j, B) {
  match(BP[line], /^[ \t]*/); indent = RLENGTH
  stop = line + 1
  while (stop <= n && indented(stop, indent)) {
    t = trim(T[stop])
    # A heading, or a bookmark of its own however indented, isn't part of this one.
    if (heading(t) != "" || parse(T[stop], B)) break
    # An indented code block goes with it whole, if it closes while still indented.
    if ((mark = marker(t)) != "") {
      shut = 0
      for (j = stop + 1; j <= n; j++) if (!indented(j, indent) || index(trim(T[j]), mark) == 1) { shut = j; break }
      if (!shut || !indented(shut, indent)) break
      stop = shut + 1
      continue
    }
    stop++
  }
  return stop - 1
}
# Taking the last line away leaves the one before it last, without a newline, as it was.
function remove(from, to,    i, count, last) {
  last = E[to]; count = to - from + 1
  for (i = to + 1; i <= n; i++) { T[i - count] = T[i]; E[i - count] = E[i] }
  if (to == n && last == "" && n > count) E[n - count] = ""
  n -= count
}
# The file's line ending, "\n" for a file that has none yet.
function ending(    i) {
  for (i = 1; i <= n; i++) if (E[i] != "") return E[i]
  return "\n"
}
# Puts text after a line (0 for the top), with the ending its neighbour has.
function insert(text, after,    i, own) {
  if (after < 1 || after > n) { after = 0; own = ending() }
  # After the last line, which has no newline: that line gets one, the new line doesn't.
  else if (E[after] == "") { E[after] = ending(); own = "" }
  else own = E[after]
  for (i = n; i > after; i--) { T[i + 1] = T[i]; E[i + 1] = E[i] }
  T[after + 1] = text; E[after + 1] = own; n++
}
# `# title` and then the lines at the end of the file, a blank line before them.
function append(title, placed, count,    own, ends_open, i) {
  own = ending()
  # A file without a final newline stays without one.
  ends_open = n > 0 && E[n] == ""
  if (n > 0) {
    if (ends_open) E[n] = own
    if (trim(T[n]) != "") { T[++n] = ""; E[n] = own }
  }
  T[++n] = "# " title; E[n] = own
  for (i = 1; i <= count; i++) { T[++n] = placed[i]; E[n] = own }
  if (ends_open) E[n] = ""
}
# text under the heading on line target (0 for none, -1 for a new one of that title): on the
# original's line when that's under it already, otherwise after the last bookmark there and what's
# indented under it, with the original and its own indented lines moved along.
function place(text, original, target, title,    placed, count, last, i, k, following) {
  if (original && target == BG[original]) {
    # Spaces it ended with stay: two make a line break in Markdown.
    match(T[original], /[ \t]*$/)
    T[original] = text substr(T[original], RSTART)
    return
  }
  count = 1; placed[1] = text
  if (original) {
    last = block(original)
    for (i = original + 1; i <= last; i++) placed[++count] = T[i]
    remove(original, last)
    if (target > original) target -= last - original + 1
  }
  scan()
  if (target < 0) {
    # Lines after a code block left open would land inside it, out of the list.
    if (unclosed) invalid("newGroup", "The bookmarks file ends inside a code block that isn't closed; close it first.")
    append(title, placed, count)
    return
  }
  following = n + 1
  for (k = 1; k <= nh; k++) if (HL[k] > target) { following = HL[k]; break }
  last = -1
  for (k = 1; k <= nb; k++) if (BL[k] > target && BL[k] < following) last = block(BL[k])
  # No group with nothing there yet: just above the first heading, below a title, front matter
  # or prose that opens the file; at the top when the file ends in an open code block.
  if (last < 0) last = target == 0 && !(nh == 0 && unclosed) ? following - 1 : target
  for (i = 1; i <= count; i++) insert(placed[i], last + i - 1)
}
# The line of the heading a form's Group chose, "0" for none or "line:title", if it's still there.
function chosen(group,    line) {
  if (group == "0") return 0
  line = group + 0
  if (!is_heading(line, substr(group, length(line) + 2))) reform(original)
  return line
}
function save(    i) {
  printf "%s", (bom ? "\357\273\277" : "") > ENVIRON["OUT"]
  for (i = 1; i <= n; i++) printf "%s%s", T[i], E[i] > ENVIRON["OUT"]
  close(ENVIRON["OUT"])
}

function sections(    k, i, shown, first, site, count, data) {
  printf "\"match\":\"contains\",\"empty\":%s,\"noMatch\":%s,", json("Bookmarks you keep in " ENVIRON["NAME"] ", set under Settings › Extensions › Bookmarks, show up here, one “- [Title](URL)” per line under “# Group” headings."), json("No bookmark matches “{query}”.")
  printf "\"sections\":["
  shown = -1
  for (k = 1; k <= nb; k++) count[BG[BL[k]]]++
  for (k = 1; k <= nb; k++) {
    i = BL[k]
    # At the row's right end, as Raycast's bookmarks have it; an address without one whole.
    site = host(BU[i])
    if (site == "") site = BU[i]
    # By the line of the heading, so two headings of the same name stay apart. How many it
    # holds after its name, as Raycast's "3 bookmarks".
    if (BG[i] != shown) {
      printf "%s{\"title\":%s,\"subtitle\":\"%d bookmark%s\",\"items\":[", (shown < 0 ? "" : "]},"), json(BG[i] ? HT[BG[i]] : ""), count[BG[i]], (count[BG[i]] == 1 ? "" : "s")
      shown = BG[i]; first = 1
    }
    # The line and its text, checked against the file before it's changed.
    data = sprintf("{\"line\":%d,\"text\":%s}", i, json(T[i]))
    # The URL as a keyword, so typing part of it finds the bookmark, as the built-in does.
    # A page's row has its site's favicon, which Ripcord fetches with link previews on.
    printf "%s{\"id\":\"%d\",\"title\":%s,%s\"accessory\":%s,%s\"keywords\":[%s],\"actions\":[", (first ? "" : ","), i, json(BT[i]), (BD[i] == "" ? "" : "\"subtitle\":" json(BD[i]) ","), json(site), (BU[i] ~ /^[Hh][Tt][Tt][Pp][Ss]?:\/\// ? "\"icon\":{\"link\":" json(BU[i]) "}," : ""), json(BU[i])
    # The built-in's menu: its titles, icons, keys and lines. Delete isn't asked first, as there.
    printf "{\"title\":\"Open in Browser\",\"type\":\"open\",\"target\":%s,\"icon\":\"safari\"},", json(BU[i])
    printf "{\"title\":\"Copy URL\",\"type\":\"copy\",\"text\":%s,\"icon\":\"link\",\"shortcut\":\"cmd+c\"},", json(BU[i])
    printf "{\"title\":\"Copy Title\",\"type\":\"copy\",\"text\":%s,\"shortcut\":\"cmd+shift+c\"},", json(BT[i])
    printf "{\"title\":\"Edit Bookmark\",\"type\":\"run\",\"action\":\"edit\",\"data\":%s,\"icon\":\"pencil\",\"section\":true,\"shortcut\":\"cmd+e\"},", data
    printf "{\"title\":\"Move to Group…\",\"type\":\"run\",\"action\":\"move\",\"data\":%s,\"icon\":\"arrow.turn.up.right\",\"shortcut\":\"cmd+m\"},", data
    printf "{\"title\":\"Delete Bookmark\",\"type\":\"run\",\"action\":\"delete\",\"data\":%s,\"style\":\"destructive\",\"shortcut\":\"ctrl+x\"},", data
    printf "{\"title\":\"Reveal Bookmarks File in Finder\",\"type\":\"reveal\",\"target\":%s,\"section\":true,\"shortcut\":\"cmd+shift+o\"}]}", json(ENVIRON["FILE"])
    first = 0
  }
  printf "%s]", (shown < 0 ? "" : "]}")
}

function field(name, title, text, placeholder) {
  return sprintf("{\"name\":\"%s\",\"type\":\"text\",\"title\":\"%s\"%s,\"value\":%s}", name, title, (placeholder == "" ? "" : ",\"placeholder\":\"" placeholder "\""), json(text))
}
# The Group dropdown: No group, the file's headings, then New Group… under a line.
function groups(selected,    k, options) {
  options = "{\"title\":\"No group\",\"value\":\"0\"}"
  for (k = 1; k <= nh; k++) options = options sprintf(",{\"title\":%s,\"value\":%s}", json(HT[HL[k]]), json(HL[k] ":" HT[HL[k]]))
  options = options ",{\"title\":\"New Group…\",\"value\":\"new\",\"section\":true}"
  return sprintf("{\"name\":\"group\",\"type\":\"dropdown\",\"title\":\"Group\",\"value\":%s,\"options\":[%s]}", json(selected), options)
}
# The built-in's form: its fields, their order and its placeholders, New Group's name asked for
# only once New Group… is chosen; with a line to show over the screen when the file changed.
function form(data, title, url, description, group, name, hud,    named) {
  named = field("newGroup", "New Group", name, "Group name"); sub(/}$/, ",\"when\":{\"group\":\"new\"}}", named)
  printf "{%s\"form\":{\"submit\":\"Save Bookmark\",%s\"fields\":[%s,%s,%s,{\"type\":\"separator\"},%s,%s]}}\n", (hud == "" ? "" : "\"hud\":" json(hud) ","), data, field("title", "Title", title), field("url", "URL", url), field("description", "Description", description, "Optional description"), groups(group), named
}

{ T[++n] = $0 }
END {
  if (n && sub(/^\357\273\277/, "", T[1])) bom = 1
  for (i = 1; i <= n; i++) {
    if (i == n && ENVIRON["OPEN"]) E[i] = ""
    else E[i] = sub(/\r$/, "", T[i]) ? "\r\n" : "\n"
  }
  # A file of a byte order mark alone has no line.
  if (n && (T[n] E[n]) == "") n--
  J = ENVIRON["REQUEST"]; P = 1; value("")
  action = V["action"]; line = ("data.line" in V) ? V["data.line"] + 0 : 0
  scan()

  if (action == "" || action == "null") {
    if (V["command"] != "add") { printf "{"; sections(); print "}"; exit }
    # A draft kept from last time, handed back as the fields' values: its group found again.
    if ("arguments.title" in V) {
      group = regroup()
      form("", V["arguments.title"], V["arguments.url"], V["arguments.description"], group, newgroup, "")
      exit
    }
    # The front browser's tab, its URL on the first line and its title after: web pages and
    # files only, as a new tab's chrome://newtab isn't a bookmark.
    tab = ENVIRON["TAB"]; gsub(/^[ \t\r\n]+|[ \t\r\n]+$/, "", tab)
    i = match(tab, /[\r\n]/)
    url = i ? substr(tab, 1, i - 1) : tab
    title = i ? substr(tab, i) : ""; sub(/^[ \t\r\n]+/, "", title)
    if (tolower(url) !~ /^(https?|file):/) url = title = ""
    form("", title, url, "", "0", "", "")
    exit
  }
  if (action == "delete") {
    if (line < 1 || line > n || T[line] != V["data.text"]) changed()
    remove(line, (line in bookmarked) ? block(line) : line)
    save(); scan()
    # No line over the screen: the row going is the answer, as it was built in.
    printf "{"; sections(); print "}"
    exit
  }

  if (action == "to") {
    # Move to Group's choice: the line as written, under the heading if it's still that one.
    if (!(line in bookmarked) || T[line] != V["data.text"]) changed()
    target = V["data.group"] + 0
    if (!is_heading(target, substr(V["data.group"], length(target) + 2))) changed()
    place(T[line], line, target, "")
    save()
    exit
  }
  original = 0
  if ("data.line" in V || action != "submit") {
    if (!(line in bookmarked) || T[line] != V["data.text"]) { if (action == "submit") reform(1); changed() }
    original = line
  }
  data = sprintf("\"data\":{\"line\":%d,\"text\":%s},", line, json(T[line]))
  if (action == "edit") {
    # Saving would drop what the form can't show, such as a link title or a note after it.
    if (!editable(line)) fail("This bookmark's line has text the form doesn't show, which saving would drop; edit it in " ENVIRON["NAME"] " instead.")
    form(data, BT[line], BU[line], BD[line], BG[line] ? BG[line] ":" HT[BG[line]] : "0", "", "")
    exit
  }
  if (action == "move") {
    # The built-in's menu: every heading but the bookmark's own, read as it opens.
    if (nh - (BG[line] > 0) < 1) fail("There's no other group to move it to; add a # heading first.")
    printf "{\"menu\":{\"title\":\"Move to Group\",\"actions\":["
    first = 1
    for (k = 1; k <= nh; k++) if (HL[k] != BG[line]) {
      printf "%s{\"title\":%s,\"type\":\"run\",\"action\":\"to\",\"icon\":\"number\",\"data\":{\"line\":%d,\"text\":%s,\"group\":%s}}", (first ? "" : ","), json(HT[HL[k]]), line, json(T[line]), json(HL[k] ":" HT[HL[k]])
      first = 0
    }
    print "]}}"
    exit
  }
  if (action != "submit") fail("Bookmarks has no action “" action "”.")

  title = trim(V["arguments.title"]); url = trim(V["arguments.url"])
  description = trim(V["arguments.description"]); group = trim(V["arguments.newGroup"])
  if (original && !editable(original)) fail("This bookmark's line has text the form doesn't show; edit it in " ENVIRON["NAME"] " instead.")
  if (title == "") invalid("title", "A bookmark needs a title.")
  if (url ~ /[ \t\r\n]/ || url !~ /^[A-Za-z][A-Za-z0-9+.-]*:/) invalid("url", "“" url "” isn't a full URL, such as https://example.com.")
  text = (original ? BP[original] : "- ") "[" title "](" url ")" (description == "" ? "" : " - " description)
  # Saved only as it reads back: a stray bracket would change what the line means.
  if (!parse(text, B) || B["title"] != title || B["url"] != url || B["description"] != description || text ~ /[\r\n]/)
    invalid("title", "That title or URL can't be written as a Markdown link; take out brackets or parentheses that don't pair up.")
  if (V["arguments.group"] != "new") target = chosen(V["arguments.group"])
  else {
    if (group == "" || heading("# " group) != group) invalid("newGroup", "A new group needs a name on one line.")
    # One by that name already: there, rather than a second heading of the same name.
    target = -1
    for (k = nh; k >= 1; k--) if (HT[HL[k]] == group) target = HL[k]
  }
  place(text, original, target, group)
  save()
  if (V["command"] == "add") print "{\"hud\":\"Bookmark saved\"}"
}
