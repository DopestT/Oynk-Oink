# Playground input reset — 2026-12-11

Branch: fix/playground-input-reset. Local only; no push, public main or production change.

Baseline: ca4632014c25df095d25060b6dbce91be3a3184c plus inspected untracked playground snapshot preserved in 8ee948d. Snapshot script SHA-256 ed4e99d004d67595fb19f4c4ded51419098070cf2db65365b6af5178cb64b562. This snapshot is from the active original checkout, not a promotion of the separate Dec 10 private ability packs.

Change: clear touch direction, sprint state and pressed control visuals when selecting a pig, resetting the ball, losing application focus or pausing. Existing movement speed, physical keyboard controls, eight models, signature animations and ability implementations are preserved.

Coordination: original checkout has eight modified import files and untracked playground/audits/story. Godot PID 22744 is running environment_lab from that checkout; Claude PID 2033 has cwd /Users/kevinhewitt. No exclusive editing lease was established there. All edits are in a separately attached worktree; original source snapshots hash-identical after edits. Existing processes left running.

## Drift check

Before and after: canonical Notion page 424c96f0-63c3-812c-bbf3-d981d8af26b1 consulted. Oynk, Porkchop, Glitch, Penny, Snort, Truffle, Nibbles, Grumble unchanged. Entire play_action function byte-identical to baseline. No model, animation, palette, role, story, save, campaign or boot changes. Visual identity acceptance remains unverified; headless tests cannot establish visual quality.

## Evidence

- Baseline actual scene: held-input switch, Reset Ball and focus-loss all left movement active (three reproduced failures).
- Focused actual-script tests: five checks passed (fresh state, reset plus UI, focus loss, app pause, ball retry).
- Actual scene with existing imported models: 28 checks passed per fresh process, covering normal launch, all eight held-input switches, all eight normal movements and signature animation playback, retry, focus loss and scene recreation. Two fresh processes passed, then the committed reproduction runner passed twice.
- git diff --check passed. Original playground snapshot hashes unchanged.
- Headless tests execute actual scene code, animations and movement; they are not visual/manual/device playthroughs. Coffee completion, real pointer/touch delivery and physical iPhone acceptance were not tested here.

## Resource boundary and reproduction

Free disk initially 5.3 GiB, final 5,461,220 KiB (5.21 GiB); memory 31% free at inspection. Below the 10 GiB heavy-job floor. No editor imports, asset regeneration, build or export. Each isolated runtime sandbox reused about 22.6 MB of existing source/cache; headless tests were sequential and bounded to 15 seconds per process. No files deleted and no unrelated processes stopped. Heavy builds remain blocked until sufficient safely available storage and shared job admission are verified.

From this branch, with Godot 4.7.2 available:

```sh
python3 tests/run_input_qa.py /Users/kevinhewitt/oynk-work/Oynk-Oink/godot /path/to/new/work/sandbox
```

The runner requires existing imports, refuses an existing sandbox, never invokes editor/import/export, and records launch-1.log and launch-2.log. Next gate: visual normal/retry/relaunch playthrough in the isolated scene when resources permit; keep original checkout unchanged until integration is coordinated.
