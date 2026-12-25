# Build log

## 2026-12-22 — Day 6 of the learn-repo series: SwarmLog

- Checked the repo first: scaffold-only (head `275d256`), so no duplicate work.
- No Raku was installed on the build box and `apt` crawled, so I fetched
  the portable Rakudo 2026.11 tarball from rakudo.org and ran from there.
- Designed the log format around a `|` separator (header fields, then
  free-text message) specifically so the grammar's ratcheting `token`s
  never need to backtrack.
- Wrote `lib/SwarmLog.rakumod` (grammar, actions, `Event`, summary, JSON
  writer), `bin/swarm-log` (CLI from `MAIN`'s signature), an example log
  with two deliberately unparseable lines, and 32 `Test` assertions in
  `t/01-grammar.t` and `t/02-summary.t` — all passing on Rakudo 2026.11.
- Verified the CLI end to end: text summary, `--json`, `--level=WARN`,
  repeated `--agent`, stdin, `--expect` missing-agent detection, and
  `--fail-on-error` exit code.
- Community standards were already complete in the scaffold (including
  `ACCESSIBILITY.md`); the build replaced the placeholder README. The
  original CI recipe was staged in the docs; the review moved it to
  [the active workflow](https://github.com/sumoward/learn-raku/blob/master/.github/workflows/ci.yml).
