import bassy

echo "Testing program names and state carried to a new version"
block:
  const
    First = """
DIM memo(4)
DIM tags$(2)
DATA table = 1, 2, 3
ticks = ticks + 1
ratio = 0.5
memo(2) = memo(2) + 7
note$ = "first"
tags$(1) = "kept"
gone = 9
"""
    Second = """
DIM memo(8)
DIM tags$(2)
DATA table = 4, 5, 6
ticks = ticks + 1
half = ratio
memo(2) = memo(2) + 1
seen$ = note$
added = added + 1
"""
  let first = compile(First)
  var names, arrays: seq[string]
  for name in first.globalNames:
    names.add name
  for name in first.arrayNames:
    arrays.add name
  doAssert names == @["ticks", "ratio", "note$", "gone"], $names
  doAssert arrays == @["memo", "tags$", "table"], $arrays

  var old = initRuntime(first)
  discard old.run()
  old.restart()
  discard old.run()
  doAssert old.program == first and old.getGlobal("ticks") == 2

  # The new version starts with what the old one knew, by name.
  var fresh = initRuntime(compile(Second))
  doAssert fresh.carryState(old) == 5 # ticks, ratio, note$, memo, tags$.
  doAssert fresh.getGlobal("ticks") == 2
  doAssert fresh.getGlobalValue("ratio").kind == FixedValue
  doAssert fresh.getStringGlobal("note$") == "first"
  doAssert fresh.getArray("memo", 2) == 14 and fresh.getArray("memo", 7) == 0
  doAssert fresh.getStringArray("tags$", 1) == "kept"
  # DATA is the new program's own, and so is what only it declares.
  doAssert fresh.getArray("table", 0) == 4
  doAssert fresh.getGlobal("added") == 0
  discard fresh.run()
  doAssert fresh.getGlobal("ticks") == 3 and fresh.getGlobal("added") == 1
  doAssert fresh.getArray("memo", 2) == 15
  doAssert fresh.getStringGlobal("seen$") == "first"
  # The old runtime is untouched, and strings survive a restart of the new.
  doAssert old.getGlobal("ticks") == 2 and old.getArray("memo", 2) == 14
  fresh.restart()
  discard fresh.run()
  doAssert fresh.getStringGlobal("note$") == "first" and
    fresh.getStringArray("tags$", 1) == "kept"

  # A longer array is cut to the shorter one.
  var short = initRuntime(compile("DIM memo(1)\nmemo(0) = memo(0)\n"))
  doAssert short.carryState(fresh) == 1 and short.getArray("memo", 1) == 0
