"""Exercise the four-level playtest at several frame rates on an imported Godot checkout."""
from pathlib import Path
import shutil, os, subprocess, sys, tempfile

game = Path(__file__).resolve().parents[1] / "godot"
binary = os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
logs = Path(tempfile.mkdtemp(prefix="oynkopolis-"))
print("Test logs", logs, flush=True)


def run(script, fps, extra, success):
    name = f"{script}-{fps}" + "".join(extra)
    cmd = [binary, "--headless", "--fixed-fps", str(fps), "--path", str(game),
           "--log-file", str(logs / (name + ".log")), "--script", f"res://three/{script}.gd",
           "--quit-after", str(fps * 300), "--", *extra]
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=200)
    except subprocess.TimeoutExpired:
        print("TIMEOUT", name)
        return False
    out = proc.stdout + proc.stderr
    (logs / (name + ".txt")).write_text(out)
    passed = (proc.returncode==0 and success in out and
              not any(term in out for term in ["ERROR:", "WARNING:", "FAIL "]))
    print("PASS" if passed else "FAIL", name, flush=True)
    if not passed:
        print(out[-1700:],flush=True)
    return passed


if __name__ == "__main__":
    results = [run("route", rate, flags, "TOUR_FAILURES=0") for rate in (30,60,120)
               for flags in ([],["--bonus"])]
    for shortcut in ["--plant","--alley","--rush","--festival",
                     "--classic","--classic-alley","--classic-rush","--classic-festival"]:
        results.append(run("route",60,[shortcut,"--bonus"],"TOUR_FAILURES=0"))
    results.append(run("route",60,["--classic"],"TOUR_FAILURES=0"))
    results.append(run("recovery",60,[],"RECOVERY_FAILURES=0"))
    print(f"Passed {sum(results)} of {len(results)} runs")
    sys.exit(0 if all(results) else 1)
