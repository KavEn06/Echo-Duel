# Echo-Duel

Two-player FPGA melody memory game for ECE241 on the DE1-SoC.

## Project folders

- [Connected game](game/README.md): the core Quartus hardware project. Open `game/EchoDuel_final.qpf`.
- [Kavin: Milestone 2 core files](Milestone%202/Kavin/README.md)
- [Saajan: Milestone 2](Milestone%202/Saajan/README.md)
- [Saajan: Milestone 1 keyboard and audio](Milestone%201/Saajan/README.md)

The `game/` folder contains the current final game: menu, normal/Simon modes,
score/progress display, READY, ding/buzz and independent rhythm feedback.
The `Final/` folder preserves Saajan's uploaded version as a reference.

## Milestone 1

- [Kavin: VGA note display and initial game-state controller](Milestone%201/Kavin/README.md)

Milestone 1 remains as the original reference. The connected final project
uses local source copies inside `game/`, with its device and pin setup in the
Quartus `.qsf` file.
