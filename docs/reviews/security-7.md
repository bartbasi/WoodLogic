# Security and privacy review 7: the skill ladder

**Summary: 0 Critical, 0 High, 0 Medium, 0 Low, 3 Notes. Verdict: OK to release**, on the
condition in Note 3 (ship only a release build made by tools/build/android-release.sh, never the
debug or timing APK). The queue dots addendum at the end adds no finding and does not change the
verdict. The release build has not been made yet; it will be made by tools/build/android-release.sh
only after Bart says so.

Reviewed: the local branch `difficulty-ladder` at 9a2d4ee against `main` (five commits, 92 files,
`git diff main...difficulty-ladder`), plus build/woodlogic-debug.apk and build/woodlogic-timing.apk
(both dated 3 December 2026 09:43, one minute after efe4dc4; 9a2d4ee changed only tests/bots and
docs). This review was done by reading and searching. Godot and the test suite were not run (the
PC was short of memory). The APKs were inspected with aapt and aapt2 from build tools 36.1.0.

## What changed since security-6

security-6 was written at 53011c0 (Phase 5). Its four findings, as they stand on this branch:

| security-6 finding | Now |
|---|---|
| Medium 1, no privacy policy | Fixed. docs/store/privacy-policy.md exists and is published by .github/workflows/pages.yml. Checked against the code below. |
| Low 1, the saved next level was played unsolved and unbounded | Fixed. LevelData now caps planks at 32 (src/logic/level_data.gd:28 and 249), the `line` at 200 characters (level_data.gd:29), points per outline at 64 and holes at 1 or more (src/logic/plank_data.gd:19 and 207). The saved level is solved again on a worker thread before it is played (src/ui/app_flow.gd:113 to 123, src/ui/saved_level_check.gd), and on this branch the check also holds the new peak ceiling (src/logic/generator.gd:601 to 606). |
| Low 2, the repo guard test missed some ways out | Fixed. tests/app/test_repo.gd:19 to 32 now bans `OS.execute`, `create_process`, `create_instance`, `request_permission`, `JavaClassWrapper`, `JNISingleton`, `Engine.get_singleton`, `str_to_var`, `bytes_to_var`, `Expression`, `JSON.to_native`, `OS.call` and `OS.callv`, plus the Extension and WebRTC classes. |
| Low 3, debuggable APKs and no release preset | Fixed for release. export_presets.cfg has "Android release APK" (preset.2) and "Android release AAB" (preset.3). tools/build/android-release.sh:92 fails a debuggable APK, :96 fails any permission, :99 fails forbidden files (tests, tools, docs, Markdown, PROMPT.md, keys, "password"), :110 checks the AAB manifest. The debug and timing APKs stay debuggable by design (Note 3). |

## Findings

### Note 1. The hints table has no size cap

- **Where:** src/logic/level_hints.gd:59 to 106 (`parse` and `_hints`) and
  src/logic/level_catalog.gd:132 (`load_hints`) and :199 (`read_text`, no byte limit).
- **What:** every value is checked well: whole numbers only, each hint from -2 to 1,000,000,
  `daily_from` a real date, unknown keys rejected, and a table made for another generator version
  or other tuning or blueprint data is never used (`hint_for`, level_catalog.gd:166, checks on
  every call). A hint costs one attempt whatever its size (generator.gd:782 to 798 derives the
  attempt from its index, it does not step through the ones before it), and a hint that is not
  kept falls back to the normal bounded search (generator.gd:199 to 208). Out of range lookups
  return NONE (level_hints.gd:41 to 49). What is not capped is the length of the two lists and of
  the file.
- **Why it is only a Note:** the file is `res://src/logic/hints.json`, read only inside the signed
  APK. Nothing in `user://` can replace it. Changing it means rebuilding and re-signing the game.
- **Fix (optional, level-engine-dev):** refuse a file over, say, 1 MB and lists longer than
  `MAX_LEVEL` or a few thousand days. Cheap, and it keeps the parser safe if the table ever moves.

### Note 2. The saved level check proves solvable, not "on band"

- **Where:** src/logic/generator.gd:601 to 606, called from src/ui/app_flow.gd:174.
- **What:** a level read back from `user://next_level.json` is re-solved with the tier's state
  budget and tray use cap, its tray par checked against the fewest tray uses, and its least peak
  against the tier's ceiling. The test players' bands (G11) are not played again. So a hand edited
  `next_level.json` with a different but solvable board of the right size, tier and tray would be
  played.
- **Why it is only a Note:** ground rule 5 holds (the solver solved it, complete, before it is
  shown). Only someone who can write the app's private storage can do it, and the only effect is
  a level that is easier or harder than the ladder wants, for that player alone. The search is
  bounded (two searches of at most 80,000 states, generator.gd:104), runs on a worker thread, and
  stops at quit (saved_level_check.gd, app_flow.gd:97 and 1185), so a hostile file cannot hang
  the boot. Re-running the test players would cost phone time for no safety gain.
- **Fix:** none needed. Recorded so the design choice is visible.

### Note 3. Release only the signed release build

- **Where:** build/woodlogic-debug.apk and build/woodlogic-timing.apk show
  `application-debuggable` and `android:debuggable=true`. build/woodlogic.apk is dated
  6 November 2026, an older release; no release APK or AAB has been built from this branch yet.
- **Why it matters:** on a debuggable build anyone with the unlocked phone and USB debugging can
  read and change the saves with `run-as`. The timing APK also carries
  tests/logic/golden_levels.json and writes `user://timing.txt` with the phone model. Neither is
  meant for players.
- **Fix (lead, at release):** build with `bash tools/build/android-release.sh` and keep its log.
  The script already refuses a debuggable APK, any permission and any forbidden file, so a clean
  run is the proof for this release. Before it, docs/release.md section 2 asks for
  `tests/logic/test_hints` and `bots/test_qa7_final.gd` to pass so the shipped hints table is not
  stale (a stale table is safe, it only means more stored levels). If you want me to confirm the
  release build, send me its log or leave the APK and AAB in build/ and I will run aapt2 on them.
- **Status:** the release build has still not been made. It will be made by
  tools/build/android-release.sh only after Bart says so.

## Checked and clean

| What | How it was checked | Result |
|---|---|---|
| No network code, whole repo | `git grep` on the branch tree (every tracked file except CLAUDE.md, .claude/ and LICENSE; docs read separately) for HTTPRequest, HTTPClient, StreamPeer, WebSocket, PacketPeer, UDPServer, TCPServer, DTLS, ENet, Multiplayer, multiplayer, JavaScript, UPNP, WebRTC, `IP.`, `@rpc`, `rpc(`, JNISingleton, JavaClassWrapper, `get_singleton`, `request_permission`. | Only the ban lists in tests/app/test_repo.gd:19 to 32 and tests/bots/test_qa6_defs.gd:15. Nothing in src/, tools/ or the new tests. |
| No new way out | Same search for `OS.execute`, `create_process`, `create_instance`, `shell_open`, `shell_show_in_file_manager`, `move_to_trash`, clipboard, `str_to_var`, `bytes_to_var`, `Expression`, `to_native`, `OS.call`, `callv(`, `Callable(OS`, ClassDB, `set_script`, `source_code`, `get_unique_id`; and every `+` line of the src/ and tools/ diff for OS, Engine, ClassDB, FileAccess, DirAccess, `load(`, `call(` and Callable. | `OS.shell_open` still appears once, src/ui/links.gd:62, with the three constants at links.gd:9 to 11; links.gd is unchanged on this branch. New engine calls are only `Time.get_ticks_*`, `JSON.parse_string` on shipped blueprints (level_catalog.gd, for the fingerprint), and file writes in tools/levels/levels.gd (a developer tool, not exported). `OS.get_environment` and `get_cmdline_user_args` appear only in tests and tools, as before. The new `level_scene.call("show_tray_note", ...)` at app_flow.gd:759 passes fixed text from src/ui/habit_lines.gd. |
| Data the game reads: tuning | Read the tuning.gd diff. New keys `careless`, `one_ahead`, `digger` (ranges 0 to 100), `far` (0 to 100), `first_wave` (1 to 30), `peak_max` (1 to 7, between the least peak and the tray, needs waves), `waves` (each plan 1 to 6 depths, each 1 to the tray), `second_look` (exact keys, margin 1 to 50, games 0 to 1,000), and the new sawtooth `ranges`. Unknown keys are still errors (tuning.gd:190 and 211). | Strict, and a bad file changes nothing. The extra games of the second look are capped at 1,000 per player (tuning.gd:28). tests/logic/test_tuning.gd has hostile cases for each new key (lines 263 to 374). data/tuning.json is res:// only. |
| Data the game reads: hints.json | Read src/logic/level_hints.gd, level_catalog.gd:120 to 170 and generator.gd:189 to 238 and 765 to 830. | See Note 1. Missing file: status "none", every level is searched for. Broken: "broken: ...", not used. Stale (version or fingerprint): kept but never used. Negative below -2, over 1,000,000, fractional, text or null hints: the whole table is rejected. The file shipped in the debug APK has the same MD5 as HEAD (fd17f85b...). tests/logic/test_hints.gd covers bad values, stale tables, wrong hints and NOT_FOUND. |
| Data the game reads: pools and stored levels | Read the parse_fallback diff (level_catalog.gd). | New `one_ahead` and `digger` shares accept only 0 to 1, anything else is -1. The fallback files are res:// only and parsed through LevelData.from_dict with its caps. |
| Saves: habit line flag | Read the save.gd diff and src/ui/habit_lines.gd. | `habit_seen` is a whole number 0 to 10 (save.gd:20 and 776), read through `_whole_in`, which refuses non finite, fractional and out of range values (save.gd:679 to 692); an older save without it loads clean. `mark_habit_seen` clamps and never lowers (save.gd:244). `HabitLines.pick` works for any integer and only returns a key of its fixed table. tests/save/test_save_full.gd tries "6", 11, -1, 2.5, null, [3] and true. |
| Saves: the saved next level | Read save.gd `read_next_level` (1 MB limit, key, kind, version and number must match), app_flow.gd:103 to 175, saved_level_check.gd and generator.gd:589 to 606. | Bounded: at most two searches of the tier's state budget, on a worker thread with a stop flag that quitting requests and then waits for. A failed or stopped check deletes the file and the level is generated. The title never waits on it. The `tier` passed in comes from Tuning, not the file, and is clamped again in `saved_level_holds`. See Note 2. |
| Loops driven by content | Read every `while` in src/logic/wave_coloring.gd (main loop at :197, `_find_dig` at :563 to 638, `_leak`, `_flow`, `_tray_color`) and the new loops in solver.gd. | Every pass of the coloring loop either sends a screw to the tray, colors one, or moves to the next wave, and fails out otherwise, so it ends within screws plus waves passes. `_find_dig` is capped at 2,048 sets per depth and depth at most the tray (7). The solver's test players play a fixed number of games (16, plus the trap playouts, plus at most 1,000 from tuning). The coloring runs only on shipped data and seeds, never on save content. |
| Other new src code | Read the diffs of level_scene.gd, level_hud.gd, info_screen.gd and src/app/timing.gd. | `show_tray_note` clamps its time to 0 to 6 s (level_scene.gd:259). The Info line is fixed text. timing.gd now reads "stored:" keys from tests/logic/golden_levels.json, shipped in the timing build only, and reports the hints status; it writes nothing new. |
| No permissions | export_presets.cfg lines 61, 123, 185 and 247: `permissions/custom_permissions=PackedStringArray()` in all four presets, `user_data_backup/allow=false` in all four. The file, project.godot and tools/build/ are unchanged on this branch. `aapt dump permissions` on both APKs; `aapt2 dump badging`; `aapt2 dump xmltree` of the debug manifest. Build logs build/lead/apk-debug.log:143 and apk-timing.log:143. | No `uses-permission` in either APK; the logs both say "Permissions: none". `allowBackup=false`. Only the launcher alias and the profiling receiver are exported, as in security-6. No `usesCleartextTraffic`. |
| APK contents | `unzip -l` of both APKs. | Debug: no tests, tools, docs, Markdown, PROMPT.md or keys; hints.json and level_hints are in. Timing: only tests/logic/golden_levels.json from tests/, as its preset intends. The PNG files listed are Godot's own Android resources and our code-made icons, as before. |
| No secrets | Scanned every added line of the diff for keystore, password, secret, token, api key, private key blocks, .jks, email addresses, user folders, IMEI and serial. `git ls-files` for key, credential, password, .pem, .p12 and .env names. `git check-ignore -v` on PROMPT.md, export_credentials.cfg, .godot/export_credentials.cfg, x.keystore, x.jks, x.p12, x.pem and keystore.properties. | Nothing. The release key lives in `%USERPROFILE%\.woodlogic-keys\` (docs/release.md:29 to 30), outside the repo; the release script reads it from there or from environment variables. All the names are ignored. PROMPT.md was never committed on any branch and is excluded by .git/info/exclude:7. |
| Personal data | Searched the new docs (playtests, GDD, UX, qa-7, qa-8, fun-4) for email addresses, phone makes and models, user folders and family words. | Nothing personal beyond the public contact address, which the diff does not add. |
| GitHub Actions | The branch diff limited to .github/ is empty. Read .github/workflows/pages.yml. | Unchanged and still least privilege: `permissions: {}` at the top, `contents: read` for the build, `pages: write` and `id-token: write` for deploy only, every action pinned to a full commit hash, `persist-credentials: false`, sparse checkout of docs/store only, no secrets used. |
| Dependencies and assets | `git diff --name-status` for added files; `git ls-tree` for addons, plugin.cfg, .gdextension, .dll, .so, .jar, .aar and image, audio, font and model extensions. | Added files are only .gd, .uid, .json and .md. No addon or outside code. The tracked PNGs (docs/design/, icons/) are unchanged from main. |
| License headers | First two lines of every added .gd file compared with the CLAUDE.md header. | All match. (tests/bots/qa7_measure.gd and qa7_waves.gd have CRLF line ends in the working copy only; git stores them with LF, so the committed header is correct.) |
| Privacy wording | docs/store/privacy-policy.md, src/ui/about_screen.gd and README.md are unchanged on this branch. | The policy says progress.json holds "your stats, and a few game flags", which covers `habit_seen` (which teaching lines have been shown, a number from 0 to 10) the same way it already covers `shrink_line_shown`. Nothing new leaves the phone and nothing new identifies the player, so no sentence is missing. If Bart wants it spelled out, a possible wording: "a few game flags, such as which tips you have already seen". |

## Not checked

- Godot and the tests were not run, by the lead's instruction. The tests I would most want run
  before release, if there is memory for it: `bash tools/test.sh tests/app/` (the repo guard),
  `bash tools/test.sh tests/save/` and `bash tools/test.sh tests/logic/test_hints`.
- The release APK and AAB for this branch, which do not exist yet (Note 3).
- Whether the WaveColoring and test player code is correct as game logic. I checked only that it
  ends and is bounded; correctness is the QA and level-engine reviews' job.

## Addendum: queue dots

**Summary: no new finding (0 Critical, 0 High, 0 Medium, 0 Low, 0 Notes). The verdict stands: OK
to release, on the condition in Note 3.**

Reviewed: everything uncommitted on top of 9a2d4ee, read with `git status` and `git diff`
(src/logic/play_state.gd, src/level/level_hud.gd, level_layout.gd, level_scene.gd, tests/level/kit.gd,
tests/logic/test_play_state.gd, docs) and the untracked tests/level/test_queue_marks.gd,
tests/level/test_hud_label.gd and tests/bots/test_qa8_queue_marks.gd (QA's suite, present when I
looked). By reading only; nothing was run.

| What | How it was checked | Result |
|---|---|---|
| No network API, no new way out | Searched the changed src files and the new and changed tests for the network class names, `OS.`, `Engine.get_singleton`, ClassDB, `str_to_var`, `bytes_to_var`, Expression, `shell_open`, `user://`, FileAccess, DirAccess and `load(`. `git grep shell_open -- src`. | None in src. `OS.shell_open` is still once, src/ui/links.gd:62. The only `load(` calls are in tests, on the fixed path `res://src/level/level_scene.tscn` (tests/level/kit.gd:7, tests/bots/test_qa8_queue_marks.gd:15). |
| Reads nothing from files | Read the whole src diff. | `PlayState.queue_rest` (play_state.gd:252) is a slice of the level's queue in memory. The marks get their colors from it and their places from the layout. No file, no save, no input and no link is touched. |
| Bounded drawing and loops | level_layout.gd:38 (`MARK_MAX := 8`), level_hud.gd:201 (`queue_marks_drawn` is at most 8) and :611 (`_paint_rest` loops only that far); level_hud.gd:475 to 486 (`label_font_size`); level_scene.gd:1888 to 1916 (`_sync_queue_marks`, `_rest_step`). | At most 8 marks are drawn whatever the queue length (the queue itself is capped at 60 by LevelData). The label loop only steps the size down by 1 until a floor of 13 times the scale, so it ends within a few passes, and the text it measures is the level label the game builds. Each box close cancels the slide before it and starts at most one new animation, so animations cannot pile up. One StyleBoxFlat is made once and reused (level_hud.gd:100 to 103). `Palette.color` wraps any index with `posmod`, and queue colors are already capped at 0 to 7. |
| No asset files | `git status --untracked-files=all` for anything but .gd, .uid and .md. | None. docs/ASSETS.md gains a row for the marks: rounded rectangles drawn with a StyleBoxFlat in `_draw`, colors from the palette. |
| License headers | First two lines of the three new .gd files. | All match the CLAUDE.md header. |
| What the game saves, the privacy policy | Read the diff for save.gd or any Save call. | No change to save.gd and no new Save call. Nothing new is stored, so docs/store/privacy-policy.md still holds. |
| Permissions and build config | `git status`. | export_presets.cfg, project.godot, .github/ and tools/build/ are untouched. |

Not checked: how the marks look on screen (a windowed run), and whether the new tests pass.
