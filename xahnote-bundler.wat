;; XahNote bundler Hook.
;; For wallets whose other Hooks refuse XahNote's one-approval save (an Invoke the
;; account sends itself, with the notes in its Blob). It is installed in the first
;; Hook position, so it runs before the others.
;;
;; It acts only when ALL of these hold:
;;   - the transaction is an Invoke (type 99),
;;   - the wallet this Hook is on sent it (so only the owner's own signature counts),
;;   - it has no Destination (a save to itself),
;;   - it carries the Hook parameter "XahNote" (added by XahNote to every bundle).
;; Then it skips the Hooks whose hashes were given at install time as the
;; parameters S0 to S8 (hook_skip), for this one transaction only, and accepts.
;; Every other transaction passes straight through and the other Hooks run as before.
(module
  (import "env" "_g" (func $_g (param i32 i32) (result i32)))
  (import "env" "accept" (func $accept (param i32 i32 i64) (result i64)))
  (import "env" "otxn_type" (func $otxn_type (result i64)))
  (import "env" "hook_account" (func $hook_account (param i32 i32) (result i64)))
  (import "env" "otxn_field" (func $otxn_field (param i32 i32 i32) (result i64)))
  (import "env" "otxn_param" (func $otxn_param (param i32 i32 i32 i32) (result i64)))
  (import "env" "hook_param" (func $hook_param (param i32 i32 i32 i32) (result i64)))
  (import "env" "hook_skip" (func $hook_skip (param i32 i32 i32) (result i64)))
  (memory (export "memory") 1)
  ;; 1024: parameter name "XahNote"; 1040: "S0" (second byte changed per loop step); 1056: return text
  (data (i32.const 1024) "XahNote")
  (data (i32.const 1040) "S0")
  (data (i32.const 1056) "XahNote bundler")
  (func $cbak (param i32) (result i64)
    i64.const 0)
  (func $hook (param i32) (result i64)
    (local $i i32)
    (drop (call $_g (i32.const 1) (i32.const 1)))
    ;; only an Invoke
    (if (i64.ne (call $otxn_type) (i64.const 99)) (then (drop (call $accept (i32.const 0) (i32.const 0) (i64.const 0)))))
    ;; only one this wallet sent: hook account at 0, sender (sfAccount = 0x80001) at 32
    (if (i64.ne (call $hook_account (i32.const 0) (i32.const 20)) (i64.const 20)) (then (drop (call $accept (i32.const 0) (i32.const 0) (i64.const 0)))))
    (if (i64.ne (call $otxn_field (i32.const 32) (i32.const 20) (i32.const 0x80001)) (i64.const 20)) (then (drop (call $accept (i32.const 0) (i32.const 0) (i64.const 0)))))
    (if (i32.or
          (i32.or
            (i64.ne (i64.load (i32.const 0)) (i64.load (i32.const 32)))
            (i64.ne (i64.load (i32.const 8)) (i64.load (i32.const 40))))
          (i32.ne (i32.load (i32.const 16)) (i32.load (i32.const 48))))
      (then (drop (call $accept (i32.const 0) (i32.const 0) (i64.const 0)))))
    ;; only a save to itself: no Destination (sfDestination = 0x80003)
    (if (i64.eq (call $otxn_field (i32.const 64) (i32.const 20) (i32.const 0x80003)) (i64.const 20)) (then (drop (call $accept (i32.const 0) (i32.const 0) (i64.const 0)))))
    ;; only a XahNote bundle: it carries the parameter "XahNote"
    (if (i64.lt_s (call $otxn_param (i32.const 128) (i32.const 32) (i32.const 1024) (i32.const 7)) (i64.const 1)) (then (drop (call $accept (i32.const 0) (i32.const 0) (i64.const 0)))))
    ;; skip each Hook named at install time (S0..S8): its 32-byte hash goes to 256
    (local.set $i (i32.const 0))
    (loop $next
      (drop (call $_g (i32.const 2) (i32.const 10)))
      (i32.store8 (i32.const 1041) (i32.add (i32.const 48) (local.get $i)))
      (if (i64.eq (call $hook_param (i32.const 256) (i32.const 32) (i32.const 1040) (i32.const 2)) (i64.const 32))
        (then (drop (call $hook_skip (i32.const 256) (i32.const 32) (i32.const 0)))))
      (local.set $i (i32.add (local.get $i) (i32.const 1)))
      (br_if $next (i32.lt_u (local.get $i) (i32.const 9))))
    (drop (call $accept (i32.const 1056) (i32.const 15) (i64.const 0)))
    i64.const 0)
  (export "hook" (func $hook))
  (export "cbak" (func $cbak)))
