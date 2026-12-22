use Test;
use SwarmLog;

plan 16;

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
is to-json([1, 0.3, Nil, True]), '[1, 0.3000, null, true]',
    'JSON writer dispatches per element type';
like to-json(%summary), /'"total": 3'/, 'whole summary serialises to JSON';
