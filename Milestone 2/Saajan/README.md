# Saajan - Milestone 2

Record, replay and match for Echo Duel (builds on Milestone 1's keyboard + tone).

## Files

1. **`note_decoder.v`**: keyboard byte -> note, player, key held. **New:** `note_press` = 1 for one tick on a new key press (auto-repeat ignored).
2. **`tone_gen.v`**: note -> square-wave sound (unchanged from Milestone 1).
3. **`seq_memory.v`**: stores up to 16 notes in order; one read port.
4. **`replay.v`**: plays the stored melody, 0.5 s per note with a 0.25 s gap (4-state FSM: WAIT, GAP, PLAY, DONE).
5. **`note_matcher.v`**: checks each Player 2 note against the next stored note; `correct` / `wrong` pulses, `match_done` after the last note.
6. **`saajan_milestone2.v`**: wrapper connecting the three modules above to the game FSM (includes the memory read-address mux).

## Signals for the score/display (Kavin)

| Signal | Meaning |
| --- | --- |
| `correct` / `wrong` | 1 for one tick per Player 2 note -> add 100 on `correct` |
| `length` | notes recorded (0-16), still valid in RESULT |
| `entered` | notes Player 2 has played (0-16), resets when MATCH ends |

## Tests

ModelSim: from `ModelSim/`, run `do note_press.do`, `do seq_memory.do`, `do replay.do`, `do note_matcher.do`
(plus the Milestone 1 `note_decoder.do` and `tone_gen.do`). All testbenches are self-checking (PASS/FAIL).
