"""Build a private, self-contained Oynkopolis .app from the local Godot 4.7.2 macOS template."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "godot"
RUNTIME = """character_playground.gd crew_motion.gd environment_lab.gd power_plant_audio.gd
power_plant_hud.gd power_plant_yard.gd power_plant_deck.gdshader power_plant_run.gd
game/art.gd game/kick_impact.gd game/show_fx.gd
three/alley.gd three/alley.tscn three/plant.gd three/plant.tscn three/rush.gd
three/rush.tscn three/city.gd three/hud.gd three/tour.gd three/course.gd
showcase/touch_pad.gd showcase/circuit.gd showcase/terminal.gd showcase/terminal.tscn showcase/design.gd
""".split()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("template", type=Path, help="macos.zip from the official export templates")
    parser.add_argument("output", type=Path, help="New staging directory outside the repository")
    opts = parser.parse_args()
    godot = os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
    version = subprocess.check_output([godot, "--version"], text=True).strip()
    if not version.startswith("4.7.2.stable"):
        raise SystemExit("This build uses Godot 4.7.2 stable.")
    template = opts.template.resolve(strict=True)
    with zipfile.ZipFile(template) as archive:
        if "macos_template.app/Contents/MacOS/godot_macos_release.universal" not in archive.namelist():
            raise SystemExit("Missing universal Mac release runtime")
    dest = opts.output.resolve()
    if dest.is_relative_to(ROOT) or dest.exists():
        raise SystemExit("Use a fresh output directory outside the checkout.")
    dest.mkdir(parents=True)
    game = dest / "game"
    game.mkdir()

    def run(name, *cmd, **kwargs):
        log = dest / (name + ".log")
        with log.open("w") as f:
            proc = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=170, **kwargs)
        report = log.read_text(errors="replace")
        if proc.returncode or "ERROR:" in report or "SCRIPT ERROR" in report:
            raise SystemExit(name + " failed\n" + report[-2500:])
        print(name, "passed", flush=True)

    # Only package the playable scenes. Leave the older campaign, its autoloads,
    # tools and all test harnesses in the development tree.
    models = sorted((SRC / "art").glob("*.glb"))
    if len(models) != 8:
        raise SystemExit("Expected the original eight character models.")
    assets = models + [SRC / "showcase" / f"track{n}.wav" for n in range(5)]
    files = [SRC / name for name in RUNTIME] + assets + [Path(str(p)+".import") for p in assets]
    for p in files:
        out = game / p.relative_to(SRC)
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(p, out)
    settings = (SRC / "project.godot").read_text().splitlines()
    lines = [s for s in settings if not s.startswith(("StoryReplay=", "ChapterReplay=", "ExportFrame="))]
    lines.extend(["", "textures/vram_compression/import_etc2_astc=true"])
    (game / "project.godot").write_text("\n".join(lines) + "\n")
    run("import", godot, "--headless", "--single-threaded-scene", "--path", str(game), "--import")
    (game / "export_presets.cfg").write_text(f'''[preset.0]

name="Oynkopolis"
platform="macOS"
runnable=true
advanced_options=true
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path=""
script_export_mode=2
encrypt_pck=false
encrypt_directory=false

[preset.0.options]

custom_template/debug={json.dumps(str(template))}
custom_template/release={json.dumps(str(template))}
binary_format/architecture="universal"
application/bundle_identifier="com.oinkoynk.oynkopolis"
application/icon="res://crew.png"
application/short_version="1.0.0"
application/version="1.0.0"
application/app_category="Games"
codesign/codesign=1
notarization/notarization=0
''')
    # Render Oynk from the same GLB the game loads.
    run("icon", godot, "--path", str(game), "--windowed", "--resolution", "360x260",
        "--position", "2400,1000", "--disable-vsync", "--fixed-fps", "30", "--quit-after", "25",
        "--script", str(ROOT / "tools/render_icon.gd"), env={**os.environ, "OINK_ICON": str(game / "crew.png")})
    if not (game / "crew.png").is_file():
        raise SystemExit("Icon render failed")
    run("reimport", godot, "--headless", "--single-threaded-scene", "--path", str(game), "--import")
    app = dest / "OINKOYNK.app"
    run("export", godot, "--headless", "--single-threaded-scene", "--path", str(game), "--export-release", "Oynkopolis", str(app))
    run("signature", "/usr/bin/codesign", "--verify", "--deep", "--strict", str(app))
    print(app)


if __name__ == "__main__":
    main()
