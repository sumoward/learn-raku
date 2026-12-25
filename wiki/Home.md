# Learn Raku

I use this repository as my learning and showcase space for Raku: small
programs, notes, and experiments as I work through the language.

The first sample app is **SwarmLog**, a grammar-based parser and
summariser for Pi/tmux swarm log lines. It reads lines like

```text
2026-12-22T09:15:41Z [ERROR] worker-2 task=prompt-42 retry=2 dur=98.4s | Basalt returned 429, backing off
```

and reports events by level and agent, problems, total tokens and exact
cost, the slowest task, agents that never reported, and any lines it
could not parse. Run it with `raku bin/swarm-log examples/swarm.log`;
see the README for options (`--level`, `--agent`, `--expect`, `--json`,
`--fail-on-error`).

Start here:

- [Setup and Build](Setup-and-Build) — install Rakudo, run the CLI, and test the project
- [Topics and Structure](Topics-and-Structure) — follow a record through the parser and report
- [Learning Notes](Learning-Notes) — worked examples and exercises
- [AI Lessons Learned](AI-Lessons-Learned) — what the AI got wrong and what Raku taught
- [Ideas](Ideas) — extension ideas found while building
- [Build Log](Build-Log) — how the sample app was built
