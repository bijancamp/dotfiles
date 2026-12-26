// Moving through and selecting text

const { MINIHYPER, REX } = require("./common.js")

// Make a hotkey send another keystroke, repeating while it's held
function remap(mods, key, targetMods, targetKey) {
  const send = () => hs.eventtap.keyStroke(targetMods, targetKey)
  return hs.hotkey.bind(mods, key, send, null, send)
}


////////////////////////////////////////
// Words

const wordHotkeys = [
  remap(["alt"], "f", ["alt"], "right"),
  remap(["alt"], "b", ["alt"], "left"),
  remap(["alt", "shift"], "f", ["alt", "shift"], "right"),
  remap(["alt", "shift"], "b", ["alt", "shift"], "left"),
  remap(["alt"], "d", ["alt"], "forwarddelete"),
].filter(hotkey => hotkey !== null)

// The shell has its own bindings for these, so let them through to the terminal. Rex's Option key
// has to be set to send Alt.
function updateWordHotkeys(app) {
  const inTerminal = app?.bundleID === REX
  wordHotkeys.forEach(hotkey => inTerminal ? hotkey.disable() : hotkey.enable())
}

hs.application.on("didActivate", updateWordHotkeys)
updateWordHotkeys(hs.application.frontmost())


////////////////////////////////////////
// Pages and documents

remap(["alt"], ".", [], "pagedown")
remap(["alt"], ",", [], "pageup")
remap(["alt", "shift"], ".", ["shift"], "pagedown")
remap(["alt", "shift"], ",", ["shift"], "pageup")

remap([...MINIHYPER, "alt"], ".", ["cmd"], "down")  // end of document
remap([...MINIHYPER, "alt"], ",", ["cmd"], "up")    // start of document
