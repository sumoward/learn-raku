# Topics and Structure

Follow one log line from input to output:

1. The [CLI](https://github.com/sumoward/learn-raku/blob/master/bin/swarm-log)
   receives filenames or reads stdin. The signature of `MAIN` supplies
   the positional arguments, named options, and generated usage.
2. In [SwarmLog](https://github.com/sumoward/learn-raku/blob/master/lib/SwarmLog.rakumod),
   `Grammar` captures the timestamp, severity, agent, fields, and message.
   `Actions` validates semantic values and attaches an `Event` with
   `make`. Use `.made` to fetch that event from the match.
3. `parse-lines` skips comments and blanks and returns both accepted
   events and rejected lines. `filter-events` compares `Level` ordinals
   and uses an `any` junction to match agent names.
4. `summarise` uses a `Bag` for frequencies, set difference for missing
   agents, and exact rationals for costs. `to-json` dispatches on the
   value's type; the text report formats numbers for display instead.

To follow those steps with real inputs, try the
[lesson index](https://github.com/sumoward/learn-raku/blob/master/lessons/README.md)
and the [grammar tests](https://github.com/sumoward/learn-raku/blob/master/t/01-grammar.t).
Continue to [Learning Notes](Learning-Notes) for examples to change.
