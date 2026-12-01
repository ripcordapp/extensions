-- Open New Window and Open New Incognito Window in Google Chrome. bin/browser writes the bundle
-- identifier for BROWSER_ID, so Chrome's terms (window, mode, tab) compile; the page arrives as an
-- argument, never in the source. Chrome has no Spaces: the second argument is always empty.
on run argv
  set {privately, spaceName, pageURL} to argv
  tell application id "BROWSER_ID"
    if privately is "true" then
      make new window with properties {mode:"incognito"}
    else
      make new window
    end if
    activate
    if pageURL is not "" then set URL of active tab of front window to pageURL
  end tell
end run
