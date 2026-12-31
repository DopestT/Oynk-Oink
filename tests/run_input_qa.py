"""Run bounded headless scene QA using an existing imported playground cache.
Usage: python3 tests/run_input_qa.py /path/to/existing/godot /path/to/work/sandbox
Never starts the editor, imports assets, exports, or accesses campaign saves.
"""
import os
from pathlib import Path
import shutil
import subprocess
import sys

binary = os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
repo = Path(__file__).resolve().parents[1]
cache_source = Path(sys.argv[1]).resolve()
sandbox = Path(sys.argv[2]).resolve()
if sandbox.exists():
    raise SystemExit("Choose a new sandbox path to preserve prior evidence")
if not (cache_source / ".godot/imported").is_dir():
    raise SystemExit("Existing imported asset cache required; no auto-import")
sandbox.mkdir(parents=True)
shutil.copytree(cache_source / ".godot", sandbox / ".godot")
shutil.copytree(cache_source / "art", sandbox / "art")
for name in ["character_playground.gd", "crew_motion.gd", "character_playground.tscn"]:
    shutil.copy2(repo / "godot" / name, sandbox / name)
shutil.copy2(repo / "tests/playground_input_qa.gd", sandbox)
(sandbox / "project.godot").write_text(
    'config_version=5\n[application]\nconfig/name="OINKOYNK input QA"\n'
    '[rendering]\nrenderer/rendering_method="gl_compatibility"\n'
)
for launch in [1, 2]:
    result = subprocess.run(
        [binary, "--headless", "--path", str(sandbox), "--script",
         "res://playground_input_qa.gd"],
        capture_output=True, text=True, timeout=15,
    )
    log = result.stdout + result.stderr
    (sandbox / f"launch-{launch}.log").write_text(log)
    print(log)
    if result.returncode or "FAILURES=0" not in log or "ERROR" in log:
        raise SystemExit(f"Launch {launch} failed")
