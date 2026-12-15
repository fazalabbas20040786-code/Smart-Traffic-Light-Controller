# Architecture

Everything lives in `index.html`. It is organised in labelled sections so it is easy to navigate.

## 1. The FSM port (`Verilog port: traffic_controller`)

| Verilog | JavaScript |
| --- | --- |
| `localparam S_A_GREEN ... S_ALL_RED2` (`3'd0` to `3'd5`) | `S_A_GREEN ... S_ALL_RED2` constants and the `SNAME` table |
| `GREEN_TICKS`, `YELLOW_TICKS`, `ALL_RED_TICKS` | `P = {G, Y, R}` and `maxTicks(state)` |
| combinational next-state `case` | `nextStateOf(s, t)`: transitions when `t === maxTicks(s) - 1`; invalid states go to `S_A_GREEN` |
| `always @(posedge clk or negedge rst_n)` | `posedgeClk()` (does nothing while `rst_n` is low) plus the reset button handler, which applies the reset immediately |
| Moore output block | `roadA(state)` and `roadB(state)`, using `{RED, YELLOW, GREEN}` = `4 / 2 / 1` |
| testbench `always @(negedge clk)` safety rule | `safetyMonitor()`, counting `checks` and `violations`, active only when `rst_n === 1` |

`test/fsm.test.js` loads exactly this block out of `index.html`, so the tests always cover the code the page runs.

## 2. Clock and history

`tickClock(dt)` accumulates real time and toggles `clk` every half period (`0.5 / freq`). A rising edge runs `posedgeClk()`; a falling edge runs `safetyMonitor()`. After every toggle (and on reset or parameter changes) `sample()` records `{clk, rst_n, state, road_a, road_b}` into `hist`, which feeds the waveform. The Step button is the same toggle, fired by hand while the clock is paused.

## 3. The scene

- **Frames.** The intersection is built once for an eastbound approach, then copied four times by rotating a group by `k * 90 degrees` (`k = 0` east, `1` north, `2` west, `3` south). Each copy gets its own stop line, crosswalk, dashed divider, signal pole, streetlights, a quadrant of sidewalk and city block, and trees.
- **Coordinates.** In an approach frame the car travels along `+x` in the lane at `z = +2`. The junction box is `|x|, |z| < 4`, the stop line sits at `x = -7.75`, and cars stop with their front at `-8`.
- **Signal heads.** Each pole carries a head with three lens materials. `updateSignals()` sets their emissive intensity and glow sprites from the `road_a` / `road_b` bits (even `k` uses Road A, odd `k` uses Road B).

## 4. Vehicles

Each car is a state machine with three phases:

- `lane`: moving along an approach frame (`f`, position `u`). It follows the car ahead, applies the signal rules, and begins a turn when `u` reaches `-4`.
- `turn`: following a quarter arc through the junction (right turn radius 2, left turn radius 6), then re-entering a lane of the exit frame at `u = 4`.
- `wait`: off-screen, waiting for room to respawn at a random approach with a new route (50% straight, 25% right, 25% left).

Rules, in priority order:

1. Keep a gap behind the car ahead (including turning cars treated as virtual leaders).
2. On yellow or red, stop at the line. A car continues on yellow only if it can reach the line before red (computed from the ticks left and the clock frequency) or physically cannot stop. A car that decided to stop stays stopped until green.
3. Do not enter the junction while a car of the crossing road is inside it.
4. Left turns give way to oncoming traffic; on a left/left conflict the lower-numbered approach goes first.
5. Two turns that merge into the same exit lane keep a gap from each other.

Vehicle time is scaled by the clock frequency (clamped to 0.5x to 4x) and integrated in steps of at most 20 ms, so the yellow time stays meaningful at any clock rate.

## 5. Rendering

- sRGB output, ACES filmic tone mapping, soft PCF shadows from one directional "sun".
- A procedural gradient sky is used both as the background and, through `PMREMGenerator`, as the environment map for reflections.
- Two lighting presets (`day`, `dusk`) are switched by `setTime()`.
- Baked details: a top-down ambient-occlusion lightmap for the ground, a darkening gradient at the base of each facade, and a contact-shadow blob under every car. Building windows use a separate emissive map.

## 6. HUD and waveform

`hud()` writes the register values, lamp indicators and safety pill each frame. `drawWave()` renders the last N half-clock samples on a 2D canvas, merging equal consecutive values into labelled bus segments for `state`, `road_a` and `road_b`, and scrolls smoothly using the clock phase.

## Ideas for later

- Pedestrian signals and a push-button request input.
- A sensor-driven (vehicle-actuated) variant of the FSM.
- Loading `.vcd` files so the waveform can replay a real simulation.
