use lib $?FILE.IO.parent.parent.add('lib').Str;
use SwarmLog;
use Test;

subtest 'parse one event' => {
    my $event = parse-line('2026-02-28T09:00:00Z [WARN] worker-2 | retrying');
    is $event.agent, 'worker-2', 'the grammar captures the agent';
    is $event.level, WARN, 'the action builds a typed level';
    nok parse-line('not a log line').defined, 'malformed input has no event';
};

subtest 'run the CLI with the same Rakudo as this lesson' => {
    my $root = $?FILE.IO.parent.parent;
    # Use separate arguments and capture the child's output without a shell.
    my $proc = run $*EXECUTABLE.Str, $root.add('bin/swarm-log').Str,
        '--json', $root.add('examples/swarm.log').Str, :out;
    my $output = $proc.out.slurp;
    is $proc.exitcode, 0, 'the CLI exits successfully';
    ok $output.contains('"total": 11'), 'the report includes all 11 parsed events';
};

done-testing;

# Exercise: Add a grammar assertion for the free-text message.
# Exercise: Run the CLI again with --level=WARN and test the new total.
