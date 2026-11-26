# Start here

## Current task: actual Milestone 2 logic

Open `rtl/round_status.v` at the WRITE YOUR GAME LOGIC HERE comment.
The interface and reset are supplied; you write the matching progress and
score updates. This will extend the existing Milestone 1 system. It is not
connected to the top yet; the comparator handshake must be agreed with Saajan.
Use Terminal → Run Task → Milestone 2: compile progress and score for syntax
checking. A successful compile does not test behavior.

The reset/start exercise below is optional practice and can be skipped.


You write the game logic. The assistant explains each small task, reviews your
attempt and runs simulations. The supplied module shell and testbench are setup
code, not your finished controller.

## First exercise: reset and start

Open `rtl/game_control.v`. Only implement these two behaviors first:

1. On a rising clock edge, if `reset` is high, store `IDLE` in `state`.
2. Otherwise, while in `IDLE`, a high `start` input moves to `RECORD`.

Use a clocked `always` block, an `if/else`, a `case` statement and nonblocking
assignments (`<=`). The reset branch has priority over start. If there is no
reason to change state, its register keeps the previous value.

Write the block yourself below TODO 1. Then run the first test. The initial
empty shell compiles, but the test should fail because reset is not implemented.

## Run on your Mac

In VS Code choose **Terminal → Run Task → Milestone 2: test reset and start**.
For a syntax check choose **Milestone 2: compile my controller**.
No extension is required for these tasks. From a terminal at the repo root:

```sh
make -C "Milestone 2/Kavin" compile
make -C "Milestone 2/Kavin" test
```

The runner uses the installed Homebrew Icarus Verilog tools. Test output goes
to the terminal; `.build/game_control.vcd` contains waveform data. A waveform
viewer is not configured yet. You can also ask the assistant to run the tests.

## Work through these in order

- [ ] Reset and start (the first supplied test covers only this step).
- [ ] Complete the five-state sequence: IDLE → RECORD → REPLAY → MATCH → RESULT.
- [ ] Decode the three phase enable outputs from the current state.
- [ ] Test empty recordings, waiting in each phase, reset during a round and restart.
- [ ] Agree on event pulses and module ports with Saajan, including full-memory completion.
- [ ] Connect recording/replay/matching events; define who owns progress and score registers.
- [ ] Update the VGA display for phase, progress, score and result.
- [ ] Simulate a full round, then build in Quartus and test on the DE1-SoC.

We will add the next test as you reach each step. Passing the first test does
not mean Milestone 2 is finished.

## Course references

The Quercus lecture listing includes storage elements (Lectures 12–14),
flip-flops/shift registers/counters (15–17), FSM introduction (18), FSMs
(21–23), and memory/VGA (24–26):
https://q.utoronto.ca/courses/468637/pages/prof-browns-lecture-material

Use basic Verilog in the style of the course examples. Check the relevant
lecture or lab before introducing an unfamiliar construct. The exact example
syntax has not yet been reviewed against every proposed module.

Your existing `Milestone 1/Kavin/game_fsm.v` is a reference for the current
interface, but try the exercise before reading its implementation.
