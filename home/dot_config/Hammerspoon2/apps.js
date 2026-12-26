// Focusing, cycling through, and opening app windows

const { MINIHYPER, REX, runCommand } = require("./common.js")
const { quickNotesURL } = require("./secrets.json")

const CHROME = "com.google.Chrome"
const FINDER = "com.apple.finder"
const ONENOTE = "com.microsoft.onenote.mac"
const SLACK = "com.tinyspeck.slackmacgap"
const TEXTEDIT = "com.apple.TextEdit"
const VSCODE = "com.microsoft.VSCode"

// Slack isn't here because it only has one main window
const NEW_WINDOW = {
  [CHROME]: { menu: ["File", "New Window"], shortcut: [["cmd"], "n"] },
  [FINDER]: { menu: ["File", "New Finder Window"], shortcut: [["cmd"], "n"] },
  [ONENOTE]: { menu: ["Window", "New Window"], shortcut: [["ctrl"], "m"] },
  [REX]: { menu: ["File", "New Window"], shortcut: [["cmd", "shift"], "n"] },
  [TEXTEDIT]: { menu: ["File", "New"], shortcut: [["cmd"], "n"] },
  [VSCODE]: { menu: ["File", "New Window"], shortcut: [["cmd", "shift"], "n"] },
}
const NEW_INCOGNITO_WINDOW = {
  menu: ["File", "New Incognito Window"],
  shortcut: [["cmd", "shift"], "n"],
}

// Seconds
const NEW_WINDOW_TIMEOUT = 2
const LAUNCH_TIMEOUT = 15
const SECTION_LOAD_DELAY = 0.2  // raise this if OneNote creates quick notes in the wrong section


////////////////////////////////////////
// Helpers

function delay(seconds) {
  return new Promise(resolve => hs.timer.doAfter(seconds, () => resolve()))
}

// Resolves with the first truthy value `find` returns, or null if it takes too long
async function waitFor(find, timeout) {
  const deadline = Date.now() + timeout * 1000
  while (Date.now() < deadline) {
    const found = find()
    if (found) return found
    await delay(0.05)
  }
  return null
}

// An app's windows that aren't minimized and are on a visible Space, frontmost first
function visibleWindows(bundleID) {
  return hs.window.orderedWindows()
    .filter(win => win.isStandard && win.application?.bundleID === bundleID)
}

// Launch an app, or do the same as clicking its Dock icon if it's already running. `args` only
// apply when launching.
async function launch(bundleID, args = []) {
  const appArgs = args.length > 0 ? ["--args", ...args] : []
  try {
    await hs.task.runAsync("/usr/bin/open", ["-b", bundleID, ...appArgs])
  } catch (err) {
    console.error(`Couldn't launch ${bundleID}: ${err.message}`)
  }
}

// Open a new window on the current Space, launching the app if necessary
async function openWindow(bundleID, command = NEW_WINDOW[bundleID], launchArgs = []) {
  const app = hs.application.matchingBundleID(bundleID)
  if (!app) {
    await launch(bundleID, launchArgs)
    await waitFor(() => visibleWindows(bundleID).length > 0, LAUNCH_TIMEOUT)
    return
  }

  // Only bring the app forward once it has a window here. Otherwise macOS may switch to another
  // Space that has one.
  const existingIDs = new Set(app.allWindows.map(win => win.id))
  runCommand(app, command)
  const newWindow = await waitFor(
    () => visibleWindows(bundleID).find(win => !existingIDs.has(win.id)),
    NEW_WINDOW_TIMEOUT
  )
  if (newWindow) {
    newWindow.focus()
  } else {
    console.warn(`${bundleID} didn't open a window on this Space`)
    app.activate()
  }
}

// Focus an app's frontmost window, or its next one if it's already focused
function focusOrCycle(bundleID) {
  const windows = visibleWindows(bundleID)
  if (windows.length === 0) {
    if (NEW_WINDOW[bundleID]) openWindow(bundleID)
    else launch(bundleID)
    return
  }

  // Focusing a window changes the front-to-back order, so cycle in order of ID instead
  const focusedID = hs.window.focusedWindow()?.id
  const byID = [...windows].sort((a, b) => a.id - b.id)
  const index = byID.findIndex(win => win.id === focusedID)
  const target = index === -1 ? windows[0] : byID[(index + 1) % byID.length]
  target.focus()
}

// OneNote for Mac has no quick notes, so add a page to the Quick Notes section in a new window
async function newQuickNote() {
  await openWindow(ONENOTE)

  // OneNote only opens the links it copies if they have slashes after the scheme
  const url = quickNotesURL.replace(/^onenote:(?!\/\/)/, "onenote://")
  const opened = hs.urlevent.openURL(url)
  const isActive = () => hs.application.matchingBundleID(ONENOTE)?.isActive
  if (!opened || !await waitFor(isActive, NEW_WINDOW_TIMEOUT)) {
    console.error("Couldn't open the Quick Notes section in OneNote")
    return
  }

  await delay(SECTION_LOAD_DELAY)
  hs.eventtap.keyStroke(["cmd"], "n")
}


////////////////////////////////////////
// Hotkeys

function bind(extraMods, key, action) {
  hs.hotkey.bind([...MINIHYPER, ...extraMods], key, action)
}

// Focus, or cycle through windows if already focused
bind([], "[", () => focusOrCycle(CHROME))
bind([], "8", () => focusOrCycle(VSCODE))
bind([], "k", () => focusOrCycle(SLACK))
bind([], ";", () => focusOrCycle(REX))

// New window
bind(["alt"], "[", () => openWindow(CHROME))
bind(["alt", "shift"], "[", () => openWindow(CHROME, NEW_INCOGNITO_WINDOW, ["--incognito"]))
bind(["alt"], "8", () => openWindow(VSCODE))
bind(["alt"], ";", () => openWindow(REX))
bind([], "e", () => openWindow(FINDER))
// The argument makes TextEdit start with a blank document instead of an Open dialog
bind([], "7", () => openWindow(TEXTEDIT, undefined,
  ["-NSShowAppCentricOpenPanelInsteadOfUntitledFile", "NO"]))

bind(["alt"], "n", newQuickNote)
