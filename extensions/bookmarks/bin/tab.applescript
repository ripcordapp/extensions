-- Add Bookmark's Title and URL: the front window's tab, its URL, a line feed, then its title, as
-- the built-in asks for them. bin/bookmarks writes in the browser's bundle identifier and its
-- dictionary's terms, so they compile: Safari's "current tab" and a tab's "name", Chromium's
-- "active tab" and "title".
with timeout of 1 second
  tell application id "BROWSER_ID"
    if (count of windows) is 0 then return ""
    set theTab to CURRENT_TAB of front window
    return (URL of theTab) & linefeed & (TAB_TITLE of theTab)
  end tell
end timeout
