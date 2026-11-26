# Echo Duel Milestone 2 — Kavin's work log

Work session: November 25–26, 2026, America/Toronto. Last recorded update:
November 26, 2026.

This is a working record for the later project report. Kavin's section covers
game-phase control, progress/score tracking and VGA feedback. The current local
build compiles, and the Kavin-section simulation passed 33 checks. Teammate
outputs are supplied by the testbench; full game integration and physical FPGA
testing are still outstanding.

## Starting point and division of work

The project is a two-player melody-memory game on a DE1-SoC, using a PS/2
keyboard, audio output and VGA. Milestone 1 already supplied a playable keyboard,
note/audio decoding, a VGA key display and an initial five-state FSM. Those are
the starting point, not new Milestone 2 implementations.

Kavin's proposal responsibilities are recording/replay/matching phase control
and progress, score and result display. Saajan's responsibilities are note
recording into sequence memory, fixed-duration replay, and note-order comparison.
Both partners will integrate and test the complete system.

The base game judges notes in order, awarding 100 points per correct note and
zero per incorrect note. Rhythm matching, timing windows and turn timeouts were
discussed but left out of this implementation.

## Completed implementation work

### Enter commands and state control

- Added `keyboard_commands`, consuming `ps2_byte` and `ps2_byte_en` from the
  existing course PS/2 controller.
- Recognizes Enter's set-2 code `5A` and the release sequence `F0 5A`.
- Uses `got_f0` to distinguish key-release messages from presses.
- Uses `enter_held` to suppress repeated Enter make codes while the key is held.
- Produces a one-clock `enter_press` event for each new press. Releasing Enter
  does not issue a command.
- Connected that event to both `start` and `finish_record` on the existing FSM.
  The current phase determines which input is relevant.
- Exposed the FSM's state and record/replay/match enables as wires in the game
  top. The FSM itself is reused from Milestone 1.

The phase sequence is IDLE → RECORD → REPLAY → MATCH → RESULT. Enter starts a
round from IDLE/RESULT; in RECORD it requests replay only if the melody is
nonempty. `replay_done` and `match_done` advance the later phases. Enter cannot
skip REPLAY or MATCH.

### Clearing old round data

Added `was_recording` to remember the previous clock's `record_enable`:

```verilog
assign clear_round = record_enable && !was_recording;
```

This produces a one-clock pulse on entry to RECORD. It clears progress and score
at the beginning of a round. It is not yet connected to Saajan's memory reset.
Clearing continuously throughout RECORD would erase each new entry, so a pulse
is needed instead of a sustained recording enable.

Waveform timing explanation:

| Rising clock edge | Keyboard logic | FSM and clear logic |
|---|---|---|
| A | Detects a new Enter press and schedules `enter_press = 1` | FSM still sees the old low pulse and stays IDLE |
| B | Schedules `enter_press = 0` | FSM sees the previous high pulse and enters RECORD; `was_recording` still reflects the previous low enable, so `clear_round` becomes 1 |
| C | Pulse remains low | `was_recording` catches up to the high recording enable, so `clear_round` becomes 0 |

Thus `clear_round` can rise at the same time `enter_press` falls, but both follow
a rising system-clock edge. The falling edge of Enter is not a trigger. In the
captured Enter zoom, the second press attempts to finish an empty recording;
the FSM stays RECORD, so no second clear pulse occurs. A later restart from
RESULT enters RECORD again and does generate a fresh pulse.

### Progress and score tracking

Added `round_status` with 16-bit progress and 32-bit score outputs.

- Reset or `clear_round` sets both outputs to zero.
- A comparison counts only when both `match_enable` and `comparison_valid` are
  high.
- Every comparison advances progress by one, whether the answer is correct or
  incorrect.
- `note_correct` adds 100 points on a valid comparison.
- Registers retain their values without a valid event, including in RESULT.

Example: correct, incorrect, correct gives progress 3 and score 200. These are
event-driven updates; the module does not compare notes itself.

### VGA score, progress and result display

Extended the existing drawing approach in the active `game/frame_writer.v`:

- Preserved the two groups of four keyboard keys and the ASDF/HJKL labels, at
  Kavin's request. Their inherited drawing loops have not been rewritten.
- Preserved the phase-colour strip: blue IDLE, red RECORD, yellow REPLAY, green
  MATCH and purple RESULT.
- Added snapshot registers for progress, score and sequence length. Inputs are
  captured before a complete pixel-writing sweep and held during that sweep.
- Added digit patterns for 0–9, each three columns by five rows.
- Extracted five decimal score digits with division and remainder. The displayed
  value is capped at 99999; the underlying score register is not capped.
- Drew the five digits explicitly, with no new score-drawing loops. The score
  is centred in the top coloured rectangle at x=68–90, y=9–13.
- Added a 144-column progress bar at x=8–151, y=24–31. Attempted notes fill it
  green; the remaining area is white.
- Calculated the green width from `progress * 144 / sequence_length`. Zero length
  gives an empty bar; progress at or beyond the melody length gives a full bar.
- Added E/N/T/R pixel patterns and explicitly drew ENTER only in RESULT. The
  prompt is centred at x=68–90, y=54–58, below the progress bar.
- Declared `RESULT = 3'd4` locally so the drawing module can use a readable
  state name. A constant declared inside another module is not visible here.

The bar represents notes attempted, not notes correct. The display is a
160×120 framebuffer with nine-bit RGB colour and one pixel written per clock.
Snapshots keep the scene values consistent while it is being written; this is
not a claim of double buffering or guaranteed tear-free physical display scanout.

## Kavin's hands-on work and assistant support

This record distinguishes editing/learning participation from sole authorship.
Many snippets and module shells were supplied during guided work.

| Area | Kavin's participation observed in this session | Assistant contribution |
|---|---|---|
| Keyboard commands | Entered the key-handling chain; added the held-key condition and missing closing block after review; discussed press versus held and release handling | Supplied ports/reset skeleton, reviewed logic, corrected the two assignment operators when asked |
| FSM connections | Added the command instance and changed the two command connections to `enter_press` after review | Explained ports versus parameters and phase-dependent commands; added initial phase-output wiring |
| Progress and score | Wrote the valid-comparison condition, progress increment and conditional score increment; corrected points from 10 to 100 | Supplied the module shell and reset logic; reviewed the saved implementation |
| Digit patterns | Entered patterns for all digits; corrected duplicated case labels and zero/six patterns after review | Supplied function skeleton, examples and pattern review; added pixel lookup when requested |
| Progress bar | Entered the initial rectangle/bar snippet and then completed the zero-length/full/partial-width condition chain | Explained pixel comparisons and scaling; added declarations, snapshots and wiring when requested |
| Display decisions | Requested score centring inside the top rectangle, centred ENTER, unchanged keyboard labels, and course-level constructs | Implemented requested positioning, decimal extraction, prompt patterns and explicit drawing blocks |
| Verification | Requested local simulation and a waveform image after initially preferring visual code review | Authored testbench, local runner/capture tooling, executed checks and rendered evidence |

The new-round pulse, snapshot boilerplate, inter-module connections, development
setup, final decimal extraction and prompt drawing were assistant-added at
Kavin's request. The existing FSM and supplied course peripheral code should not
be described as independently written during this Milestone 2 session.

## Design decisions and revisions

- Kept the original Milestone 1 files unchanged. Display changes were initially
  added there, then moved into `game/` and those Milestone 1 edits were removed.
- Kept the legacy `echo_duel_m1` top/project name to preserve the existing build
  setup; this name does not mean the current game changes are limited to M1.
- Created an optional reset/start practice controller early on. It is not used
  in the game; the actual game reuses the existing FSM.
- Briefly tried a decimal-conversion implementation with `for` loops, then
  reverted it because Kavin had not learned loops. A threshold-chain exercise
  was also superseded. The final score implementation uses `/` and `%`, which
  Kavin explicitly accepted, with explicit drawing blocks.
- Consulted Quercus lecture material and Lab 2. Lab 2 covers decimal conversion
  with comparators and arithmetic. Division/remainder were not confirmed as
  taught in the reviewed material; do not describe them as verified course examples.
- Initially reviewed without compilation/simulation at Kavin's request, then
  ran both after explicit authorization.
- Resolved a VS Code save conflict by preserving Kavin's corrected editor buffer.
- The first final compile exposed `enter_press` being declared after its use in
  the top. Moving the wire declaration before the instance resolved elaboration.

Course reference: [Lab 2 Numbers and Displays](https://q.utoronto.ca/courses/468637/assignments/1830499).

## File map

Paths are relative to the repository root.

| File | Purpose |
|---|---|
| `game/echo_duel_m1.v` | Active game top, Enter connection, clear pulse, score/display wiring and named integration placeholders |
| `game/kavin_game.v` | Wrapper connecting the existing FSM and updated painter to the course VGA adapter |
| `game/frame_writer.v` | Current scene drawing, snapshots, score digits, progress scaling and result prompt |
| `game/round_status.v` | Progress and score registers |
| `Milestone 2/Kavin/rtl/keyboard_commands.v` | Active Enter command decoder; still located here and included by source lists |
| `Milestone 1/Kavin/game_fsm.v` | Original five-state FSM reused unchanged |
| `game/tests/tb_kavin_m2.v` | Assistant-authored testbench for the actual game top with simulated teammate outputs |
| `game/tests/render_kavin_m2.py` | Converts captured simulation RAM to PNG using Python's standard library |
| `game/Makefile` | Local compile and simulation targets, including `kavin-m2` |
| `game/echo_duel_m1.qsf` and `game/ModelSim/*.do` | Source lists updated for the active game modules |
| `Echo-Duel.code-workspace` | Verilog highlighting settings and local simulation task |
| `Milestone 2/Kavin/rtl/game_control.v` and its practice test | Unused learning exercise, not the active game controller |

## Verification and saved evidence

Commands executed successfully during this session:

```sh
make -C game compile
make -C game all
make -C game kavin-m2
```

The targeted suite was run again and reported:

```text
PASS: ALL 33 KAVIN MILESTONE 2 CHECKS
```

It checks Enter press/repeat/release, non-command keys, empty recordings, phase
enables and completion events, ignored comparisons outside MATCH, score/progress
updates and holds, half/full/zero-length progress, scene snapshots, final-note
scoring on the same edge as match completion, restart clearing, resets in active
phases, decimal digit extraction and the display cap. It also checks selected
framebuffer pixels and complete result-prompt glyphs. Thirty-three is the number
of named checks, not the number of every individual pixel assertion.

Existing audio, board-top integration and real PS/2 receiver-path tests passed
as well. The tests use local RAM/PLL and peripheral models where specified by
the existing Makefile. They do not establish FPGA timing, physical sound, codec
configuration or operation of Saajan's future modules.

Durable copies for the report are in `game/report-assets/milestone2/` rather
than only in the disposable `.build/` folder:

- [Saved 33-check log](../../game/report-assets/milestone2/kavin_m2.log)
- [IDLE framebuffer](../../game/report-assets/milestone2/m2_idle.png)
- [MATCH with half progress](../../game/report-assets/milestone2/m2_match_half.png)
- [RESULT framebuffer](../../game/report-assets/milestone2/m2_result.png)
- [Restart framebuffer](../../game/report-assets/milestone2/m2_restart.png)
- [Waveform image from the VCD](../../game/report-assets/milestone2/kavin_m2_waveform.png)
- [Source and VCD SHA-256 manifest](../../game/report-assets/milestone2/source_manifest.json)

The captured round attempted four notes, with three correct, producing score
300. The framebuffer images were read from the simulation's VGA RAM. Earlier
chat previews with scores such as 800 were static reconstructions and should
not be presented as simulation evidence.

The waveform image was plotted from the actual VCD data; it is not a screenshot
of ModelSim or GTKWave. It includes a full-round overview plus Enter and scoring
zooms. The short simulated REPLAY phase is hard to see at the overview scale.
The raw VCD remains at `game/.build/kavin_m2.vcd` and is regenerated by the test;
it has not been copied into the report-assets folder because of its size.

## Outstanding work and report limits

- Connect actual melody count/nonempty/full and replay/match completion outputs
  from Saajan. Decide how a full recording requests completion.
- Connect actual comparison-valid and note-correct signals, agreeing on pulse
  timing and the final-note completion convention.
- Connect `clear_round` to the recording/memory lifecycle as appropriate.
- Route replay notes to audio/display during REPLAY and apply the correct
  player/phase gating during recording and matching.
- Perform Quartus synthesis and timing checks, then demonstrate the complete
  game on the real DE1-SoC.

The game top still drives its integration placeholders with constants. The
testbench overrides them for Kavin-section verification. Outside that testbench,
the standalone top cannot advance beyond RECORD because sequence-nonempty is
zero. Do not claim that a complete record/replay/match round has run on hardware.

## Suggested report summary

With guided AI assistance, I extended the Milestone 1 controller/display setup
for Milestone 2 by adding an Enter command decoder, new-round clearing,
comparison-driven progress and score tracking, and VGA feedback. The display
shows the phase, centred five-digit score, proportional progress bar and a
centred ENTER restart prompt in RESULT. I wrote and revised portions of the
keyboard, score, digit-pattern and progress logic and reviewed the module
connections. An assistant-authored testbench exercised the actual game top with
simulated teammate outputs and passed 33 checks. Full teammate integration and
FPGA hardware validation remain to be completed.

## Future updates

Append a dated entry after new code, integration, testing or board work. Record
who wrote/revised it, which files changed, the exact verification performed,
results and evidence locations. Preserve the current evidence snapshot, or add
a new dated snapshot if the implementation changes. Update outstanding items
only after their corresponding integration or validation is actually completed.

### November 26, 2026 — GitHub preparation

The work log was placed in `Milestone 2/Kavin/`; README and evidence links were
updated for that location. Pulled the upstream addition of Saajan's Milestone 2
and integration files with a fast-forward update before preparing Kavin's work
for push. The active `game/` implementation still uses its documented placeholder
connections; fetching those files does not establish full integration.

The existing game/audio/PS2 checks and all 33 Kavin-section checks passed again
after the upstream update. Trailing whitespace was trimmed from three source
files before commit; saved evidence hashes refer to the earlier capture snapshot.
