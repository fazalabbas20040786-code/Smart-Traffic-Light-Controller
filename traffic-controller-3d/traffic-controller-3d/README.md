# Traffic Controller 3D

A two-road traffic light controller written in Verilog, brought to life in the browser.

I wrote a small FSM for a four-way intersection (Road A east-west, Road B north-south) and a self-checking testbench to go with it. Staring at waveforms is fine, but I wanted to *see* the thing running. So this project ports the RTL to JavaScript, line for line, and drives a 3D intersection with it. The lights you see on screen are the actual `road_a` and `road_b` output bits, and the cars obey them.

It's one HTML file. No build step, no install, no assets to download.

<!-- Add a screenshot or GIF here, e.g. ![demo](docs/demo.gif) -->

## Try it

1. Download or clone the repo.
2. Open `index.html` in a modern browser (Chrome, Edge, Firefox and Safari should all work).

That's it. The only thing it fetches is Three.js (r128) and OrbitControls from a CDN, so you need an internet connection the first time you load it.

## What's in the box

**The hardware side**

- A cycle-accurate JS version of `traffic_controller`: same six states, same encodings (`S_A_GREEN = 3'd0` through `S_ALL_RED2 = 3'd5`), same `{RED, YELLOW, GREEN}` output bits.
- `timer_count` increments on every rising clock edge and drops back to 0 whenever `next_state != state`, just like the RTL.
- Asynchronous active-low reset. Pull `rst_n` low and `state` / `timer_count` snap back to `S_A_GREEN` / `0` immediately, even mid-cycle.
- The safety rule from the testbench runs on every falling clock edge: if one road shows green or yellow, the other must show red. The HUD shows a PASS / FAIL pill and counts the checks.

**The dashboard**

- Live `state` name and encoding, `next_state`, and `timer_count` with a progress bar.
- 3-bit readouts for `road_a` and `road_b` with little lamp indicators.
- Clock slider from 0.5 to 10 Hz, a pause button, and a **Step posedge** button so you can walk through the FSM one clock edge at a time.
- Editable `GREEN_TICKS`, `YELLOW_TICKS` and `ALL_RED_TICKS`.
- A scrolling EPWave-style timing diagram along the bottom: `clk`, `rst_n`, `state`, `road_a`, `road_b`.

**The 3D side**

- A procedural intersection built entirely in code: asphalt, lane markings, stop lines, crosswalks, sidewalks, streetlights, trees and a few blocks of buildings.
- Four cantilevered signal poles, each with a three-lens head that lights up from the output bits.
- Twelve cars (sedans, SUVs, trucks) that go straight, turn left or turn right. They queue up, keep their distance, stop at the white line on red or yellow, and give way on left turns.
- Camera presets (isometric, Road A, Road B, top-down) plus free orbiting.
- A day / dusk switch. Lighting uses a procedural sky, image-based reflections, soft sun shadows, and a few baked touches (an ambient-occlusion map on the ground, darkened building bases, contact shadows under cars).

## Controls cheat sheet

| Control | What it does |
| --- | --- |
| Frequency slider | Sets `clk` from 0.5 Hz to 10 Hz |
| Pause clk / Step posedge | Freeze the clock, then fire single rising edges |
| Pull rst_n low | Asynchronous reset, held until you release it |
| Apply parameters | Sets the three tick parameters (see the note below) |
| Camera buttons | Jump to a preset view; drag to orbit, scroll to zoom |
| Day / dusk | Swaps the sky, sun and lighting |

## How the RTL maps to the JavaScript

| Verilog | JavaScript |
| --- | --- |
| `always @(*)` next-state `case` | `nextStateOf(s, t)` |
| `always @(posedge clk or negedge rst_n)` | `posedgeClk()` and the reset button |
| Moore output block | `roadA(state)` / `roadB(state)` |
| `always @(negedge clk)` safety check in the testbench | `safetyMonitor()` |

Only the safety monitor from the testbench is ported. The scripted step-by-step checks at the end of the testbench aren't, because the interactive controls let you do the same thing by hand.

## Good to know

- **Parameters reset the controller.** In Verilog, parameters are fixed when the design is elaborated. Changing them live in the browser acts like re-instantiating the module, so *Apply parameters* also resets state and `timer_count`. Without that, shrinking a limit while `timer_count` was already past it would leave the timer waiting for a value it never hits (the RTL compares with `==`).
- **Cars follow the clock.** Vehicle speed is scaled with the clock frequency (clamped between 0.5x and 4x) so a three-tick yellow stays long enough for cars to react. Above 4 Hz the traffic stops speeding up, and a car that is too close to stop can still run a very short yellow.
- **Cross-traffic checks are simple.** Cars won't enter the junction while a crossing-road car is inside it, but this is a visual demo, not a traffic engineering model.
- Performance depends on your GPU. Shadows and the environment lighting are the heavy parts.

## Repo layout

```
traffic-controller-3d/
├── index.html                 # the whole simulation (HTML, CSS and JS in one file)
├── rtl/
│   ├── traffic_controller.v   # the FSM
│   └── tb_traffic_controller.v  # self-checking testbench
├── sim/Makefile               # run the testbench with Icarus Verilog
├── test/fsm.test.js           # tests for the JavaScript port
├── docs/ARCHITECTURE.md       # how the page is put together
├── .github/workflows/         # CI and GitHub Pages deploy
├── package.json
├── CONTRIBUTING.md
├── LICENSE
└── README.md
```

## Running the tests

**JavaScript port** (needs Node 18 or newer, no dependencies):

```
npm test
```

The tests replay the testbench sequence, check the asynchronous reset and the invalid-state recovery, and fuzz the safety rule over 200 random parameter sets. They load the FSM straight out of `index.html`, so they test the code the page actually runs.

**Verilog testbench** (needs [Icarus Verilog](https://steveicarus.github.io/iverilog/)):

```
make -C sim run      # prints PASS lines and ALL TRAFFIC CONTROLLER TESTS PASSED.
make -C sim wave     # opens traffic_controller.vcd in GTKWave
```

The testbench uses SystemVerilog's `$fatal`, so the Makefile compiles with `-g2012`.

## Publishing on GitHub Pages

The workflow in `.github/workflows/pages.yml` deploys `index.html` whenever you push to `main`. In your repo settings, set **Pages > Source** to **GitHub Actions**. You can also just run `npm start` for a local server on port 8080.

More detail on how the page works is in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Built with

- [Three.js](https://threejs.org/) r128 for the 3D scene
- Plain HTML, CSS and JavaScript for everything else
- Verilog-2001 for the original design

## License

MIT. See [`LICENSE`](LICENSE) and replace the placeholder name with yours.
