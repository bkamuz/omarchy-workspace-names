// Unit tests for names-model.js — run with: node tests/test-names-model.js
const assert = require("assert")
const Names = require("../names-model.js")

let passed = 0
let failed = 0
function test(name, fn) {
  try {
    fn()
    passed++
    console.log("  ok  - " + name)
  } catch (e) {
    failed++
    console.log("  FAIL - " + name)
    console.log("       " + e.message)
  }
}

test("slotOf maps Hyprland ids onto the 1-10 labels", function () {
  assert.strictEqual(Names.slotOf(1), 1)
  assert.strictEqual(Names.slotOf(10), 10)
  assert.strictEqual(Names.slotOf(11), 1)
  assert.strictEqual(Names.slotOf(0), 0)
  assert.strictEqual(Names.slotOf(-3), 0)
})

test("sanitizeName trims, collapses space, and caps length", function () {
  assert.strictEqual(Names.sanitizeName("  Work   desk  "), "Work desk")
  assert.strictEqual(Names.sanitizeName("a".repeat(40)).length, Names.MAX_NAME_LENGTH)
  assert.strictEqual(Names.sanitizeName("ok\nname"), "okname")
  assert.strictEqual(Names.sanitizeName(null), "")
})

test("neutralizeMarkup keeps markup-shaped names from becoming tags", function () {
  var raw = '<img src="https://example.invalid/tracker">'
  var safe = Names.neutralizeMarkup(raw)
  assert.strictEqual(safe.indexOf("<"), -1)
  assert.strictEqual(safe.indexOf(">"), -1)
  assert.ok(safe.indexOf("img src=") !== -1)
})

test("parseStore drops junk, empty names, and oversized files", function () {
  assert.deepStrictEqual(Names.parseStore("not json"), {})
  assert.deepStrictEqual(Names.parseStore("[]"), {})
  assert.deepStrictEqual(Names.parseStore('{"1":"  Mail  ","x":"nope","2":""}'), { "1": "Mail" })
  assert.deepStrictEqual(Names.parseStore("x".repeat(Names.MAX_STORE_CHARS + 1)), {})
})

test("parseStore keeps at most MAX_ENTRIES names", function () {
  var input = {}
  for (var i = 1; i <= Names.MAX_ENTRIES + 5; i++) input[String(i)] = "N" + i
  var parsed = Names.parseStore(JSON.stringify(input))
  assert.strictEqual(Object.keys(parsed).length, Names.MAX_ENTRIES)
})

test("withName writes, replaces, and clears a name", function () {
  var names = Names.withName({}, 3, " Code ")
  assert.strictEqual(Names.nameFor(names, 3), "Code")
  names = Names.withName(names, 3, "")
  assert.strictEqual(Names.nameFor(names, 3), "")
})

test("displayName prefers a stored name, otherwise the fallback", function () {
  assert.strictEqual(Names.displayName({ "1": "Mail" }, 1, "Desktop 1"), "Mail")
  assert.strictEqual(Names.displayName({}, 1, "Desktop 1"), "Desktop 1")
})

test("serializeStore round-trips a sanitized map", function () {
  var text = Names.serializeStore({ "2": "  Chat  ", "bad": "x" })
  assert.deepStrictEqual(Names.parseStore(text), { "2": "Chat" })
})

if (failed) {
  console.log(failed + " failed, " + passed + " passed")
  process.exit(1)
}
console.log(passed + " passed")
