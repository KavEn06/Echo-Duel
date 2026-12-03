# Echo Duel — connected final game

Open `EchoDuel_final.qpf` in Quartus. The project is self-contained: copy this entire `game` folder, compile, then program the new `output_files/EchoDuel_final.sof`.

## Controls

- KEY[0]: reset.
- KEY[1]: select Simon while IDLE or RESULT. HEX0 shows S.
- KEY[2]: select normal two-player mode while IDLE or RESULT. HEX0 shows n.
- Enter in IDLE/RESULT: start a new game.
- Normal: Enter starts recording; P1 uses ASDF; Enter finishes recording (16 notes also finishes). READY waits for another Enter before replay. P2 then copies with HJKL.
- Simon: Enter starts the game; one random note is added each round. READY is skipped. Correct rounds advance automatically after the existing pause; a wrong note ends the game, and completing 16 notes wins.

## Screen and scoring

IDLE shows the ECHO DUEL menu, KEY1/KEY2 mode choices, selected mode, Enter to start and KEY0 reset instructions. Enter replaces the menu with the game display; reset returns to the menu. This uses the existing IDLE state.

The top rectangle shows phase and five-digit score. The bar shows attempted notes / melody length. LEN is the stored melody length, and P2 is the number attempted, including wrong notes. Simon also shows ROUND, GAME OVER or WIN. Enter appears at READY and at a finished game.

Each correct note earns 100; wrong notes earn zero. Score and P2 progress reset for each new round, including each automatic Simon round. Ding/buzz still reports note correctness. Timing feedback does not change these rules.

## How rhythm timing works

`rhythm_timing.v` counts 50 MHz clocks. Every 500,000 clocks represents 10 ms; this is a counter enable, not another clock. Between P1 presses, the timer counts these units. A parallel 16-slot memory stores one 16-bit interval per note, beside Saajan's unchanged note memory. Slot zero is zero: there is no earlier note. A maximum of 65535 units (655.35 s) prevents wraparound.

Example: if P1 plays A, waits 500 ms, then plays S, the note slots hold 0 and 1, and the timing slots hold 0 and 50. P2's first H starts their timer. If J follows 570 ms later, its interval is 57: within 15 units of 50, so ON TIME. At 680 ms it is LATE. At 300 ms it is EARLY. Boundaries are inclusive. Quantization resolution is 10 ms.

Each interval starts at the previous valid press, so one late note does not shift all later comparisons. Reaction time before the first P2 note and note-hold duration are not graded. Other-player keys do not restart the timer. Timing is separate from pitch/order: an incorrect note can still be on time. Only the latest interval feedback is shown; this is not an aggregate rhythm score.

`timing_replay.v` uses P1's stored intervals for normal replay. A tone occupies up to half the interval (at most 0.5 s), then silence separates the notes. The last tone lasts 0.5 s. Intervals below 20 ms replay as 20 ms to allow an audible tone/gap; the measured interval remains unchanged for comparison. Simon uses Saajan's original 0.5 s note / 0.25 s gap replay and has no P1 timing feedback.

## Code ownership

Saajan: note decoder, tone generator, sequence memory, note matcher, original replay, feedback tone, LFSR and Simon controller. Kavin: Enter decoder, FSM, round_status, VGA wrapper/painter and timing capture/compare/replay. `saajan/saajan_final.v` only adds the choice between fixed Simon replay and timed normal replay; `EchoDuel_final.v` connects the parts. Original submitted code in `Final/`, and Milestone 1/2 reference folders, is preserved.

There are no simulation files or generated build outputs in this folder. Functional simulation checks are stored separately. Quartus synthesis, timing closure and physical-board behavior still need verification on ECF.
