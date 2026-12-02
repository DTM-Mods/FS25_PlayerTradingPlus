"""Runs every offline test of Player Trading+. No game needed.

    pip install lupa
    python tests/run_all.py            exit code 0 = all passed   (-v: print every check)

Each Lua test file (tests/*.lua except stubs.lua, helpers.lua and print_details.lua) runs in a fresh Lua 5.1 state
(lupa): the engine stand-ins of tests/stubs.lua, then the mod's real scripts in modDesc.xml order, then
tests/helpers.lua, then the test. The Python checks in tests/test_package.py read the shipped XML and Lua files.
Every check message starts with the IDs of the requirements it tests (docs/specs, e.g. "INV-020 ...").

PTP_MOD_DIR=<folder> runs the tests against another copy of the mod (used for the mutation check).
"""
import os
import pathlib
import re
import sys
import xml.etree.ElementTree as ET

sys.dont_write_bytecode = True  # no __pycache__ in the repo

HERE = pathlib.Path(__file__).resolve().parent
MOD = pathlib.Path(os.environ.get("PTP_MOD_DIR") or HERE.parent).resolve()
sys.path.insert(0, str(HERE))

try:
    import lupa.lua51 as lua51
    LuaRuntime = lua51.LuaRuntime
except ImportError:  # older lupa without the bundled Lua 5.1
    import lupa
    LuaRuntime = lupa.LuaRuntime

VERBOSE = "-v" in sys.argv
NOT_TESTS = {"stubs.lua", "helpers.lua", "print_details.lua"}
# GIANTS' Lua knows `continue`; same replacement as .github/ci/fs25_mod.py (keeps the line numbers)
CONTINUE_RE = re.compile(r"(?<![\w.:'\"])continue(?![\w])")


def mod_scripts():
    """The mod's scripts in the order the game loads them: extraSourceFiles, then the placeable specializations."""
    root = ET.parse(MOD / "modDesc.xml").getroot()
    files = [e.get("filename") for e in root.iter("sourceFile")]
    files += [e.get("filename") for e in root.iter("specialization") if e.get("filename") and e.get("className")]
    return files


def english_texts():
    root = ET.parse(MOD / "modDesc.xml").getroot()
    return {e.get("name"): e.findtext("en") for e in root.find("l10n").iter("text")}


def new_lua(lines):
    """A fresh Lua state with the stubs, the mod and the helpers loaded; everything printed goes to `lines`."""
    lua = LuaRuntime(unpack_returned_tuples=True)
    runner = lua.execute("return function(s, n) local f, e = loadstring(s, n) if not f then error(e, 0) end return f() end")
    g = lua.globals()
    g.print = lambda *a: lines.append(" ".join(str(x) for x in a))
    g.UWM_TEXTS = lua.table_from(english_texts())
    g.MOD_DIR = str(MOD).replace("\\", "/")

    def run(path, text=None):
        src = text if text is not None else path.read_text(encoding="utf-8")
        return runner(CONTINUE_RE.sub("do end", src), "@" + path.name)

    run(HERE / "stubs.lua")
    for rel in mod_scripts():
        run(MOD / rel)
    g.VERBOSE = VERBOSE
    run(HERE / "helpers.lua")
    return lua, run


def run_lua_test(path):
    out, lines = [], []
    try:
        lua, run = new_lua(lines)
        failed = run(path)
        for line in lines:
            if line.startswith("FAIL") or (VERBOSE and line.startswith("PASS")):
                out.append(line)
        passed = sum(1 for line in lines if line.startswith("PASS"))
        failed = int(failed or 0)
        return passed, failed, out
    except Exception as e:  # a Lua error in the mod or the test is a failed test too
        passed = sum(1 for line in lines if line.startswith("PASS"))
        fails = [line for line in lines if line.startswith("FAIL")]
        return passed, len(fails) + 1, fails + [f"FAIL {path.name} stopped: {e}"]


def main():
    total_passed = total_failed = 0
    tests = sorted(p for p in HERE.glob("*.lua") if p.name not in NOT_TESTS)
    for path in tests:
        passed, failed, out = run_lua_test(path)
        for line in out:
            print("  " + line)
        print(f"{'ok  ' if failed == 0 else 'FAIL'}  {path.name}: {passed} passed, {failed} failed")
        total_passed += passed
        total_failed += failed

    import test_package
    passed, failed, out = test_package.run(MOD, VERBOSE)
    for line in out:
        print("  " + line)
    print(f"{'ok  ' if failed == 0 else 'FAIL'}  test_package.py: {passed} passed, {failed} failed")
    total_passed += passed
    total_failed += failed

    print(f"\n{total_passed} checks passed, {total_failed} failed")
    return 1 if total_failed else 0


if __name__ == "__main__":
    sys.exit(main())
