# Contributing

Thanks for taking a look. This is a small project, so the rules are light.

- **Keep the RTL and the JavaScript port in step.** If you change `rtl/traffic_controller.v`, update the "Verilog port" block in `index.html` to match, and extend `test/fsm.test.js`.
- **Run the checks before you open a PR.** `npm test` runs the JavaScript tests. `make -C sim run` runs the Verilog testbench (needs Icarus Verilog).
- **Stay single-file for the page.** `index.html` should keep working when opened straight from disk, with only the CDN scripts as external dependencies.
- **Small PRs are easier to review.** One idea per pull request, with a sentence or two on what you changed and why.

Bug reports are welcome. A browser name and version, plus what you expected to see, is usually enough.
