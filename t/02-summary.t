use Test;
use SwarmLog;

plan 19;

my %parsed = parse-lines([
    '# a comment line',
    '',
    '2026-12-22T09:14:03Z [INFO] lead task=prompt-42 tokens=100 cost=0.10 dur=10.0s | dispatching',
    '2026-12-22T09:15:41Z [ERROR] worker-2 task=prompt-42 tokens=200 cost=0.20 dur=98.4s | Basalt returned 429',
    '2026-12-22T09:17:20Z [WARN] worker-2 task=prompt-42 | retrying',
    'not a log line',
]);
is %parsed<events>.elems, 3, 'comments and blanks skipped, 3 events parsed';
is %parsed<unparsed>.elems, 1, 'the malformed line is reported, not dropped';

my @events = %parsed<events>.list;
my %summary = summarise(@events, expect => <lead worker-1 worker-2>);
is %summary<total>, 3, 'summary counts events';
is %summary<by-level><ERROR>, 1, 'Bag counts events by level';
is %summary<by-agent><worker-2>, 2, 'Bag counts events by agent';
is %summary<total-tokens>, 300, 'tokens summed across events';
is %summary<total-cost>, 0.3, 'cost summed exactly (0.10 + 0.20)';
is %summary<slowest><agent>, 'worker-2', 'slowest event found by duration';
is %summary<problems>.elems, 2, 'WARN and ERROR are both problems';
is-deeply %summary<missing-agents>, ['worker-1'],
    'set difference finds the agent that never reported';

my @warn-up = filter-events(@events, min-level => WARN);
is @warn-up.elems, 2, 'min-level filters by enum ordinal';

# Junction filter: one comparison against several agent names.
my @both = filter-events(@events, agent => ['lead', 'worker-2']);
is @both.elems, 3, 'junction any() matches either agent';
my @lead-only = filter-events(@events, agent => ['lead']);
is @lead-only.elems, 1, 'single-agent filter';

is to-json(%(b => 1, a => 'x')), '{"a": "x", "b": 1}',
    'JSON writer sorts keys (multi dispatch on Hash)';
is to-json([1, 0.3, Nil, True]), '[1, 0.3, null, true]',
    'JSON writer dispatches per element type';
like to-json(%summary), /'"total": 3'/, 'whole summary serialises to JSON';

subtest 'JSON escapes all C0 characters and string delimiters' => {
    my %short = 8 => '\\b', 9 => '\\t', 10 => '\\n', 12 => '\\f', 13 => '\\r';
    for 0..31 -> $cp {
        is to-json($cp.chr), '"' ~ (%short{$cp} // sprintf('\\u%04x', $cp)) ~ '"',
            "escapes U+{$cp.fmt('%04X')}";
    }
    is to-json("\r\n"), '"\\r\\n"', 'escapes both codepoints of CRLF';
    is to-json('"'), '"\\""', 'escapes quotes';
    is to-json('\\'), '"\\\\"', 'escapes backslashes';
    is to-json('café'), '"café"', 'preserves Unicode text';
};

subtest 'JSON numbers retain exact decimal precision' => {
    is to-json(0.00001), '0.00001', 'small Rat does not round to zero';
    is to-json(-0.00001), '-0.00001', 'negative decimals keep their sign';
    is to-json(Rat.new(99999999999999999999, 100000000000000000000)), '0.99999999999999999999',
        'precision near the next integer is retained';
    my $prefix = '2026-02-28T09:00:00Z [INFO] lead';
    my @events = parse-lines([
        "$prefix cost=0.000000000000000000001 | tiny",
        "$prefix cost=0.1234567890123456789 | cost",
    ])<events>.list;
    is to-json(summarise(@events)<total-cost>), '0.123456789012345678901',
        'accumulated cost is exact even with a wide denominator';
    dies-ok { to-json(Rat.new(1, 3)) }, 'a repeating fraction cannot be written exactly as a JSON number';
};

subtest 'empty summary has zero totals and no timestamps or slowest event' => {
    my %empty = summarise([]);
    is %empty<total>, 0, 'no events';
    is %empty<total-tokens>, 0, 'no tokens';
    is %empty<total-cost>, 0, 'no cost';
    is to-json(%empty<first last slowest>.Array), '[null, null, null]',
        'unavailable values are JSON null';
};
