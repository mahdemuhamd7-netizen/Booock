#!/usr/bin/env python3
"""Finds every test, runs each part of it by itself, and says what really came of it.

  python3 tests/run_all.py                 everything, four at a time
  python3 tests/run_all.py book2 book3     some groups: book1 to book18, and game for all the rest
  python3 tests/run_all.py --list          the groups, as the build asks for them
  python3 tests/run_all.py --report DIR    one table out of the results of many machines; a test with none has failed
  python3 tests/run_all.py --self-test     broken tests made on purpose: each must be called failed

A part passes only if the engine ends by itself with 0, counted at least one check and no failed one, and met no script
error. A test's checks together must be as many as PROJECT_STATUS.md says, so none is lost without a word.
GODOT is the engine, OUT where the logs go (build/tests)."""
import concurrent.futures as cf, glob, json, os, re, subprocess, sys, tempfile, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.environ.get("GODOT", "godot")
OUT = os.path.abspath(os.environ.get("OUT", os.path.join(ROOT, "build", "tests")))
LIMIT = 600             # seconds for one part: a test that breaks in the middle never ends by itself
HALLS = [str(k) for k in range(7)]
PARTS = {"test_book5": ["rules", "side"] + HALLS, "test_layout": list("0123"), "test_worlds": [str(k) for k in range(1, 19)]}
for _b in range(6, 16):
    PARTS["test_book%d" % _b] = ["rules", "side", "ending"] + HALLS
PARTS["test_book6"].remove("ending")        # its end is played with its last hall
for _b in (16, 17, 18):
    PARTS["test_book%d" % _b] = ["rules", "side", "ending"] + HALLS + ["7"]
PARTS["test_book18"] += ["keeper", "blows", "heart", "planted", "fight0", "fight1", "fight2", "fight3"]


def find():
    """group -> the tests in it, in turn; a pair that hands a save over is one"""
    names = {os.path.basename(p)[:-3] for p in glob.glob(ROOT + "/tests/test_*.gd")} | {"run_tests"}
    lost = [b for b in range(1, 19) if "test_book%d" % b not in names]
    if lost:
        sys.exit("no test for book %s" % lost)
    groups = {"book%d" % b: [["test_book%d" % b]] for b in range(1, 19)}
    rest = sorted(names - {"test_book%d" % b for b in range(1, 19)} - {"test_restart_b"})
    groups["game"] = [[t, "test_restart_b"] if t == "test_restart_a" else [t] for t in rest]
    return groups


def judge(code, text):
    """(passed, why it failed or "")"""
    ends = re.findall(r"(\d+) passed, (\d+) failed|passed=(\d+) failed=(\d+)", text)
    passed, failed = [int(x) for x in ends[-1] if x] if ends else (0, 0)
    wrong = len(re.findall(r"^FAIL", text, re.M))
    broken = len(re.findall(r"SCRIPT ERROR|Parse Error", text))
    why = ["did not end in %d s" % LIMIT] if code is None else ["exit %d" % code] if code else []
    if failed or wrong:
        why.append("%d failed" % max(failed, wrong))
    if broken:
        why.append("%d script errors" % broken)
    if not ends:
        why.append("gave no result")
    elif not passed:
        why.append("checked nothing")
    return passed, ", ".join(why)


def run(chain, part, path=None):
    out = []
    with tempfile.TemporaryDirectory() as home:         # each with saves of its own
        for t in chain:
            env = dict(os.environ, XDG_DATA_HOME=home, ONLY=part)
            began, code = time.time(), None
            name = t + ("." + part if part else "")
            log = os.path.join(OUT, name + ".log")
            with open(log, "w") as f:
                try:
                    code = subprocess.run([GODOT, "--headless", "--path", ROOT, "--fixed-fps", "60", "-s", path or "tests/%s.gd" % t],
                                          env=env, stdout=f, stderr=subprocess.STDOUT, timeout=LIMIT).returncode
                except subprocess.TimeoutExpired:
                    pass
            text = open(log, errors="replace").read()
            passed, why = judge(code, text)
            out.append({"test": t, "part": part, "passed": passed, "why": why, "secs": round(time.time() - began)})
            print("%-4s %-22s %4d checks  %3d s  %s" % ("FAIL" if why else "ok", name, passed, out[-1]["secs"], why), flush=True)
            if why:
                bad = [l for l in text.splitlines() if re.search(r"^FAIL|SCRIPT ERROR|Parse Error|^ +at: ", l)]
                print("\n".join("     " + l for l in (bad or text.splitlines()[-15:])[:40]), flush=True)
    return out


def told():
    """how many checks PROJECT_STATUS.md says each test has"""
    text = open(ROOT + "/PROJECT_STATUS.md").read()
    return {t: int(n) for t, n in re.findall(r"^\| `(\w+)` \| \w+ \| (\d+) \|", text, re.M)}


def table(results, groups):
    want, bad, rows = told(), 0, []
    for g, chains in groups.items():
        for t in [t for c in chains for t in c]:
            mine = [r for r in results if r["test"] == t]
            why = ["%s: %s" % (r["part"] or "all", r["why"]) for r in mine if r["why"]]
            lost = [p for p in PARTS.get(t, [""]) if p not in [r["part"] for r in mine]]
            if lost:
                why.append("NOT RUN %s" % " ".join(lost))
            n = sum(r["passed"] for r in mine)
            if not why and t != "test_docs" and n != want.get(t):        # that one counts itself with the documents
                why.append("%d checks, but PROJECT_STATUS.md says %s" % (n, want.get(t)))
            bad += bool(why)
            rows.append("| %s | %s | %d | %s |" % (g, t, n, "**FAILED** " + "; ".join(why) if why else "passed"))
    text = "| Group | Test | Checks passed | Result |\n|---|---|---|---|\n%s\n\n%d tests, %d failed, %d checks passed" % (
        "\n".join(rows), len(rows), bad, sum(r["passed"] for r in results))
    print("\n" + text)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        open(os.environ["GITHUB_STEP_SUMMARY"], "a").write(text + "\n")
    return bad


def self_test():
    global LIMIT
    LIMIT = 15
    head = "extends SceneTree\nfunc _initialize():\n"
    cases = {"good": (head + '\tprint("3 passed, 0 failed")\n\tquit()\n', ""),
             "fails": (head + '\tprint("FAIL it")\n\tprint("2 passed, 1 failed")\n\tquit(1)\n', "exit 1"),
             "fails_but_exits_well": (head + '\tprint("2 passed, 1 failed")\n\tquit()\n', "1 failed"),
             "error_in_the_middle": (head + "\tvar x = null\n\tx.nothing()\n\tquit()\n", "did not end"),
             "error_gone_over": (head + '\t_half()\n\tprint("3 passed, 0 failed")\n\tquit()\nfunc _half():\n\tvar x = null\n\tx.nothing()\n', "script error"),
             "cannot_be_read": ("extends SceneTree\nfunc (\n", "exit 1"),
             "checks_nothing": (head + '\tprint("0 passed, 0 failed")\n\tquit()\n', "checked nothing"),
             "says_nothing": (head + "\tquit()\n", "gave no result"),
             "falls_over": (head + '\tprint("3 passed, 0 failed")\n\tOS.crash("on purpose")\n', "exit")}
    wrong = []
    with tempfile.TemporaryDirectory() as d:
        for name, (code, want) in cases.items():
            p = os.path.join(d, name + ".gd")
            open(p, "w").write(code)
            why = run([name], "", p)[0]["why"]
            if (want not in why) if want else why:
                wrong.append((name, want, why))
    one = [["test_book1"], ["test_book2"]]
    n = told()["test_book1"]
    done = {"test": "test_book1", "part": "", "passed": n, "why": ""}
    if table([done], {"x": one[:1]}) != 0 or table([done], {"x": one}) != 1 or table([dict(done, passed=n - 1)], {"x": one[:1]}) != 1:
        wrong.append("the table")
    print("\nself-test: %s" % (wrong or "every broken test was called failed"))
    return len(wrong)


def main(args):
    groups = find()
    os.makedirs(OUT, exist_ok=True)
    if args == ["--list"]:
        print(json.dumps(list(groups)))
        return 0
    if args == ["--self-test"]:
        return self_test()
    if args[:1] == ["--report"]:
        found = glob.glob(args[1] + "/**/results-*.json", recursive=True)
        return table([r for p in found for r in json.load(open(p))], groups)
    groups = {g: groups[g] for g in args or groups}
    todo = [(c, p) for cs in groups.values() for c in cs for p in PARTS.get(c[0], [""])]
    with cf.ThreadPoolExecutor(int(os.environ.get("JOBS", 4))) as pool:
        results = [r for rs in pool.map(lambda a: run(*a), todo) for r in rs]
    json.dump(results, open(os.path.join(OUT, "results-%s.json" % "-".join(args or ["all"])), "w"))
    return table(results, groups)


if __name__ == "__main__":
    sys.exit(1 if main(sys.argv[1:]) else 0)
