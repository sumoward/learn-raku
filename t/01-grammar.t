use Test;
use SwarmLog;

plan 18;

my $event = parse-line(
    '2026-12-22T09:14:03Z [INFO] lead task=prompt-42 pane=%3 tokens=0 | dispatching 3 workers');
ok $event.defined, 'a well-formed line parses';
is $event.agent, 'lead', 'agent captured';
is $event.level, INFO, 'level is the INFO enum value';
is $event.task, 'prompt-42', 'task field captured';
is $event.fields<pane>, '%3', 'tmux pane field captured';
is $event.message, 'dispatching 3 workers', 'message is the free text after |';
is $event.timestamp.Str, '2026-12-22T09:14:03Z', 'timestamp parsed as DateTime';

my $quoted = parse-line(
    '2026-12-22T09:15:41.5+00:00 [ERROR] worker-2 model="basalt qwen4" cost=0.10 dur=98.4s | Basalt returned 429');
is $quoted.fields<model>, 'basalt qwen4', 'quoted field values may contain spaces';
is $quoted.cost, 0.1, 'cost is an exact Rat';
is $quoted.duration, 98.4, 'duration strips the trailing s';
ok $quoted.is-problem, 'ERROR counts as a problem';
nok $event.is-problem, 'INFO does not count as a problem';

ok !parse-line('this is not a log line').defined, 'garbage does not parse';
ok !parse-line('2026-12-22T09:26:00Z [NOTICE] lead | hi').defined,
    'unknown level does not parse';
ok !parse-line('2026-12-22T09:26:00Z [INFO] lead no pipe here').defined,
    'a line without the | separator does not parse';

# Rat arithmetic: the classic floating-point trap does not exist here.
my $a = parse-line('2026-12-22T09:00:00Z [INFO] lead cost=0.10 | a');
my $b = parse-line('2026-12-22T09:01:00Z [INFO] lead cost=0.20 | b');
is $a.cost + $b.cost, 0.3, '0.10 + 0.20 is exactly 0.3';

subtest 'invalid records are reported without dropping valid neighbours' => {
    my $prefix = '2026-02-28T09:00:00Z [INFO] lead';
    my @invalid = (
        '2026-02-30T09:00:00Z [INFO] lead | invalid date',
        '2026-02-28T25:00:00Z [INFO] lead | invalid hour',
        ($prefix X~ (' cost=unknown', ' cost=-0.1', ' cost=NaN', ' cost=Inf',
                      ' tokens=1.9', ' tokens=-1', ' tokens=NaN',
                      ' dur=oops', ' dur=-1s', ' dur=Infs',
                      ' model="unterminated') X~ ' | malformed field'),
    ).flat;
    for @invalid -> $line {
        nok parse-line($line).defined, "unparsed: $line";
    }
    my $first = "$prefix tokens=0 cost=0 dur=0s metadata=\"free text\" | before";
    my $last = "$prefix tokens=20 cost=0.00001 dur=.5s note=unknown-key | after";
    my %parsed = parse-lines([$first, |@invalid, $last]);
    is-deeply %parsed<unparsed>, @invalid, 'all invalid lines retained in order';
    is-deeply %parsed<events>.map(*.message).Array, ['before', 'after'],
        'both valid records survive';
    is %parsed<events>[0].fields<metadata>, 'free text', 'unknown quoted field is supported';
    is %parsed<events>[1].fields<note>, 'unknown-key', 'unknown bare field is supported';
    is summarise(%parsed<events>)<total-tokens>, 20, 'only valid token counts are summed';
};

subtest 'no input yields empty parse collections' => {
    is-deeply parse-lines([]), %(events => [], unparsed => []), 'empty input';
    is-deeply parse-lines(['', '   # comment']), %(events => [], unparsed => []),
        'blank and comment lines are ignored';
};
