// Shared by the other config files

// Physical Left Ctrl, which kanata turns into Ctrl+Cmd (see ~/.config/kanata/kanata.kbd)
const MINIHYPER = ["ctrl", "cmd"]

const REX = "com.superlogical.rex"

// Choose one of an app's menu items, or send its shortcut if the item can't be found. Neither
// brings the app forward.
function runCommand(app, { menu, shortcut: [mods, key] }) {
  if (!app.selectMenuItemByPath(menu)) hs.eventtap.keyStroke(mods, key, app)
}

module.exports = { MINIHYPER, REX, runCommand }
