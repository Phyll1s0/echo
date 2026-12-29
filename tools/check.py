"""Run the campaign oracle and actual Godot tests. Pass --visual for rendered QA."""
import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument("--visual", action="store_true")
args = parser.parse_args()
godot = str(root / "tools/godot") if os.name == "posix" else os.environ.get("GODOT") or shutil.which("godot") or shutil.which("godot4")
if not godot:
    raise SystemExit("Godot 4.8 is required.")


def run(command, marker=None):
    result = subprocess.run(command, cwd=root, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, timeout=120)
    output = result.stdout
    if marker or result.returncode or "ERROR:" in output:
        print(output.strip())
    if result.returncode or "ERROR:" in output or (marker and marker not in output):
        raise SystemExit(1)


run([sys.executable, "tools/verify_levels.py"], "X08 Astrolabe")
run([sys.executable, "tools/verify_copy.py"], "ECHO copy:")
run([godot, "--headless", "--editor", "--import", "--path", "."])
run([godot, "--headless", "--path", ".", "--script", "tests/test_rules.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_transport.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_projections.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_redesign.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_hints.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_progress.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_entrances.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_timeline_rules.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_atmosphere.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_timeline.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_inspection.gd"], "0 failures.")
ui_args = ([godot] if args.visual else [godot, "--headless"]) + [
    "--path", ".", "--script", "tests/test_ui.gd"]
if args.visual:
    ui_args += ["--", "--capture"]
run(ui_args, "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_guides.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_chapters.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_composition.gd"], "0 failures.")
run([godot, "--headless", "--path", ".", "--script", "tests/test_mobile.gd"], "0 failures.")
print("All ECHO checks passed.")
