"""Reproduce Level 1 checks on an imported Godot 4.7 project, without opening the editor."""
from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
game = root / "godot"
binary = os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
if not (game / ".godot" / "imported").is_dir():
    raise SystemExit("Import the project first with godot --headless --path godot --import")


def run(log_dir, script, fps=60, bonus=False, marker=""):
    args = [binary, "--headless", "--path", str(game), "--fixed-fps", str(fps),
            "--log-file", str(log_dir / f"{script}-{fps}-{'bonus' if bonus else 'standard'}.log"), "--script", "res://" + script]
    if bonus:
        args += ["--", "--bonus"]
    label = f"{script} @ {fps}" + (" bonus" if bonus else "")
    try:
        proc = subprocess.run(args, capture_output=True, text=True, timeout=45)
    except subprocess.TimeoutExpired:
        print("TIMEOUT", label)
        return False
    result = proc.stdout + proc.stderr
    ok = (proc.returncode == 0 and marker in result and
          not any(term in result for term in ["ERROR:", "WARNING:", "FAIL "]))
    print("PASS" if ok else "FAIL", label, flush=True)
    if not ok:
        print(result)
    return ok


if __name__ == "__main__":
    log_dir = Path(tempfile.mkdtemp(prefix="power-plant-qa-"))
    print(f"Godot logs in {log_dir}")
    runs = [run(log_dir, script.name) for script in sorted(game.glob("*_audit.gd"))]
    runs.append(run(log_dir, "power_plant_playthrough.gd", marker="DONE=true"))
    runs.append(run(log_dir, "power_plant_recovery_test.gd", marker="RECOVERY_CHECKS=29 FAILURES=0"))
    for bonus in (False, True):
        for fps in (30, 60, 120):
            runs.append(run(log_dir, "power_plant_route_test.gd", fps, bonus, "ROUTE_FAILURES=0"))
    print(f"Passed {sum(runs)} of {len(runs)} runs")
    sys.exit(0 if all(runs) else 1)
