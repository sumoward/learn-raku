# SwarmLog — a grammar-based parser for Pi/tmux swarm log lines.
#
# Log line format (one event per line):
#
#   2026-12-22T09:14:03Z [INFO] lead task=prompt-42 pane=%3 tokens=0 | dispatching 3 workers
#   └─ timestamp ───────┘ └lvl┘ └agent┘ └──── key=value fields ────┘   └─ free-text message
#
# Blank lines and lines starting with '#' are ignored. Anything else that
# does not match the grammar is reported as unparsed rather than guessed at.

unit module SwarmLog;

# An enum is a real type in Raku: each value knows its name and its
# ordinal, so severity comparisons are just numeric comparisons.
enum Level is export <DEBUG INFO WARN ERROR>;

class Event is export {
    has DateTime $.timestamp is required;
    has Level    $.level     is required;
    has Str      $.agent     is required;
    has Str      $.message   is required;
    has          %.fields;

    method task(--> Str)   { %!fields<task>   // '' }
    method tokens(--> Int) { (%!fields<tokens> // '0').Int }

    # Decimal literals and Rat arithmetic are exact in Raku: 0.1 + 0.2
    # really is 0.3, so money sums need no rounding dance.
    method cost(--> Rat) { (%!fields<cost> // '0').Rat }

    method duration(--> Rat) {
        my $dur = %!fields<dur> // '0s';
        $dur.subst(/s$/, '').Rat;
    }

    method is-problem(--> Bool) {
        # ∈ is set membership; the ASCII spelling is (elem).
        $!level ∈ (ERROR, WARN);
    }

    method gist(--> Str) {
        sprintf '%s [%s] %s%s | %s',
            $!timestamp, $!level, $!agent,
            ($.task ?? " task={$.task}" !! ''), $!message;
    }
}

# The grammar is the parser. `token` rules are ratcheting (no
# backtracking), which keeps matching fast and failures predictable;
# `rule` would allow backtracking and ignore whitespace (sigspace).
grammar Grammar is export {
    token TOP {
        ^ <timestamp> \h+ '[' <level> ']' \h+ <agent>
          [ \h+ <field> ]*
          \h+ '|' \h+ <message> $
    }

    token timestamp {
        \d ** 4 '-' \d ** 2 '-' \d ** 2 'T'
        \d ** 2 ':' \d ** 2 ':' \d ** 2 [ '.' \d+ ]?
        [ 'Z' | <[+-]> \d ** 2 ':' \d ** 2 ]
    }

    # Alternation in a token is longest-token matching, not first-match:
    # ERROR can never be misread as a shorter alternative.
    token level { DEBUG | INFO | WARN | ERROR }

    token agent { <[\w-]>+ }
    token field { <key> '=' <value> }
    token key   { <[\w-]>+ }
    token value { '"' <-["]>* '"' | <-[\s|]>+ }
    token message { .+ }
}

# Actions run as grammar rules match; `make` attaches a built value to
# the match, retrieved later with `.made`. This keeps the grammar purely
# declarative — it describes shape, the actions build objects.
class Actions is export {
    method field($/) {
        my $value = $<value>.Str;
        if $value.starts-with('"') && $value.ends-with('"') && $value.chars >= 2 {
            $value = $value.substr(1, *-1);
        }
        make $<key>.Str => $value;
    }

    method TOP($/) {
        make Event.new(
            timestamp => DateTime.new($<timestamp>.Str),
            level     => Level::{$<level>.Str},
            agent     => $<agent>.Str,
            message   => $<message>.Str.trim,
            fields    => $<field>.map(*.made).hash,
        );
    }
}

# Parse one line. Returns an Event, or Nil if the line does not match.
sub parse-line(Str $line --> Event) is export {
    my $match = Grammar.parse($line, actions => Actions.new);
    $match ?? $match.made !! Nil;
}

# Parse many lines, separating events from lines we could not read.
# Accepts any iterable of lines, including a lazy IO.lines sequence.
sub parse-lines(@lines --> Hash) is export {
    my @events;
    my @unparsed;
    for @lines -> $line {
        next if $line ~~ /^\s* $/;          # blank line
        next if $line.trim-leading.starts-with('#');
        my $event = parse-line($line);
        if $event.defined { @events.push($event) }
        else              { @unparsed.push($line) }
    }
    %( :@events, :@unparsed );
}

# Keep only events at or above a severity, and (optionally) from named
# agents. A junction lets one comparison test against many values:
# `$agent eq any(@wanted)` collapses to a single Bool in boolean context.
sub filter-events(@events, Level :$min-level = DEBUG, :@agent --> Array) is export {
    @events.grep({
        .level.value >= $min-level.value
        && (!@agent || .agent eq any(@agent))
    }).Array;
}

# Summarise a list of events into a plain Hash (ready for text or JSON).
sub summarise(@events, :@expect --> Hash) is export {
    # Bag is a counted set: exactly "how many of each".
    my $by-level = Bag.new(@events.map(*.level.Str));
    my $by-agent = Bag.new(@events.map(*.agent));
    my @problems = @events.grep(*.is-problem);
    my $slowest  = @events.max(*.duration) if @events;

    my %summary =
        total       => @events.elems,
        by-level    => $by-level.hash,
        by-agent    => $by-agent.hash,
        agents      => $by-agent.keys.sort.Array,
        problems    => @problems.map(*.gist).Array,
        total-tokens => @events.map(*.tokens).sum,
        total-cost  => @events.map(*.cost).sum,
        slowest     => $slowest ?? %(
            agent   => $slowest.agent,
            task    => $slowest.task,
            seconds => $slowest.duration,
            message => $slowest.message,
        ) !! Nil,
        first => @events ?? @events.map(*.timestamp).min.Str !! Nil,
        last  => @events ?? @events.map(*.timestamp).max.Str !! Nil,
    ;

    if @expect {
        # Set difference: expected agents that never reported.
        %summary<missing-agents> =
            (Set.new(@expect) (-) Set.new($by-agent.keys)).keys.sort.Array;
    }
    %summary;
}

# Minimal JSON writer via multi dispatch: one candidate per type,
# chosen by the argument's type at call time. (Raku core has no JSON;
# JSON::Fast from the ecosystem is the usual choice for real work.)
multi sub to-json(Str $s --> Str) is export {
    '"' ~ $s.subst('\\', '\\\\', :g).subst('"', '\\"', :g)
            .subst("\n", '\\n', :g).subst("\t", '\\t', :g) ~ '"';
}
multi sub to-json(Bool $b --> Str) { $b ?? 'true' !! 'false' }
multi sub to-json(Int $n --> Str)  { ~$n }
multi sub to-json(Rat $r --> Str)  { sprintf '%.4f', $r }
multi sub to-json(Any:U $ --> Str) { 'null' }  # Nil and other type objects
multi sub to-json(@items --> Str) {
    '[' ~ @items.map({ to-json($_) }).join(', ') ~ ']';
}
multi sub to-json(%hash --> Str) {
    '{' ~ %hash.keys.sort.map({ to-json($_) ~ ': ' ~ to-json(%hash{$_}) }).join(', ') ~ '}';
}
