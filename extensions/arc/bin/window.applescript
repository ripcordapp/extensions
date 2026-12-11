-- Open New Window and Open New Incognito Window: a window in the browser, its Space shown or its
-- page opened. bin/browser writes the browser's bundle identifier for BROWSER_ID, so its terms
-- (window, space, incognito) compile; the field's text arrives as an argument, never in the source.
on run argv
  set {privately, spaceName, pageURL} to argv
  tell application id "BROWSER_ID"
    make new window with properties {incognito:(privately is "true")}
    activate
    if spaceName is not "" then
      tell front window
        try
          tell space spaceName to focus
        on error number -1728
          -- No Space by that name (Arc's scripting has no `exists`): the window goes again.
          close
          error number 1000
        end try
      end tell
    end if
    if pageURL is not "" then
      tell front window to make new tab with properties {URL:pageURL}
    end if
  end tell
end run
