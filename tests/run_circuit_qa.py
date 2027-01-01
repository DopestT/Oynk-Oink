"""Run Oynkopolis checks on an imported checkout, with isolated test saves."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "godot"
BINARY = os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"


def main():
    logs = Path(tempfile.mkdtemp(prefix="circuit-tests-"))
    print("Evidence", logs, flush=True)
    failed = []

    def check(tag, cmd, expected, rate=60, limit=300):
        try:
            p = subprocess.run(cmd, cwd=ROOT, env={**os.environ, "OINK_HZ": str(rate)},
                               text=True, capture_output=True, timeout=limit)
            out = p.stdout + p.stderr
            (logs / (tag + ".txt")).write_text(out)
            ok = (p.returncode == 0 and expected in out and
                  all(key not in out for key in ["ERROR:", "WARNING:", "FAIL ", "TIMEOUT"]))
        except subprocess.TimeoutExpired:
            out, ok = "Timeout", False
        print("PASS" if ok else "FAIL", tag, flush=True)
        if not ok:
            print(out[-1200:], flush=True)
            failed.append(tag)

    check("power-plant", [sys.executable, "tests/run_power_plant_qa.py"], "Passed 25 of 25 runs", limit=900)
    check("trilogy", [sys.executable, "tests/run_three_qa.py"], "Passed 16 of 16 runs", limit=1500)
    check("input", [sys.executable, "tests/run_input_qa.py", str(GAME), str(logs/"controller")], "FAILURES=0")
    for rate in (30, 60, 120):
        for script, expected in [
            ("showcase/motion_test", "MOTION_FAILURES=0"),
            ("three/precision", "PRECISION_FAILURES=0"),
            ("three/quality", "QUALITY_FAILURES=0"),
            ("showcase/acceptance", "ACCEPTANCE_FAILURES=0"),
        ]:
            check(script.split("/")[-1]+f"-{rate}",
                  [BINARY, "--headless", "--path", str(GAME), "--fixed-fps", str(rate),
                   "--script", "res://"+script+".gd", "--quit-after", str(rate*300), "--", "--bonus"],
                  expected, rate)
    check("touch", [BINARY, "--headless", "--path", str(GAME), "--fixed-fps", "60", "--script",
                    "res://showcase/touch_test.gd", "--quit-after", "1600"], "TOUCH_FAILURES=0")
    for level in ["plant", "alley", "rush", "festival"]:
        for flags in ([], ["--bonus"]):
            check(level+"-rebuilt"+"".join(flags), [BINARY, "--headless", "--path", str(GAME), "--fixed-fps", "60", "--script",
                  f"res://three/{level}_run_route.gd", "--quit-after", "9000", "--", *flags], "RUN_FAILURES=0")
    for flags in ([], ["--bonus"]):
        check("runner"+"".join(flags), [BINARY, "--headless", "--path", str(GAME), "--fixed-fps", "60", "--script",
              "res://three/plant_runner_route.gd", "--quit-after", "9000", "--", *flags], "RUN_FAILURES=0")
    check("runner-specials", [BINARY, "--headless", "--path", str(GAME), "--fixed-fps", "60", "--script",
          "res://three/runner_specials_reel.gd", "--quit-after", "4000"], "REEL_FAILURES=0")
    check("runner-touch", [BINARY, "--headless", "--path", str(GAME), "--fixed-fps", "60", "--script",
          "res://three/runner_touch_test.gd", "--quit-after", "1200"], "TOUCH_FAILURES=0")
    if failed:
        raise SystemExit("Failed " + ", ".join(failed))
    print("Verified 68 runs (25 classic plant, 16 tour, 2 input, 3 motion, 3 precision, 3 quality, 3 campaign, 1 touch, 8 rebuilt levels, 4 runner)")


if __name__ == "__main__":
    main()
