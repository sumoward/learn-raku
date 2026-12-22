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

Blank lines and `#` comments are ignored. Lines that do not match the
grammar are reported as unparsed, never guessed at.

## Run it

You need Rakudo (the Raku compiler): <https://rakudo.org/downloads>.
No dependencies — core Raku only.

```sh
raku bin/swarm-log examples/swarm.log
raku bin/swarm-log --level=WARN --agent=lead --agent=worker-2 examples/swarm.log
raku bin/swarm-log --json --expect=lead,worker-1,worker-2,worker-3 examples/swarm.log
cat swarm.log | raku bin/swarm-log --fail-on-error   # exit 1 if any ERROR
raku bin/swarm-log --help                            # generated from MAIN's signature
```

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

Raku's core `Test` module, 32 assertions:

```sh
raku -Ilib t/01-grammar.t
raku -Ilib t/02-summary.t
```

## What this demonstrates about Raku

- **Grammars + actions** (`lib/SwarmLog.rakumod`): the `grammar Grammar`
  declares the log line's shape with ratcheting `token`s and
  longest-token alternation; `class Actions` builds `Event` objects with
  `make`/`.made` as rules match.
- **Exact decimals**: `0.10 + 0.20` is exactly `0.3` — decimal literals
  are `Rat`, so cost totals need no floating-point rounding.
- **Junctions**: `$agent eq any(@wanted)` tests one value against many.
- **Bags and sets**: `Bag` counts events by level/agent; set difference
  `(Set.new(@expect) (-) Set.new(@seen))` finds agents that never reported.
- **Multi dispatch**: the JSON writer is one `multi sub to-json` candidate
  per type (core Raku has no JSON; `JSON::Fast` is the ecosystem choice).
- **`MAIN` is the CLI**: named parameters become `--options`, a `Level`
  parameter makes `--level=WARN` coerce to the enum, and `--help` is
  generated from the signature.
- **Lazy IO**: `IO.lines` streams the log through the parser on demand.

## Documentation

- Wiki: https://github.com/sumoward/learn-raku/wiki
- AI lessons learned: https://github.com/sumoward/learn-raku/wiki/AI-Lessons-Learned

Seed pages for the wiki are kept in [`wiki/`](wiki/) in this repository
until they are published to the GitHub wiki. CI is staged at
[`docs/github-actions-ci.yml`](docs/github-actions-ci.yml).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Participation is covered by
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md). For security issues, see
[SECURITY.md](SECURITY.md).

## Licence

MIT — see [LICENSE](LICENSE).
