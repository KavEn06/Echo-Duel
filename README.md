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

---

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
| **Team** | Kavin Nimal and Saajan (ECE241, University of Toronto) |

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

## Architecture

```mermaid
flowchart LR
    KB[PS/2 keyboard] --> PS2[PS/2 controller]
    PS2 --> DEC[Note decoder]
    PS2 --> CMD[Enter detector]

    CMD --> FSM[Game FSM]
    DEC --> MEM[(Melody memory<br>16 notes)]
    DEC --> RT[(Rhythm timing<br>16 intervals)]
    LFSR[LFSR + Simon controller] --> MEM

    MEM --> RPL[Replay engine]
    RT --> RPL
    MEM --> MATCH[Note matcher]
    DEC --> MATCH
    MATCH --> STAT[Score and progress]
    MATCH --> FB[Ding / buzz]

    DEC --> TONE[Tone generator]
    RPL --> TONE
    TONE --> AUD[Audio codec]
    FB --> AUD

    FSM --> FW[Frame writer]
    STAT --> FW
    RT --> FW
    FW --> VGA[VGA adapter] --> MON[Monitor]
```

The game is sequenced by one finite-state machine. Each state enables exactly one datapath
(record, replay or match), which keeps the modules independent and individually testable.

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> RECORD: Enter
    RECORD --> READY: Enter (Duel)
    RECORD --> REPLAY: note added (Simon)
    READY --> REPLAY: Enter
    REPLAY --> MATCH: melody finished
    MATCH --> RESULT: all notes attempted
    RESULT --> RECORD: Enter / next Simon round
```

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
| **Saajan** | Note decoding, tone and feedback audio, melody memory, note matching, LFSR and Simon mode |

The PS/2, audio and VGA adapter cores in `course_ps2/`, `course_audio/` and `vga_adapter/` are
course-provided IP from ECE241 and are used unmodified.
