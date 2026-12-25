use Test;

plan 7;

my $root = $?FILE.IO.absolute.IO.parent.parent;
my $script = $root.add('bin/swarm-log').Str;
my $example = $root.add('examples/swarm.log').Str;
my $io-lesson = $root.add('lessons/07-main-cli-and-io.raku').Str;
my $prefix = '2026-02-28T09:00:00Z';
my $input = "$prefix [INFO] lead cost=0.00001 | first\n"
    ~ "$prefix [WARN] worker-2 | second\n"
    ~ "$prefix [ERROR] worker-3 | third\n";

sub run-script(Str $program, Str $stdin, *@args --> Hash) {
    my $proc = Proc::Async.new($*EXECUTABLE.Str, $program, |@args, :w);
    my ($out, $err) = '', '';
    $proc.stdout.tap(-> $chunk { $out ~= $chunk });
    $proc.stderr.tap(-> $chunk { $err ~= $chunk });
    my $done = $proc.start;
    await $proc.print($stdin) if $stdin.chars;
    $proc.close-stdin;
    my $result = await $done;
    %( :$out, :$err, status => $result.exitcode );
}

sub cli(Str $stdin, *@args --> Hash) {
    run-script($script, $stdin, |@args);
}

subtest 'stdin, empty input and multiple files' => {
    my %stdin = cli($input, '--json');
    is %stdin<status>, 0, 'reads stdin successfully';
    is %stdin<err>, '', 'no diagnostics';
    ok %stdin<out>.contains('"total": 3'), 'summarises stdin events';
    ok %stdin<out>.contains('"total-cost": 0.00001'), 'JSON keeps exact cost';

    my %empty = cli('', '--json');
    is %empty<status>, 0, 'empty stdin succeeds';
    ok %empty<out>.contains('"total": 0'), 'empty summary is printed';

    my %files = cli('', '--json', $example, $example);
    is %files<status>, 0, 'reads both files';
    ok %files<out>.contains('"total": 22'), 'summary includes both files';
    ok %files<out>.contains('"unparsed": 4'), 'both files contribute malformed lines';
};

subtest 'file errors use stderr rather than stack traces or partial reports' => {
    my $missing = $root.add('examples/no-such-swarm-file.log').Str;
    my %missing = cli('', '--json', $example, $missing);
    is %missing<status>, 1, 'missing file exits non-zero';
    is %missing<out>, '', 'no partial report';
    ok %missing<err>.contains("Cannot read log file '$missing'"), 'diagnostic identifies the file';
    nok %missing<err>.contains('in sub MAIN'), 'no Raku stack trace';

    my %directory = cli('', $root.add('examples').Str);
    is %directory<status>, 1, 'a directory cannot be read as a log file';
    is %directory<out>, '', 'no report for unreadable input';
    ok %directory<err>.contains('Cannot read log file'), 'directory diagnostic goes to stderr';
};

subtest 'severity and repeatable agent filters' => {
    my %warn = cli($input, '--json', '--level=WARN', '--agent=lead', '--agent=worker-2');
    is %warn<status>, 0, 'accepts uppercase severity and repeated agents';
    ok %warn<out>.contains('"agents": ["worker-2"]'), 'both filters are applied';

    my %agent = cli($input, '--agent', 'lead', '--json');
    is %agent<status>, 0, 'accepts a separated agent name';
    is %agent<err>, '', 'does not try to open the agent name as a file';
    ok %agent<out>.contains('"agents": ["lead"]'), 'filters by the separated name';

    my %agent-and-file = cli('', '--agent', 'lead', $example);
    is %agent-and-file<status>, 0, 'separated agent name can precede a log file';
    is %agent-and-file<err>, '', 'only the positional log file is opened';
    ok %agent-and-file<out>.contains('by agent      : lead=3'),
        'the example report includes just the lead events';

    my %mixed = cli($input, '--json', '--agent', 'lead', '--agent=worker-2');
    is %mixed<status>, 0, 'accepts mixed forms of repeated --agent';
    ok %mixed<out>.contains('"agents": ["lead", "worker-2"]'), 'both agent names are used';

    my %missing = cli('', '--agent');
    is %missing<status>, 2, 'missing agent name is a usage error';
    ok %missing<err>.contains('--agent requires a nonempty agent name'), 'explains the missing name';

    my %error = cli($input, '--json', '--level', 'error');
    is %error<status>, 0, 'accepts a separated lower-case level';
    ok %error<out>.contains('"agents": ["worker-3"]'), 'lower-case level selects ERROR';

    my %invalid = cli('', '--level=NOTICE');
    is %invalid<status>, 2, 'invalid severity exits non-zero';
    is %invalid<out>, '', 'invalid severity has no report';
    ok %invalid<err>.contains("Invalid --level value 'NOTICE'"), 'diagnostic names the invalid value';
};

subtest 'expectations and the fail-on-error exit status' => {
    my %expect = cli($input, '--json', '--expect=lead,, worker-2, worker-4,');
    is %expect<status>, 0, 'accepts a comma list containing empty segments';
    ok %expect<out>.contains('"missing-agents": ["worker-4"]'),
        'expectations are trimmed and empty entries are ignored';

    my %fail = cli($input, '--json', '--fail-on-error');
    is %fail<status>, 1, 'included error sets exit status';
    ok %fail<out>.contains('"total": 3'), 'report still prints on error';

    my %filtered = cli($input, '--json', '--fail-on-error', '--agent=lead');
    is %filtered<status>, 0, 'excluded error does not set exit status';
    ok %filtered<out>.contains('"total": 1'), 'only the requested agent appears';
};

subtest 'text reports render log controls visibly' => {
    my $esc = 27.chr;
    my $c1 = 155.chr;
    my $tab = 9.chr;
    my %text = cli("$prefix [WARN] lead task=\"x{$tab}y\" dur=2s cost=0.00001 | first{$esc}second\n"
        ~ "not a record{$c1}end\n");
    is %text<status>, 0, 'reports both valid and unparsed input';
    ok %text<out>.contains('slowest       : lead task=x\x[09]y 2s — first\x[1B]second'),
        'slowest task and message display escaped controls';
    ok %text<out>.contains('| first\x[1B]second'), 'problem message displays the escaped control';
    ok %text<out>.contains('not a record\x[9B]end'), 'unparsed line displays the escaped C1 control';
    nok (%text<out>.contains($esc) || %text<out>.contains($c1) || %text<out>.contains($tab)),
        'the text report contains none of the tested raw controls';
    ok %text<out>.contains('$0.0000'), 'human cost presentation still uses four decimals';
};

subtest 'I/O lesson samples lines without emitting raw terminal controls' => {
    my $template = $*TMPDIR.add('swarm-log-lesson-XXXXXX').absolute;
    my $mktemp = run 'mktemp', '-d', $template, :out;
    my $dirname = $mktemp.out.slurp.chomp;
    die 'Cannot create a temporary directory for the lesson fixture'
        unless $mktemp.exitcode == 0 && $dirname.chars;
    my $dir = $dirname.IO;
    my $path = $dir.add('input.log');
    LEAVE {
        $path.unlink if $path.defined && $path.e;
        $dir.rmdir if $dir.defined;
    }
    my $esc = 27.chr;
    my $c1 = 155.chr;
    $path.spurt("before{$esc}after{$c1}\nsecond line\n");

    my %lesson = run-script($io-lesson, '', '--limit=1', $path.Str);
    is %lesson<status>, 0, 'the lesson reads a supplied file';
    is %lesson<err>, '', 'nothing written to stderr';
    is %lesson<out>, 'before\x[1B]after\x[9B]' ~ "\n", 'first line is safely rendered';
};

subtest 'I/O lesson distinguishes help from invalid arguments' => {
    my %help = run-script($io-lesson, '', '--help');
    is %help<status>, 0, 'help exits successfully';
    ok %help<out>.starts-with('Usage:'), 'help writes usage to stdout';
    is %help<err>, '', 'help leaves stderr empty';

    my %invalid = run-script($io-lesson, '', '--limit=abc');
    is %invalid<status>, 2, 'a noninteger limit is a usage error';
    is %invalid<out>, '', 'no output for an invalid limit';
    ok %invalid<err>.starts-with('Usage:'), 'invalid arguments write usage to stderr';

    my %zero = run-script($io-lesson, '', '--limit=0');
    is %zero<status>, 2, 'a nonpositive limit is a usage error';
    is %zero<out>, '', 'no output for a nonpositive limit';
    ok %zero<err>.contains('--limit must be a positive integer'), 'explains the range restriction';
};
