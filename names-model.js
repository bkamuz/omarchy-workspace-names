// Workspace display names for the bar. Hyprland keeps the numeric ids Omarchy
// uses for switching, so names live in a separate store keyed by those ids.
//
// Plain ECMAScript: QML imports this as `import "names-model.js" as Names`,
// Node tests require() the same file.

var MAX_NAME_LENGTH = 32
var MAX_ENTRIES = 64
var MAX_STORE_CHARS = 8192
var SLOTS = 10

function slotOf(id) {
  var n = Number(id)
  if (!isFinite(n) || n < 1) return 0
  return (Math.floor(n) - 1) % SLOTS + 1
}

function sanitizeName(value) {
  var text = String(value === undefined || value === null ? "" : value)
  text = text.replace(/[\u0000-\u001F\u007F]/g, "")
  text = text.replace(/\s+/g, " ").trim()
  if (text.length > MAX_NAME_LENGTH) text = text.slice(0, MAX_NAME_LENGTH)
  return text
}

// Tooltip and other Omarchy-owned sinks may treat markup as rich text. Angle
// brackets in a name would be enough to start a tag, so they are swapped for
// lookalikes before the string leaves the plugin.
function neutralizeMarkup(value) {
  return String(value === undefined || value === null ? "" : value)
    .replace(/</g, "‹")
    .replace(/>/g, "›")
}

function parseStore(raw) {
  var text = String(raw === undefined || raw === null ? "" : raw)
  if (text.length > MAX_STORE_CHARS) return {}
  var parsed
  try {
    parsed = JSON.parse(text || "{}")
  } catch (e) {
    return {}
  }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) return {}

  var names = {}
  var keys = Object.keys(parsed)
  var kept = 0
  for (var i = 0; i < keys.length; i++) {
    if (kept >= MAX_ENTRIES) break
    var key = String(keys[i])
    if (!/^[1-9][0-9]{0,5}$/.test(key)) continue
    var name = sanitizeName(parsed[keys[i]])
    if (name === "") continue
    names[key] = name
    kept++
  }
  return names
}

function serializeStore(names) {
  var clean = parseStore(JSON.stringify(names && typeof names === "object" ? names : {}))
  return JSON.stringify(clean) + "\n"
}

function nameFor(names, id) {
  if (!names || typeof names !== "object") return ""
  var key = String(id)
  return sanitizeName(names[key])
}

function withName(names, id, value) {
  var next = parseStore(JSON.stringify(names && typeof names === "object" ? names : {}))
  var key = String(id)
  if (!/^[1-9][0-9]{0,5}$/.test(key)) return next
  var name = sanitizeName(value)
  if (name === "") delete next[key]
  else next[key] = name
  return parseStore(JSON.stringify(next))
}

function displayName(names, id, fallback) {
  var custom = nameFor(names, id)
  if (custom !== "") return custom
  return sanitizeName(fallback)
}

if (typeof module !== "undefined") {
  module.exports = {
    MAX_NAME_LENGTH: MAX_NAME_LENGTH,
    MAX_ENTRIES: MAX_ENTRIES,
    MAX_STORE_CHARS: MAX_STORE_CHARS,
    slotOf: slotOf,
    sanitizeName: sanitizeName,
    neutralizeMarkup: neutralizeMarkup,
    parseStore: parseStore,
    serializeStore: serializeStore,
    nameFor: nameFor,
    withName: withName,
    displayName: displayName
  }
}
