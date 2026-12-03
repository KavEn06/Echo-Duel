# Kavin — Milestone 2 core files

These are the core source files for explaining Kavin's section to the TA.
They preserve the Milestone 2 version for the TA. The current final game in
`../../game/` builds on these files and now also includes READY, a menu and timing.

| File | Purpose |
|---|---|
| `keyboard_commands.v` | Detect a new Enter press and ignore held-key repeats |
| `round_status.v` | Count attempted notes and award 100 points per correct note |
| `frame_writer.v` | Draw phase colours, score, progress and the restart prompt |
| `kavin_game.v` | Connect the game controller and drawing logic to VGA |
| `echo_duel_m1.v` | Connect Kavin's interfaces to Saajan's modules and the board |
| `game_fsm.v` | Original phase controller reused from Milestone 1 |

The current final Quartus project is `../../game/EchoDuel_final.qpf`. This folder is a
plain source reference, so there are no duplicate project trees or tool outputs.
The preserved Milestone 2 top retains its original `echo_duel_m1` name. New sections are
marked `// milestone two`.

The core algorithms are unchanged by this folder cleanup. Saajan's recording,
replay and matching implementations remain his contribution; `game_fsm.v` is
reused original work rather than a newly written Milestone 2 controller.
