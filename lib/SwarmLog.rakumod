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

sub visible-text(Str $text --> Str) is export {
    $text.ords.map(-> $codepoint {
        my $char = $codepoint.chr;
        $codepoint < 32 || 127 <= $codepoint <= 159
            || $char.uniprop('General_Category') eq any(<Cf Zl Zp>)
            ?? sprintf('\\x[%02X]', $codepoint)
            !! $char;
    }).join;
}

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

# Both `token` and `rule` ratchet; `rule` also enables sigspace.
grammar Grammar is export {
    token TOP {
        ^ <timestamp> \h+ '[' <level> ']' \h+ <agent>
          [ \h+ <field> ]*
          \h+ '|' \h+ <message> $
    }

    token timestamp {
        <[0..9]> ** 4 '-' <[0..9]> ** 2 '-' <[0..9]> ** 2 'T'
        <[0..9]> ** 2 ':' <[0..9]> ** 2 ':' <[0..9]> ** 2 [ '.' <[0..9]>+ ]?
        [ 'Z' | <[+-]> <[0..9]> ** 2 ':' <[0..9]> ** 2 ]
    }

    # Alternation in a token is longest-token matching, not first-match:
    # ERROR can never be misread as a shorter alternative.
    token level { DEBUG | INFO | WARN | ERROR }

    token agent { <[\w-]>+ }
    token field { <key> '=' <value> }
    token key   { <[\w-]>+ }
    token value { '"' <-["\v]>* '"' | <-[\s|"]>+ }
    token message { .+ }
}

my token decimal { <[0..9]>+ [ '.' <[0..9]>+ ]? | '.' <[0..9]>+ }

sub valid-field(Str $key, Str $value --> Bool) {
    given $key {
        when 'tokens' { so $value ~~ /^ <[0..9]>+ $/ }
        when 'cost'   { so $value ~~ /^ <decimal> $/ }
        when 'dur'    { so $value ~~ /^ <decimal> 's'? $/ }
        default       { True }
    }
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
        my $timestamp = try DateTime.new($<timestamp>.Str);
        return unless $timestamp.defined;

        my %fields;
        for $<field>.List -> $field {
            my ($key, $value) = $field.made.kv;
            return unless valid-field($key, $value);
            %fields{$key} = $value;
        }

        make Event.new(
            :$timestamp,
            level     => Level::{$<level>.Str},
            agent     => $<agent>.Str,
            message   => $<message>.Str.trim,
            :%fields,
        );
    }
}

# Parse one line. Returns an Event, or Nil if the line does not match.
sub parse-line(Str $line --> Event) is export {
    my $match = Grammar.parse($line, actions => Actions.new);
    $match ?? ($match.made // Nil) !! Nil;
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
        total-cost  => @events.map(*.cost.FatRat).sum,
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
    '"' ~ $s.ords.map(-> $codepoint {
        given $codepoint {
            when  8 { '\\b' }
            when  9 { '\\t' }
            when 10 { '\\n' }
            when 12 { '\\f' }
            when 13 { '\\r' }
            when 34 { '\\"' }
            when 92 { '\\\\' }
            when 0..31 { sprintf '\\u%04x', $_ }
            default { .chr }
        }
    }).join ~ '"';
}
multi sub to-json(Bool $b --> Str) { $b ?? 'true' !! 'false' }
multi sub to-json(Int $n --> Str)  { ~$n }
multi sub to-json(Rational:D $r --> Str) {
    my ($numerator, $denominator) = $r.nude;
    die 'JSON cannot represent a non-finite rational' unless $denominator;

    # A reduced fraction terminates in base 10 only with factors 2 and 5.
    my $remaining = $denominator;
    $remaining div= 2 while $remaining %% 2;
    $remaining div= 5 while $remaining %% 5;
    die 'JSON cannot represent this rational exactly' unless $remaining == 1;

    my $magnitude = $numerator.abs;
    my $whole = $magnitude div $denominator;
    my $remainder = $magnitude mod $denominator;
    my $decimal = ($numerator < 0 ?? '-' !! '') ~ $whole;
    if $remainder {
        $decimal ~= '.';
        while $remainder {
            $remainder *= 10;
            $decimal ~= $remainder div $denominator;
            $remainder mod= $denominator;
        }
    }
    $decimal;
}
multi sub to-json(Any:U $ --> Str) { 'null' }  # Nil and other type objects
multi sub to-json(@items --> Str) {
    '[' ~ @items.map({ to-json($_) }).join(', ') ~ ']';
}
multi sub to-json(%hash --> Str) {
    '{' ~ %hash.keys.sort.map({ to-json($_) ~ ': ' ~ to-json(%hash{$_}) }).join(', ') ~ '}';
}
