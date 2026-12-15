// Tests the JavaScript port of traffic_controller that lives inside index.html.
// It extracts the "Verilog port" block from the page, so the page and the tests can never drift apart.
// Run with:  node test/fsm.test.js
'use strict';
const fs = require('fs');
const path = require('path');
const assert = require('assert');

const html = fs.readFileSync(path.join(__dirname, '..', 'index.html'), 'utf8');
const a = html.indexOf('/* ========== Verilog port');
const b = html.indexOf('/* ========== clock, history');
assert(a > -1 && b > a, 'could not find the FSM block in index.html');

const load = () => new Function(html.slice(a, b) + `
  return {
    edge: posedgeClk,
    get state(){return state}, set state(v){state=v},
    get tc(){return timer_count}, set tc(v){timer_count=v},
    set rst(v){rst_n=v},
    params(g,y,r){P={G:g,Y:y,R:r}},
    A: () => roadA(state), B: () => roadB(state),
    monitor: safetyMonitor, stats: () => ({checks, violations})
  };`)();

const RED = 4, YELLOW = 2, GREEN = 1;
const reset = d => { d.rst = 0; d.state = 0; d.tc = 0; d.rst = 1; };   // async reset, then release
let passed = 0;
const test = (name, fn) => { fn(); passed++; console.log('  ok  ' + name); };
const expect = (d, st, A, B) => {
  assert.strictEqual(d.state, st, 'state');
  assert.strictEqual(d.A(), A, 'road_a');
  assert.strictEqual(d.B(), B, 'road_b');
};

test('mirrors the sequence in tb_traffic_controller (4 / 2 / 1 ticks)', () => {
  const d = load(); d.params(4, 2, 1); reset(d);
  expect(d, 0, GREEN, RED);
  for (let i = 0; i < 3; i++) { d.edge(); expect(d, 0, GREEN, RED); }
  d.edge(); expect(d, 1, YELLOW, RED);
  d.edge(); expect(d, 1, YELLOW, RED);
  d.edge(); expect(d, 2, RED, RED);
  d.edge(); expect(d, 3, RED, GREEN);
  for (let i = 0; i < 3; i++) { d.edge(); expect(d, 3, RED, GREEN); }
  d.edge(); expect(d, 4, RED, YELLOW);
  d.edge(); expect(d, 4, RED, YELLOW);
  d.edge(); expect(d, 5, RED, RED);
  d.edge(); expect(d, 0, GREEN, RED);
});

test('asynchronous reset mid-cycle returns to S_A_GREEN with timer_count = 0', () => {
  const d = load(); d.params(4, 2, 1); reset(d);
  for (let i = 0; i < 6; i++) d.edge();
  assert.notStrictEqual(d.state, 0);
  d.rst = 0; d.state = 0; d.tc = 0;
  expect(d, 0, GREEN, RED); assert.strictEqual(d.tc, 0);
});

test('clock edges are ignored while rst_n is low', () => {
  const d = load(); d.params(4, 2, 1); reset(d);
  d.rst = 0;
  for (let i = 0; i < 20; i++) d.edge();
  expect(d, 0, GREEN, RED); assert.strictEqual(d.tc, 0);
});

test('timer_count restarts at 0 on every state change', () => {
  const d = load(); d.params(3, 2, 2); reset(d);
  let prev = d.state;
  for (let i = 0; i < 60; i++) { d.edge(); if (d.state !== prev) assert.strictEqual(d.tc, 0); prev = d.state; }
});

test('default parameters give a 30-edge full cycle (2 x (10 + 3 + 2))', () => {
  const d = load(); d.params(10, 3, 2); reset(d);
  let n = 0, left = false;
  for (;;) { d.edge(); n++; if (d.state !== 0) left = true; if (left && d.state === 0) break; assert(n < 100, 'cycle never closed'); }
  assert.strictEqual(n, 30);
});

test('an invalid state recovers to S_A_GREEN on the next edge', () => {
  const d = load(); d.params(4, 2, 1); reset(d);
  d.state = 7; d.edge();
  assert.strictEqual(d.state, 0);
});

test('safety rule holds on every edge for 200 random parameter sets', () => {
  for (let n = 0; n < 200; n++) {
    const d = load(), r = () => 1 + Math.floor(Math.random() * 8);
    d.params(r(), r(), r()); reset(d);
    for (let i = 0; i < 400; i++) { d.edge(); d.monitor(); assert(d.state <= 5, 'state out of range'); }
    assert.strictEqual(d.stats().violations, 0);
  }
});

console.log('\n' + passed + ' tests passed.');
