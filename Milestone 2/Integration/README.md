# Milestone 2 board top (draft, Saajan)

`echo_duel_m2.v`: full round. KEY[0] reset, KEY[1] start, KEY[2] finish recording.
Uses Kavin's Milestone 1 `kavin_milestone1` (FSM + VGA) until his Milestone 2 display is ready.

**Paths:** `echo_duel_m2.qsf` and `ModelSim/echo_duel_m2.do` expect `../Saajan` and `../Kavin` next to this folder
(the local `Milestone/` layout). In this repo Kavin's files are in `Milestone 1/Kavin` and the combined build is in `game/`,
so merge this top level with `game/` before using it here.

KEY[1] = PIN_AA15, KEY[2] = PIN_W15: check against DE1_SoC.qsf before compiling.
