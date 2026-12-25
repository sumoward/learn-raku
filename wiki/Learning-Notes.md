# Learning Notes

Use the [lesson index](https://github.com/sumoward/learn-raku/blob/master/lessons/README.md)
for runnable examples and exercises.

## Separate shape from meaning

A token that matches four year digits, two month digits, and two day
digits still accepts the shape of February 30. The grammar handles
shape; the action checks whether it can construct a real `DateTime`.
Try changing a valid date in the example log and watch the unparsed
count increase without losing the other events.

`token` and `rule` ratchet by default; `rule` also enables `:sigspace`.
In the [grammar lesson](https://github.com/sumoward/learn-raku/blob/master/lessons/02-grammars-and-actions.raku),
compare the backtracking `regex` and non-backtracking `token` on the
same short input.

## Keep values separate from their display

`0.10 + 0.20` is exactly `0.3` as a `Rat`. A four-place text report
prints `0.00001` as `0.0000`, but JSON keeps `0.00001`. The
[exact arithmetic lesson](https://github.com/sumoward/learn-raku/blob/master/lessons/05-exact-rat-arithmetic.raku)
shows the underlying fraction with `.nude`.

## Test the command, not just the functions

In the example, `--fail-on-error` exits 1 because an `ERROR` survives the
default filter. Try it again with `--agent=lead`: the same log now exits
0 because the error belongs to a different agent. Test both cases as
the [CLI suite](https://github.com/sumoward/learn-raku/blob/master/t/03-cli.t)
does. Read [AI Lessons Learned](AI-Lessons-Learned) for more examples
where runtime checks corrected a plausible assumption.
