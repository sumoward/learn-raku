# AI lessons learned

What the AI got wrong while building SwarmLog, and what Raku taught.

## What Raku does differently

- **Grammars are part of the language**, not a library. A `grammar`
  declares shape with `token`s (ratcheting, no backtracking) and
  longest-token alternation; an actions class builds objects with
  `make`/`.made` as rules match. Parsing a log line reads like the
  format specification itself.
- **Decimals can stay exact.** `0.1 + 0.2` is `0.3` because these
  literals are `Rat`. Keep report formatting separate from the sum.
- **`MAIN` is the CLI framework.** Named parameters become `--options`,
  `Bool` parameters become flags, and `--help` is generated. Coercion
  behavior is worth checking on the compiler versions you support.
- **Junctions, bags and sets are core.** `$agent eq any(@wanted)`,
  `Bag` for counted sets, `(Set.new(@expect) (-) Set.new(@seen))` for
  "who never reported" — each is one expression.
- **Multi dispatch** replaces type-switch boilerplate: the JSON writer
  is one `multi sub to-json` candidate per type.
- **Enums are real types** with names and ordinals, so severity filtering
  is a numeric comparison and `[NOTICE]` simply does not match the grammar.

## What the AI got wrong in the original build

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

## What the review surfaced

1. **A date-shaped string isn't necessarily a date.** The grammar
   accepted the shape of `2026-02-30`, but `DateTime.new` threw in the
   action. The regression test puts invalid records beside valid ones
   to verify that one bad record neither stops the report nor hides
   the records around it.
2. **Exact arithmetic doesn't guarantee exact output.** Formatting a
   rational with `%.4f` turned `0.00001` into `0.0000` in JSON.
   Four places are useful in the text report; the JSON writer now
   emits terminating decimals exactly. Review verified the result
   with a separate JSON decoder as well as Raku tests.
3. **Test CLI binding on both Rakudo releases.** The original
   `Level` parameter accepted `--level=WARN` on 2026.11 but printed
   usage and exited 2 on 2022.02. The CLI now receives a string and
   explicitly maps it to the enum, with process tests on both releases.
4. **`rule` isn't the backtracking form.** Both `token` and `rule`
   ratchet by default. `rule` adds `:sigspace`; `regex` backtracks by
   default. A tiny runnable comparison in the
   [grammar lesson](https://github.com/sumoward/learn-raku/blob/master/lessons/02-grammars-and-actions.raku)
   shows the difference more clearly than a comment alone.
