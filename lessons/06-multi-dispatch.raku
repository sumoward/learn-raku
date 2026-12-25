use lib $?FILE.IO.parent.parent.add('lib').Str;
use SwarmLog;

# All candidates share a name. A call selects the best matching signature.
multi sub render(Str:D $value --> Str) { to-json($value) }
multi sub render(Int:D $value --> Str) { $value.Str }
multi sub render(Positional:D $items --> Str) {
    # Each element is dispatched again according to its own type.
    '[' ~ $items.map({ render($_) }).join(', ') ~ ']';
}

say render('worker-2');
say render(7);
say render(['worker-2', 7, ['retry', 2]]);

# SwarmLog adds candidates for other types, including Hash and Bool.
say to-json(%(agent => 'worker-2', retries => 2, active => True));

# Exercise: Add a Bool:D candidate that returns 'true' or 'false'.
# Exercise: Add a Rational:D candidate delegating to to-json and render [0.00001].
