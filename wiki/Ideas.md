# Ideas

Extension ideas discovered while building SwarmLog:

1. **Proto-token log dialects** — use `proto token line` with `is sym<...>`
   candidates so swarm, tmux and Ollama log shapes each get their own
   grammar rule and new formats are added without touching the old ones.
2. **Grammar inheritance** — a base `Timestamped` grammar that other log
   grammars inherit from, sharing the timestamp/level tokens.
3. **Live tail mode** — `IO::Notification` or a lazy `lines` loop over a
   growing file, printing problems as they happen; Raku's `Supply`/`react`
   would make this a lesson in its concurrency model.
4. **Percentiles** — duration p50/p95 per agent; lazy `Seq`s and
   `sort`/`skip` make the statistics a few lines.
5. **Cost ledger export** — emit the per-task cost/token totals as CSV for
   the swarm ledger, leaning on exact `Rat` sums.
6. **Pod6 documentation** — document the module with Pod and render it;
   Raku treats documentation as a first-class, queryable part of the code.
7. **zef packaging** — publish the distribution properly (`META6.json` is
   already in place) so `zef install` works.
8. **Fuzz the grammar** — generate mutated log lines and assert the parser
   never crashes, only reports unparsed.
