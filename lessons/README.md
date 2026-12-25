# Learn Raku with SwarmLog

Each lesson is a standalone script with an exercise at the end. Start at
the repository root with [Rakudo](https://rakudo.org/downloads) installed.
The lessons use core Raku and the local SwarmLog module; no packages to
install.

```sh
raku lessons/01-types-and-enums.raku
for lesson in lessons/*.raku; do raku "$lesson" || exit; done
```

| Lesson | What you will learn |
| --- | --- |
| [01 — Types and enums](01-types-and-enums.raku) | Dynamic and typed variables, subsets, and severity enums |
| [02 — Grammars and actions](02-grammars-and-actions.raku) | Parse a small log line, compare `token`, `rule`, and `regex`, and build a result |
| [03 — Junctions](03-junctions.raku) | Compare against choices and autothread a call |
| [04 — Sets and bags](04-sets-and-bags.raku) | Count events and find missing agents |
| [05 — Exact Rat arithmetic](05-exact-rat-arithmetic.raku) | Contrast rational and floating-point arithmetic and format costs |
| [06 — Multi dispatch](06-multi-dispatch.raku) | Write type-specific candidates and recurse over a collection |
| [07 — MAIN, CLI and I/O](07-main-cli-and-io.raku) | Define parameters, show usage, and sample a log lazily |
| [08 — Testing a grammar and a CLI](08-testing-and-cli.raku) | Write subtests and check the output and status of a child process |

To experiment with lesson 07's CLI:

```sh
raku lessons/07-main-cli-and-io.raku --help
raku lessons/07-main-cli-and-io.raku --limit=2 examples/swarm.log
```

Then try the full [SwarmLog CLI](../README.md#run-it) and compare the
lessons with [the implementation](../lib/SwarmLog.rakumod).
