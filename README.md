<h1 align="center">Echo Duel</h1>

<p align="center">
  <b>A two-player melody memory game built entirely in hardware.</b><br>
  No CPU, no software: every pixel, tone and game rule is digital logic written in Verilog for the DE1-SoC FPGA.
</p>

<p align="center">
  <img alt="Verilog" src="https://img.shields.io/badge/HDL-Verilog--2001-blue">
  <img alt="FPGA" src="https://img.shields.io/badge/FPGA-Cyclone%20V%20(DE1--SoC)-0071C5">
  <img alt="Tools" src="https://img.shields.io/badge/Tools-Quartus%20%7C%20ModelSim%20%7C%20Icarus-success">
  <img alt="Course" src="https://img.shields.io/badge/UofT-ECE241%20Digital%20Systems-002A5C">
</p>

<p align="center">
  <img src="docs/screenshots/menu.png" alt="Echo Duel menu screen" width="45%">
  &nbsp;
  <img src="docs/screenshots/match.png" alt="Echo Duel match screen" width="45%">
</p>
<p align="center"><sub>Actual VGA output of the design: frames produced by the <code>frame_writer</code> RTL in simulation, scaled 4x from 160x120.</sub></p>

---

**Contents:** [Overview](#overview) · [Screens](#screens) · [Features](#features) · [How to play](#how-to-play) · [System design](#system-design) · [Engineering highlights](#engineering-highlights) · [Verification](#verification) · [Repository layout](#repository-layout) · [Build and run](#build-and-run) · [Contributions](#contributions)

## Overview

Player 1 plays a melody on a PS/2 keyboard. The FPGA records the notes **and the rhythm**, plays the
melody back through the audio codec, and then Player 2 has to echo it. Every note is graded live for
pitch and timing, with a score, progress bar and status text drawn on a VGA monitor.

A single-player **Simon mode** swaps Player 1 for a hardware random-number generator that grows the
melody by one note per round until the player slips or reaches 16 notes.

| | |
|---|---|
| **Platform** | Terasic DE1-SoC (Intel Cyclone V `5CSEMA5F31C6`), 50 MHz system clock |
| **Inputs** | PS/2 keyboard, push-buttons |
| **Outputs** | 160x120 9-bit colour VGA, audio codec line-out, 7-segment display, LEDs |
| **Language** | Verilog-2001, fully synchronous single-clock design |
| **Team** | Kavin Nimal and Saajan Mahal (ECE241, University of Toronto) |

## Screens

Every frame below is the real output of the game's renderer, captured pixel for pixel from simulation.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/menu.png" alt="Menu" width="260"><br><sub><b>Menu</b>: pick Duel or Simon</sub></td>
    <td align="center"><img src="docs/screenshots/record.png" alt="Record" width="260"><br><sub><b>Record</b>: Player 1 plays the melody</sub></td>
    <td align="center"><img src="docs/screenshots/ready.png" alt="Ready" width="260"><br><sub><b>Ready</b>: hand over to Player 2</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/replay.png" alt="Replay" width="260"><br><sub><b>Replay</b>: melody played back in rhythm</sub></td>
    <td align="center"><img src="docs/screenshots/match.png" alt="Match" width="260"><br><sub><b>Match</b>: live score, progress and timing</sub></td>
    <td align="center"><img src="docs/screenshots/result.png" alt="Result" width="260"><br><sub><b>Result</b>: final score for the round</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/simon_over.png" alt="Simon game over" width="260"><br><sub><b>Simon</b>: game over on round 9</sub></td>
    <td align="center"><img src="docs/screenshots/simon_win.png" alt="Simon win" width="260"><br><sub><b>Simon</b>: all 16 notes cleared</sub></td>
    <td></td>
  </tr>
</table>

The banner colour tracks the game phase, the banner number is the score, the bar shows notes attempted
out of the melody length, and the two key groups light up as each player (or the replay) sounds a note.

## Features

- **Two game modes**: head-to-head duel, or single-player Simon with a 16-bit LFSR generating the melody.
- **Rhythm capture and grading**: the gap between key presses is measured in 10 ms units and each of
  Player 2's notes is marked `ON TIME`, `EARLY` or `LATE` (±150 ms window).
- **Rhythm-accurate replay**: the melody is played back with Player 1's original timing, not a fixed tempo.
- **Custom VGA renderer**: menu, on-screen keyboard, phase banner, 5-digit score, progress bar and
  status text, drawn with a hand-built 3x5 pixel font.
- **Audio synthesis**: square-wave tones for C, D, E, F (262 to 349 Hz) plus a ding (523 Hz) and
  buzz (110 Hz) for right and wrong notes.
- **Clean keyboard handling**: PS/2 make/break decoding with auto-repeat suppression, so one press is one event.
- **Tested module by module**: self-checking testbenches for each block plus full-round integration tests.

## How to play

| Control | Action |
|---|---|
| `KEY[2]` / `KEY[1]` | Choose Duel / Simon mode (shown on `HEX0`) |
| `Enter` | Start, finish recording, continue |
| `A` `S` `D` `F` | Player 1 notes: C, D, E, F |
| `H` `J` `K` `L` | Player 2 notes: C, D, E, F |
| `KEY[0]` | Reset to menu |

**Duel:** Player 1 records up to 16 notes and presses `Enter`. After a READY screen, the melody is
replayed and Player 2 repeats it. Each correct note scores 100.

**Simon:** the FPGA adds one random note per round and replays the growing melody. A wrong note ends
the game; surviving all 16 notes wins.

## System design

### 1. System block diagram

Everything runs from the single 50 MHz board clock. Edge labels are the actual signal names in
[`game/EchoDuel_final.v`](game/EchoDuel_final.v), and blocks are colour-coded by author.

<p align="center"><img src="docs/diagrams/architecture.png" alt="System architecture block diagram" width="100%"></p>

### 2. Game state machine

One FSM ([`game_fsm.v`](game/game_fsm.v)) sequences the game. Each state asserts exactly one enable
(`record_enable`, `replay_enable` or `match_enable`), so the datapath blocks never overlap and can be
tested in isolation.

<p align="center"><img src="docs/diagrams/state-machine.png" alt="Game state machine" width="100%"></p>

| State | Banner | Active block | What happens |
|---|---|---|---|
| `IDLE` | Blue | none | Menu and mode select |
| `RECORD` | Red | `seq_memory`, `rhythm_timing` | Notes and intervals are stored |
| `READY` | Cyan | none | Waits for Enter so both players are set |
| `REPLAY` | Yellow | `timing_replay` or `replay` | Stored melody drives audio and display |
| `MATCH` | Green | `note_matcher`, `round_status` | Player 2's notes are graded live |
| `RESULT` | Purple | `simon_ctrl` | Score shown; Simon decides next round, win or game over |

### 3. A Duel round, end to end

<p align="center"><img src="docs/diagrams/round-walkthrough.png" alt="One Duel round, phase by phase" width="100%"></p>

### 4. Rhythm capture and grading

[`rhythm_timing.v`](game/rhythm_timing.v) measures the gap before each note in 10 ms units and grades
Player 2 against Player 1 one interval at a time.

<p align="center"><img src="docs/diagrams/rhythm-timing.png" alt="Rhythm capture and grading timeline" width="100%"></p>

In the example above, Player 2's second note lands inside its window, the third comes 180 ms too soon
and the fourth 200 ms too late. The first note of each player has no interval and is not graded.

### 5. Simon mode

[`simon_ctrl.v`](game/saajan/simon_ctrl.v) acts as an automated Player 1, issuing the same pulses a
human would, so the FSM and datapath are reused unchanged.

<p align="center"><img src="docs/diagrams/simon-mode.png" alt="Simon mode loop" width="100%"></p>

### 6. VGA render pipeline

<p align="center"><img src="docs/diagrams/vga-renderer.png" alt="VGA renderer: annotated frame and pipeline" width="100%"></p>

A full redraw takes 19,201 clocks, about 0.38 ms, so the screen is repainted roughly 2,600 times per
second and input changes appear on the next monitor refresh.

### 7. Module hierarchy

<p align="center"><img src="docs/diagrams/module-hierarchy.png" alt="Module hierarchy" width="100%"></p>

<sub>Dashed blocks are course-provided IP, used unmodified. Editable SVG sources for all diagrams are in [`docs/diagrams/`](docs/diagrams/).</sub>

## Engineering highlights

**Timing without extra clocks.** Rhythm is measured by a 50 MHz counter that produces a 10 ms
clock-enable, so the whole design stays in one clock domain. Intervals are stored in a 16-slot memory
that runs in parallel with the note memory, and saturate at 65 535 units instead of wrapping.

**Per-interval grading.** Each of Player 2's gaps is compared against the matching gap from Player 1,
measured from the previous press. One late note therefore does not push every later note out of the
window, and timing is judged independently of whether the pitch was correct.

**Streaming renderer.** The frame writer walks the 160x120 framebuffer one pixel per clock and decides
each pixel's colour combinationally from the game state, so a full redraw takes about 0.38 ms. Scene
inputs are latched once per frame so a frame is always drawn from a consistent snapshot.

**Pseudo-random melodies.** Simon mode uses a 16-bit Fibonacci LFSR that shifts every clock cycle.
Because a note is only sampled when a round starts, human timing supplies the entropy.

**Parameterised for simulation.** Durations (note length, pauses, tick period) are module parameters,
so testbenches shrink seconds of gameplay to microseconds without touching the RTL.

## Verification

Each module has a self-checking testbench, and integration benches drive full rounds through stubbed
PS/2 and audio interfaces. Simulations run in ModelSim and in Icarus Verilog.

<p align="center">
  <img src="demo_final_full_round_waveform.png" alt="ModelSim waveform of a full round" width="85%"><br>
  <em>Full Duel round: two correct notes trigger the ding, a wrong note triggers the buzz and ends the round.</em>
</p>

<p align="center">
  <img src="simon_final_rounds_gameover.png" alt="ModelSim waveform of Simon mode" width="85%"><br>
  <em>Simon mode: rounds advance automatically until a mistake raises game over.</em>
</p>

## Repository layout

| Path | Contents |
|---|---|
| [`game/`](game/) | **Final design.** Self-contained Quartus project (`EchoDuel_final.qpf`) |
| [`Final/`](Final/) | Final-submission sources with testbenches and ModelSim scripts |
| [`Milestone 2/`](Milestone%202/) | Full record, replay, match round |
| [`Milestone 1/`](Milestone%201/) | First prototype: key press to tone and VGA highlight |

Key modules in `game/`:

| Module | Role |
|---|---|
| `EchoDuel_final.v` | Top level: wires every block to the board pins |
| `game_fsm.v` | Phase controller |
| `frame_writer.v` | VGA scene renderer and pixel font |
| `rhythm_timing.v` | Interval capture and on-time / early / late comparison |
| `timing_replay.v` | Rhythm-accurate melody replay |
| `round_status.v`, `keyboard_commands.v` | Score and progress registers, Enter-key pulse |
| `saajan/` | Note decoder, tone generator, melody memory, matcher, feedback tones, LFSR, Simon controller |

## Build and run

**On the board**

1. Open `game/EchoDuel_final.qpf` in Intel Quartus Prime and compile.
2. Program the DE1-SoC with `output_files/EchoDuel_final.sof`.
3. Connect a PS/2 keyboard, a VGA monitor and speakers to line-out.

**In simulation** (requires [Icarus Verilog](https://steveicarus.github.io/iverilog/))

```sh
make -C "Milestone 1/Kavin"
```

ModelSim `.do` scripts for the other benches are under each folder's `ModelSim/` directory.

## Contributions

| | |
|---|---|
| **Kavin Nimal** | Game FSM, VGA renderer, score and progress logic, Enter-key decoding, rhythm capture, comparison and replay, final integration |
| **Saajan Mahal** | Note decoding, tone and feedback audio, melody memory, note matching, LFSR and Simon mode |

The PS/2, audio and VGA adapter cores in `course_ps2/`, `course_audio/` and `vga_adapter/` are
course-provided IP from ECE241 and are used unmodified.
