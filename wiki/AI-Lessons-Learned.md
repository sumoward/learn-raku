# AI lessons learned

What the AI got wrong while building SwarmLog, and what Raku taught.

## What Raku does differently

- **Grammars are part of the language**, not a library. A `grammar`
  declares shape with `token`s (ratcheting, no backtracking) and
  longest-token alternation; an actions class builds objects with
  `make`/`.made` as rules match. Parsing a log line reads like the
  format specification itself.
- **Decimals are exact.** `0.1 + 0.2` is `0.3` because decimal literals
  are `Rat`. Money sums need no rounding strategy.
- **`MAIN` is the CLI framework.** Named parameters become `--options`,
  `Bool` parameters become flags, `--help` is generated — and parameter
  types drive coercion: a `Level`-typed parameter makes `--level=WARN`
  arrive as the enum value.
- **Junctions, bags and sets are core.** `$agent eq any(@wanted)`,
  `Bag` for counted sets, `(Set.new(@expect) (-) Set.new(@seen))` for
  "who never reported" — each is one expression.
- **Multi dispatch** replaces type-switch boilerplate: the JSON writer
  is one `multi sub to-json` candidate per type.
- **Enums are real types** with names and ordinals, so severity filtering
  is a numeric comparison and `[NOTICE]` simply does not match the grammar.

## What the AI got wrong

1. **Assumed the toolchain existed.** No `raku` on the box; `apt` crawled
   for minutes. The portable Rakudo tarball from rakudo.org worked
   immediately. Check the toolchain first (same lesson as Ruby day).
2. **`--level=WARN` was rejected by a `Str` parameter.** Because the
   `Level` enum is exported, Raku's `MAIN` argument parser interprets
   `WARN` as the enum value, which is not a `Str`, so the signature did
   not match and it printed usage. Lowercase `warn` worked, which was the
   clue. The fix was the idiomatic one: type the parameter `Level` and
   let `MAIN` coerce.
3. **A typed `Str :@agent` does not collect repeated flags.** `--agent=lead`
   failed signature matching; untyped `:@agent` collects
   `--agent=lead --agent=worker-2` correctly.
4. **`DEBUG or die` dies.** `DEBUG` is enum value 0, false in Bool
   context, so `Level::{$str} or die ...` rejected the default. Use
   `// die` (defined-or) when 0 is a legitimate value.
5. **`multi sub to-json(Nil)` never matches.** A stored `Nil` arrives as
   a type object; the candidate needs `Any:U`. The error message listed
   every candidate signature, which made this quick to find.
6. **Quoted-value unquoting via `subst` closure lost the capture.**
   `subst(/^ '"' (.*) '"' $/, { $0 })` produced an empty string (with a
   "Use of Nil in string context" warning) because `$0` inside the
   closure is not the substitution's match. Plain `substr(1, *-1)` is
   clearer and correct.
7. **`<lead>` is a `Str`, not a list.** Passing `agent => <lead>` to a
   parameter typed `@agent` failed binding; a one-word angle list is a
   single string. `['lead']` is unambiguous.
8. **Test plan miscount.** `plan 15` with 16 assertions ran — Raku's
   `Test` reported it and exited non-zero, exactly as it should.
9. **Format design is grammar design.** Putting the free-text message
   before the fields would have needed backtracking that ratcheting
   `token`s refuse to do. Fields-then-`|`-then-message parses in one
   left-to-right pass.
