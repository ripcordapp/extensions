// Open New Blank Window: presses File › Blank Window, through Accessibility, in the browser whose
// bundle identifier and name come first: Arc's item by its identifier, which stays whatever the
// language, Cra's by its title, as all its items share one identifier. Tried again until the menus
// are up, as they aren't just after launch.
ObjC.import('AppKit')
// Bound with their types: called through the bridge as they are, the out argument doesn't fit.
ObjC.bindFunction('AXIsProcessTrusted', ['bool', []])
ObjC.bindFunction('AXUIElementCreateApplication', ['id', ['int']])
ObjC.bindFunction('AXUIElementCopyAttributeValue', ['int', ['id', 'id', 'id*']])
ObjC.bindFunction('AXUIElementPerformAction', ['int', ['id', 'id']])

function attribute(element, name) {
  const value = Ref()
  return $.AXUIElementCopyAttributeValue(element, $(name), value) === 0 ? value[0] : null
}

function each(element, name) {
  const list = attribute(element, name)
  const items = []
  for (let i = 0; list && i < list.count; i++) items.push(list.objectAtIndex(i))
  return items
}

function blankWindowItem(pid, name) {
  const bar = attribute($.AXUIElementCreateApplication(pid), 'AXMenuBar')
  if (!bar) return null
  for (const title of each(bar, 'AXChildren')) {
    for (const menu of each(title, 'AXChildren')) {
      for (const item of each(menu, 'AXChildren')) {
        const text = (key) => {
          const value = attribute(item, key)
          return value ? ObjC.unwrap(value) : null
        }
        if (name === 'Arc' ? text('AXIdentifier') === 'newBlankWindow' : text('AXTitle') === 'Blank Window') {
          return item
        }
      }
    }
  }
  return null
}

function run(argv) {
  const [id, name] = argv
  if (!$.AXIsProcessTrusted()) {
    throw new Error('Allow Ripcord under System Settings › Privacy & Security › Accessibility.')
  }
  const running = () => $.NSRunningApplication.runningApplicationsWithBundleIdentifier(id).firstObject
  const missing = (object) => !object || object.isNil()
  if (missing(running())) {
    const url = $.NSWorkspace.sharedWorkspace.URLForApplicationWithBundleIdentifier(id)
    if (missing(url)) throw new Error(name + " isn't installed.")
    $.NSWorkspace.sharedWorkspace.openURL(url)
  }
  // Up to 8 seconds, of the 10 the command asks for: a browser just launched takes a while.
  for (let tries = 0; tries < 160; tries++) {
    const app = running()
    if (!missing(app)) {
      app.activateWithOptions(0)
      const item = blankWindowItem(app.processIdentifier, name)
      if (item && $.AXUIElementPerformAction(item, $('AXPress')) === 0) return ''
    }
    delay(0.05)
  }
  throw new Error("Couldn't find " + name + "'s Blank Window menu item.")
}
