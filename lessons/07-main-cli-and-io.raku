use lib $?FILE.IO.parent.parent.add('lib').Str;

my $demo = $?FILE.IO.parent.parent.add('examples/swarm.log').Str;

sub USAGE() {
    say 'Usage: raku lessons/07-main-cli-and-io.raku [--limit=<Int>] [<log-file>]';
    say 'Print up to three lines from the example log unless you specify a limit or file.';
}

# Positional parameters receive file names; named parameters are CLI options.
sub MAIN(Str $file = $demo, Int :$limit = 3) {
    use SwarmLog;

    if $limit < 1 {
        note '--limit must be a positive integer';  # note writes to stderr
        exit 2;
    }
    my $path = $file.IO;
    unless $path.f && $path.r {
        note 'Cannot read log file: ' ~ visible-text($file);
        exit 1;
    }

    # lines yields a lazy sequence. head stops after $limit lines.
    for $path.lines.head($limit) -> $line {
        # Render controls visibly so a log line cannot act as a terminal command.
        say visible-text($line);
    }
}

# Exercise: Try --help, --limit=1, and --limit=0. Inspect the status with echo $?.
# Exercise: Add a Bool :$numbered option that prefixes each line with its number.
