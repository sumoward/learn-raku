# Setup and Build

Install [Rakudo](https://rakudo.org/downloads), then check `raku --version`.
SwarmLog has been tested on 2022.02 and 2026.11. No build or package
installation is required after cloning:

```sh
git clone https://github.com/sumoward/learn-raku.git
cd learn-raku
raku bin/swarm-log examples/swarm.log
raku bin/swarm-log --json --expect=lead,worker-1,worker-2,worker-3,worker-4 < examples/swarm.log
```

The sample has 11 valid events and two unparsed lines. With those
expectations, the missing agent is `worker-4`. Compare the first
command's output with the
[demo fixture](https://github.com/sumoward/learn-raku/blob/master/examples/demo-output.txt),
which additionally displays the missing-agent line because it was run
with `--expect`.

Run the suite with Perl's `prove` TAP runner; use any one `raku -Ilib t/...`
command directly if you don't have `prove`:

```sh
prove -v -e 'raku -Ilib' t/*.t
for lesson in lessons/*.raku; do raku "$lesson" || exit; done
```

The [CI workflow](https://github.com/sumoward/learn-raku/blob/master/.github/workflows/ci.yml)
runs tests, the demo, and the lessons on pushes and pull requests.
Continue with [Topics and Structure](Topics-and-Structure).
