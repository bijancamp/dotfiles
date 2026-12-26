// Moving, resizing, and closing the focused window

const { MINIHYPER, REX, runCommand } = require("./common.js")

const MOVE_STEP = 100
const RESIZE_FACTOR = 1.1
const UNMAXIMIZED_SCALE = 0.75  // when there's no earlier size to restore
const CLOSE_WINDOW = { menu: ["File", "Close Window"], shortcut: [["cmd", "shift"], "w"] }

hs.window.animationDuration = 0

// Bind a hotkey to a function that's called with the focused window
function bind(mods, key, action, { repeat = false } = {}) {
  const run = () => {
    const win = hs.window.focusedWindow()
    if (win) action(win)
  }
  hs.hotkey.bind(mods, key, run, null, repeat ? run : null)
}


////////////////////////////////////////
// Actions

function move(win, dx, dy) {
  const { x, y } = win.position
  win.position = new HSPoint(x + dx, y + dy)
}

// Resize a window around its center, keeping it on its screen
function scale(win, factor) {
  const frame = win.frame
  const bounds = win.screen.frame
  const w = Math.min(Math.round(frame.w * factor), bounds.w)
  const h = Math.min(Math.round(frame.h * factor), bounds.h)
  const x = Math.round(frame.x + (frame.w - w) / 2)
  const y = Math.round(frame.y + (frame.h - h) / 2)
  win.frame = new HSRect(x, y, w, h).fit(bounds)

  // Apps have a minimum size. Once a window reaches it, keep it in place, or holding the key would
  // push it across the screen.
  if (factor < 1) {
    const result = win.frame
    const stuckW = result.w === frame.w
    const stuckH = result.h === frame.h
    if (stuckW || stuckH) {
      win.position = new HSPoint(stuckW ? frame.x : result.x, stuckH ? frame.y : result.y)
    }
  }
}

// Allows for apps that only resize in steps, such as terminals
function isMaximized(win) {
  const frame = win.frame
  const bounds = win.screen.frame
  return ["x", "y", "w", "h"].every(key => Math.abs(frame[key] - bounds[key]) <= 30)
}

const framesBeforeMaximize = new Map()  // by window ID

function toggleMaximize(win) {
  if (!isMaximized(win)) {
    framesBeforeMaximize.set(win.id, win.frame)
    win.frame = win.screen.frame
    return
  }

  const previousFrame = framesBeforeMaximize.get(win.id)
  framesBeforeMaximize.delete(win.id)
  if (previousFrame) win.frame = previousFrame
  else scale(win, UNMAXIMIZED_SCALE)
}

function close(win) {
  // Rex can report its close button as disabled
  if (win.application?.bundleID === REX) runCommand(win.application, CLOSE_WINDOW)
  else win.close()
}


////////////////////////////////////////
// Hotkeys

bind(["alt"], "h", win => move(win, -MOVE_STEP, 0), { repeat: true })
bind(["alt"], "l", win => move(win, MOVE_STEP, 0), { repeat: true })
bind(["alt"], "k", win => move(win, 0, -MOVE_STEP), { repeat: true })
bind(["alt"], "j", win => move(win, 0, MOVE_STEP), { repeat: true })

bind(["alt"], "m", win => win.centerOnScreen())
bind(["alt"], "r", toggleMaximize)
bind(["alt"], "x", toggleMaximize)
bind(["alt"], "n", win => win.minimize())
bind(["alt"], "w", close)

bind([...MINIHYPER, "alt"], "=", win => scale(win, RESIZE_FACTOR), { repeat: true })
bind([...MINIHYPER, "alt"], "-", win => scale(win, 1 / RESIZE_FACTOR), { repeat: true })

// Move to the monitor on that side, or wrap around if there isn't one
bind([...MINIHYPER, "alt"], "l", win => win.moveToScreen(win.screen.toEast() ?? win.screen.next()))
bind([...MINIHYPER, "alt"], "h", win => win.moveToScreen(win.screen.toWest() ?? win.screen.previous()))
