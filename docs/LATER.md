# Later

Ideas beyond the v1 brief, kept for Bart to decide on. Nothing here gets built without his
go-ahead.

## From Phase 1 (19 October 2026)

Screens and accessibility (ux-designer):

- A text size setting, a reduced motion setting and a high contrast mode.
- A left-handed mirror for the pause button.
- A way to reread the helper explanations, for example from Pause.
- Levels list: a jump to level field and a filter for levels under three stars.
- A screen reader description of the board.
- A "peek at the board" handle on the Out of room sheet.
- A hint button for stuck players.

Play (game-designer):

- If hard levels feel too soft at Gate 1, try a 4 slot tray as a second lever, after smarter coloring.

Look (graphic-designer):

- Birch plywood and painted boards as unlockable wood themes.
- The screw finishes from the other directions (enamel, powder coat, candy gloss) as metal themes.
- A falling plank tumbling in 3D for its last second.

## From Phase 2 (19 October 2026)

Levels (game-designer):

- Add the blueprint house rules to the engine validator as warnings: a one-hole plank hangs
  straight below its hole, and a covered screw sits at least 8 units under its wood.
- A block-built picture style (like Cat and Step temple) for future themed packs.

Tools and help (level-engine-dev):

- A designer preview tool that runs the validator and the solver while a blueprint is edited,
  and shows where careless players lose.
- Use each level's stored solution as the move behind the "hint button for stuck players" idea.
- A generator variation that adds a covering plank, to give boards with little covering some
  tray pressure.
- A lower-bound (A*) solver, if much denser boards arrive.

Testing (qa-tester):

- A bot that spends and buys helpers, to check the star economy.
- A time model for the bots where thinking time grows with the number of free choices.

## From Phase 3 (19 October 2026)

Sound (audio-dev):

- A master volume slider.
- A short haptic buzz on Android that matches the knock. It needs the VIBRATE permission,
  which ground rule 2 rules out, so only if Bart ever allows that one permission.

Level scene (gameplay-dev):

- A reduced-motion setting that uses the instant path the tests already use.
- A hidden frame-time and draw-call readout, to check 60 fps on a phone.

Screens and saves (ui-dev):

- A "Continue" note on the title when a level was left unfinished.
- The time on Level clear, before stars exist.
- A note in Settings when a save was repaired (a `.bad` file was kept).

Build (platform-dev):

- An adb helper script that installs and launches the app on the phone.
- An arm64-only build, a few MB smaller.

Level generator (level-engine-dev):

- A second coloring for Expert (the designer's "deep second wave"), so G9a could be required
  on tiers 9 and 10 too.
- Among the solutions with the fewest tray uses, prefer the one whose last tray use comes
  latest, so G9b measures the level rather than the search order.
- One solver setup shared by the novice playout and the search.
- On slow phones, let the prefetcher look two levels ahead before hard levels.

## From Phase 4 (21 October 2026)

Screens (ui-dev):

- Animate the picture on the first-time helper sheet (UX 3.13.1 describes a small animation).
- Remember the map's scroll position within a session.
- A long press on a cleared map node shows its best time.
- The time on the level clear screen for replays.
- Screen reader names for the dock tabs.

Build (platform-dev):

- A build script check that the manifest declares the Vulkan feature.
- A one-off look at the game under the Compatibility renderer (`--rendering-method
  gl_compatibility`), for the rare phone without Vulkan.

Level scene (gameplay-dev):

- The Screwdriver icon touches the screw for the full 100 ms before the flight.
- Keep the first-time helper highlight until the helper is first used.
- A small shaving or dust puff when a plank falls.
- An optional bars panel on `BoardView` in the stacked layout, so the boxes row and the tray sit
  on the bench as the rail does.

Sound (audio-dev):

- Music that changes slowly, such as a different key per world.
- A quiet music duck while a chime plays, and a real fade out instead of an instant stop.

QA (qa-tester):

- A screenshot gate script at 360 x 800, 412 x 915 and 360 x 922 before each playtest gate.
- A bot that retries and buys helpers, so the Hard and Expert star economy can be measured.
- `tests/bots/acceptance.gd` as the per-tier report in tools/levels.

## From Phase 5 (22 October 2026)

- **Tight endings (wave coloring).** A level is tight in its opening, but in its last third
  the tray is nearly empty and late wrong taps are always forgiven, whatever the tray size.
  A coloring with several tight moments along the queue, plus a "second peak" check from
  halfway, would fix that. It is unproven engine work, so it waits until Bart has played the
  smaller tray and says whether the endings still feel too easy.
- **A second shrink line at level 21,** such as "Only three slots now." The tray closing
  already marks the change.
- **Real width animation for the tray frame,** once TrayView can draw a fractional width, so
  Extra slot and the closing slide the frame instead of crossfading two frames.
- **One move from 11 to 12:** start the tray closing as the last box of level 11 clears.
- **Stop latency on the phone:** time how fast quitting returns while a tier 10 level is being
  made, in the timing build.

## From Phase 8 (3 December 2026)

Play (game-designer, ux-designer, lead):

- **Queue marks a color blind player can read.** The marks for the rest of the box queue
  (built on 5 December 2026, UX 3.2.2) are 13 by 7 units, too small for a symbol, so they
  show how many boxes are left and in what order but tell colors apart by color alone. Every
  box still shows its symbol as a preview before it is needed. Two ways to do better: larger
  marks (the boxes row would have to grow) or a tap that shows the whole queue with symbols
  (a new control, so it needs Bart's yes).
- **A Reduce motion setting,** if the slide of the queue marks or any other motion ever needs
  one. There is none today.
- **Point the level 50 line at the marks.** Both designers suggest it, for example "Park
  screws whose box comes soon. The dots show the order." The lines stay as Bart played them
  until he asks.
- **Tight endings as a rule (G11c).** Replay the coloring's own solution to the start of its
  last wave and play the test players from there, with a ceiling on their win share, so a
  level cannot be decided in its first five taps and coast after that.
- **Covering for the eleven flat boards** (heart, kite, mug, mushroom, signpost, flower,
  target, snowman, rocket, sailboat, lighthouse), for example a lid on the mug or a cap on the
  mushroom, so numbered levels can use them again. Today little or nothing on them is covered,
  so they can carry no dig: Relaxed easy draws them all, and of the numbered tiers only tier 2
  draws two of them (lighthouse and sailboat).
- **Dominoes is in no mode now.** It carried no tier in 300 attempts each (tiers 7 to 10), so
  every tier it fits skips it, and Relaxed hard honors skip lists. Either Relaxed ignores the
  skip lists (it has no bands), or the board gets more covering.
- **Rocket is in Relaxed easy only,** like the other flat boards.
- **Crane is in no mode now.** With the second look no sampled attempt on it is kept on tier
  5, the only tier it fits, so it is on that tier's skip list. Two or three more covered
  screws (it has 3 of 24) should let it carry tier 5 again.
- **Owl on tier 5 is the board to watch.** A Daily on owl needed 4,501 of the 5,000 attempts
  in the offline search. If a later change pushes one past the budget, deepen owl's covering,
  or take it off tier 5 if the tier can still deal 6 boards.
- **Lighthouse made no stored level for tier 2** (the pool holds 7). Harmless while the table
  covers levels to 3,000; it belongs with the covering for the flat boards.
- **A coloring that plants a "match should wait" moment on purpose.** On some of the hardest
  levels the deciding mistake is a match taken too early. Today that happens by chance.
- **A hint on request in Pause** that shows the last habit line again.

Tools (game-designer, lead):

- **The blame probe as a tools/levels report:** for each lost test game, the tap that turned a
  winnable position into a lost one, and how many taps later the level ended.
- **A faster solver search.** With the hints table the phone makes one attempt per level, and
  on tiers 8 to 10 the proof (the complete search) is 60 to 70 percent of that time.
- **A dig ranking that looks at the one ahead player.** When nothing fits, that player breaks
  ties by the tap that frees the most screws, which often leads it into the dig. Ranking digs
  lower when their first tap frees many screws would raise the share of attempts that land in
  a band on tiers 6 to 8.
- **A report of where all attempts land,** not only the kept ones, so bands can be set where
  levels exist (tonight this was a scratch script).
- **A board health table in tools/levels:** kept of 300 attempts per board and tier under the
  current rules, with boards under 3 flagged, to run before every rebuild. The boards that
  keep nothing were found by hand twice.
- **Write the games played into the pool files,** so a stored level reports them too.
- **A second look for the digger.** The second look (GDD 6.9.1, G11b) is built for the careless
  and the one ahead player. The digger is left out: its look would have cost three more
  boards on tiers 7 to 10. Measured with 100 fresh games, the only shares still more than 10
  points outside a band are the digger's, on six levels of tiers 8 and 9 out of 132. A look
  only where the digger's band is wider than the margin (tiers 5 to 9) may cost no board; it
  needs a profile first.
- **Two wrong moves from level 21.** The ceiling on the least peak (G10c) is built: every level
  from 21 to 34 forgives at least one wrong move, nearly always exactly one. Bart's line of 22
  October was two. The game designer's view is that two cannot come back on tier 5 without
  depth 1 digs only, which is the simple game players complained about.
- **More measurement:** wrong moves forgiven per level (not only per range), for levels 41 to
  99 and for the Dailies; and per tier the share of levels whose wave plan was fully built.
- **Refuse a release build with a stale level table.** A small script that runs the two table
  checks (docs/release.md, section 2) from tools/build/android-release.sh and stops the build
  when either fails.
- **Let a hint carry the proof.** The table could hold the offline solution and tray par as
  well as the attempt, so the phone replays a solution (a proof in itself) instead of
  searching. Hinted levels on tiers 7 to 10 take 0.4 to 2 seconds on a PC today, made one
  level ahead in the background, and that would bring them near the 300 ms target.
- **A hints table for Relaxed.** Relaxed medium and hard search on the phone with 40 attempts;
  two of 60 sampled levels found nothing and took a stored level, one after 5.5 seconds on a
  PC.
- **Catface on tier 8 is the costly board** (a median of 324 attempts per kept level, against
  60 for the tier, and 2,832 at worst). That is fine for the offline table, but it is where a
  level past 3,000 would come closest to the search budget. Skipping it on tier 8 would
  shorten the search.
