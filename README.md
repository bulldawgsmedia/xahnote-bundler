# XahNote bundler

A small [Xahau](https://xahau.network) Hook used by [XahNote](https://xahnote.io).

XahNote saves many notes in one transaction, so you approve once in Xaman. Some wallets have other Hooks that refuse that kind of transaction, which forces XahNote to save in small pieces, with one approval and one fee for each piece. XahNote bundler fixes that for the wallet it is installed on.

## What it does

It is installed in the first Hook position, so it runs before the wallet's other Hooks. For each transaction it checks four things:

1. The transaction is an `Invoke`, the type XahNote uses to save notes.
2. The wallet the Hook is on sent it, so only the owner's own signed transactions count.
3. It has no `Destination`, so it is a save to the wallet itself.
4. It carries the Hook parameter `XahNote`, which XahNote adds to every save bundle.

If all four are true, it calls `hook_skip` for the Hooks named in its install parameters, for that one transaction only, and accepts. If any check fails, it accepts and does nothing else, so the other Hooks run exactly as before.

## What it cannot do

- It cannot sign or send anything. Every transaction is still approved by the wallet owner in Xaman.
- It cannot move or spend XAH or tokens. A XahNote save sends no money.
- It does not act on transactions other people send to the wallet.
- It does not change other Hooks' settings or saved state.

## Install details

| Field | Value |
| --- | --- |
| Hook hash, SHA-512Half of `xahnote-bundler.wasm` | `04777D6111958AF95C72A5B4ADDADD42F0A6D72AF4294F1A7C2EB109E9DAC8FD` |
| Size | 527 bytes |
| `HookApiVersion` | `0` |
| `HookOn` | all zeros: runs on every transaction type except `SetHook` |
| `HookNamespace` | SHA-256 of `XahNote bundler`: `98FCBE243222AE72A5F729ED99D7A6DE198C8268E2E97884544455AD469BC050` |
| Parameters | `S0` to `S8`: the 32-byte hashes of the Hooks to skip |

The XahNote bundle tag is the Hook parameter named `XahNote` (hex `5861684E6F7465`) with value `XNB1` (hex `584E4231`).

XahNote installs it from the fish hook button next to Sign Out. It builds one `SetHook` that puts the bundler in position 0 and moves each existing Hook down one position, copying its hash, namespace, `HookOn`, parameters and grants as they are, with the override flag. Because namespaces stay the same, the other Hooks keep their saved state. Removing it is one `SetHook` that clears only the bundler's position.

## Build and test

The source is WebAssembly text. To rebuild the binary you need `wat2wasm` from [WABT](https://github.com/WebAssembly/wabt):

```
npm run build
```

The test runs the binary against a stand-in for the Hook API and needs only Node.js 18 or newer:

```
npm test
```

## Status

The checks above are tested against the stand-in. The Hook has not yet run on Xahau mainnet. If Xahau refuses the install, nothing changes on the wallet.
