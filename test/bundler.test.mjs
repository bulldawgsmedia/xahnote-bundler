// Runs xahnote-bundler.wasm against a stand-in for the Xahau Hook API and checks exactly when it skips other Hooks.
// Run with: node test/bundler.test.mjs
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";

const wasm = readFileSync(new URL("../xahnote-bundler.wasm", import.meta.url));
const OWNER = new Uint8Array(20).fill(7);
const OTHER = new Uint8Array(20).fill(9);
class Accepted extends Error {}

function run(tx, params = { S0: new Uint8Array(32).fill(1), S1: new Uint8Array(32).fill(2) }) {
  const skipped = [];
  let mem;
  const bytes = (p, n) => new Uint8Array(mem.buffer, p, n);
  const write = (p, n, v) => { if (v.length > n) return -4n; bytes(p, v.length).set(v); return BigInt(v.length); };
  const text = (p, n) => new TextDecoder().decode(bytes(p, n));
  const env = {
    _g: () => 1,
    accept: () => { throw new Accepted(); },
    otxn_type: () => BigInt(tx.type),
    hook_account: (p, n) => write(p, n, OWNER),
    otxn_field: (p, n, f) => (f === 0x80001 ? write(p, n, tx.from) : f === 0x80003 && tx.dest ? write(p, n, tx.dest) : -5n),
    otxn_param: (p, n, k, kl) => (text(k, kl) === "XahNote" && tx.tagged ? write(p, n, new TextEncoder().encode("XNB1")) : -5n),
    hook_param: (p, n, k, kl) => (params[text(k, kl)] ? write(p, n, params[text(k, kl)]) : -5n),
    hook_skip: (p) => { skipped.push(bytes(p, 32)[0]); return 1n; },
  };
  const inst = new WebAssembly.Instance(new WebAssembly.Module(wasm), { env });
  mem = inst.exports.memory;
  try { inst.exports.hook(0); } catch (e) { if (!(e instanceof Accepted)) throw e; }
  return skipped;
}

// The owner's own tagged XahNote bundle: the named Hooks are skipped.
assert.deepEqual(run({ type: 99, from: OWNER, tagged: true }), [1, 2]);
// Anything else: nothing is skipped, so the other Hooks run as before.
assert.deepEqual(run({ type: 99, from: OWNER, tagged: false }), [], "untagged Invoke");
assert.deepEqual(run({ type: 99, from: OTHER, tagged: true }), [], "sent by someone else");
assert.deepEqual(run({ type: 99, from: OWNER, dest: OTHER, tagged: true }), [], "addressed to another account");
assert.deepEqual(run({ type: 0, from: OWNER, tagged: true }), [], "a Payment");
assert.deepEqual(run({ type: 3, from: OWNER, tagged: true }), [], "an AccountSet");
// Up to nine Hook hashes can be named.
const nine = Object.fromEntries(Array.from({ length: 9 }, (_, i) => ["S" + i, new Uint8Array(32).fill(i + 1)]));
assert.deepEqual(run({ type: 99, from: OWNER, tagged: true }, nine), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
console.log("All XahNote bundler checks passed.");
