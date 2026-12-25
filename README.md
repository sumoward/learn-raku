# Learn Raku — swarm log parser

I use this repository as my learning and showcase space for Raku. The
sample app is **SwarmLog**: a grammar-based parser and summariser for the
log lines my Pi/tmux agent swarm produces — the use case Raku's grammars
were born for.

## The log format

One event per line: timestamp, level, agent, `key=value` fields, then a
free-text message after `|`:

```text
2026-12-22T09:14:03Z [INFO] lead task=prompt-42 pane=%3 tokens=0 cost=0.00 | dispatching 3 workers
2026-12-22T09:15:41Z [ERROR] worker-2 task=prompt-42 model=basalt/qwen4 retry=2 dur=98.4s | Basalt returned 429, backing off
```

Blank lines and `#` comments are ignored. Lines with invalid syntax,
dates, or numeric fields are reported as unparsed; a bad record does not
stop the report. `tokens` takes a nonnegative integer; `cost` and `dur`
take nonnegative decimals (`dur` can end in `s`). Other fields can carry
bare values or double-quoted text.

## Run it

Install [Rakudo](https://rakudo.org/downloads), the Raku compiler, then
run these commands from the repository root. SwarmLog uses only core Raku
and has been tested on Rakudo 2022.02 and 2026.11.

```sh
raku bin/swarm-log examples/swarm.log
raku bin/swarm-log --level=WARN --agent=lead --agent=worker-2 examples/swarm.log
raku bin/swarm-log --json --expect=lead,worker-1,worker-2,worker-3 examples/swarm.log
raku bin/swarm-log --fail-on-error < examples/swarm.log  # exit 1 for this sample
raku bin/swarm-log --help                            # generated from MAIN's signature
```

`--level` keeps events at or above the selected severity; repeat
`--agent` to include more than one agent. `--expect` reports requested
agents absent from the filtered events. With `--fail-on-error`, the
command still writes its report and exits 1 only if an `ERROR` event
remains **after** filtering. Without the flag, an error-level event
alone does not change the exit status.

## Demo

`raku bin/swarm-log --expect=lead,worker-1,worker-2,worker-3,worker-4 examples/swarm.log`
(full output in [`examples/demo-output.txt`](examples/demo-output.txt)):

```text
Swarm log summary
  events parsed : 11  (unparsed lines: 2)
  time span     : 2026-12-22T09:14:03Z .. 2026-12-22T09:25:02Z
  by level      : DEBUG=3 ERROR=1 INFO=6 WARN=1
  by agent      : lead=3 worker-1=2 worker-2=4 worker-3=2
  missing agents: worker-4
  total tokens  : 14435
  total cost    : $0.3000 (exact Rat arithmetic)
  slowest       : lead task=prompt-42 628s — merging worker branches
  problems (2):
    2026-12-22T09:15:41Z [ERROR] worker-2 task=prompt-42 | Basalt returned 429, backing off
    2026-12-22T09:17:20Z [WARN] worker-2 task=prompt-42 | retrying after backoff
```

## Tests

Run the grammar, summary, and CLI tests with Perl's `prove` TAP runner:

```sh
prove -v -e 'raku -Ilib' t/*.t
```

Without `prove`, run each file directly with `raku -Ilib`, for example
`raku -Ilib t/01-grammar.t`.

## What this demonstrates about Raku

- **Grammars + actions** (`lib/SwarmLog.rakumod`): both `token` and
  `rule` ratchet (they do not backtrack by default); `rule` also enables
  `:sigspace`, which makes pattern whitespace significant. `regex`
  backtracks by default. `Actions` builds `Event` objects with
  `make`/`.made` as the grammar matches.
- **Exact decimals**: `0.10 + 0.20` is exactly `0.3` in `Rat` arithmetic.
  SwarmLog sums costs as exact rationals, displays four decimal places
  in the text report, and emits exact decimal numbers in JSON. For
  example, a cost of `0.00001` displays as `$0.0000` in text but remains
  `0.00001` in JSON.
- **Junctions**: `$agent eq any(@wanted)` tests one value against many.
- **Bags and sets**: `Bag` counts events by level/agent; set difference
  `(Set.new(@expect) (-) Set.new(@seen))` finds agents that never reported.
- **Multi dispatch**: the JSON writer is one `multi sub to-json` candidate
  per type (core Raku has no JSON; `JSON::Fast` is the ecosystem choice).
- **`MAIN` is the CLI**: named parameters become `--options`, and
  `--help` is generated from the signature. The CLI validates the
  severity name and converts it to a `Level` explicitly.
- **Lazy I/O**: `IO.lines` reads one line at a time on demand, but
  `parse-lines` retains parsed records and rejected lines in memory.
  The report is not a constant-memory streaming aggregation.

## Lessons and wiki

Start with the [eight runnable lessons](lessons/README.md). They go from
types and grammars to testing and include exercises you can try in
each script.

The [wiki pages](wiki/) are also available in this repository while the
[GitHub wiki](https://github.com/sumoward/learn-raku/wiki) awaits its
first page. Start with [Home](wiki/Home.md) or read the
[AI lessons learned](wiki/AI-Lessons-Learned.md).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Participation is covered by
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md). For security issues, see
[SECURITY.md](SECURITY.md).

## Licence

MIT — see [LICENSE](LICENSE).
