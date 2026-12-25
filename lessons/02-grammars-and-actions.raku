grammar Header {
    # A rule ratchets like a token, but its spaces stand for whitespace.
    rule TOP { <level> <agent> '|' <message> }
    token level { INFO | WARN | ERROR }
    token agent { <[\w-]>+ }
    token message { .+ }

    # The regex can give back an 'a' to satisfy the final literal; the token can't.
    regex can-retry { 'a'+ 'a' }
    token no-retry  { 'a'+ 'a' }
}

class BuildHeader {
    method TOP($/) {
        # $/ is the match; $<name> is a named capture within it.
        make %(level => $<level>.Str, agent => $<agent>.Str,
               message => $<message>.Str);
    }
}

my $match = Header.parse('WARN worker-2 | retrying', :actions(BuildHeader.new));
say "Agent capture: ", $match<agent>;
say "Built event:   ", $match.made.raku;
say "regex matches aa? ", so Header.parse('aa', :rule<can-retry>);
say "token matches aa? ", so Header.parse('aa', :rule<no-retry>);

# Exercise: Add DEBUG to token level and parse a DEBUG line.
# Exercise: Change rule TOP to token TOP. Where would you need explicit \h+?
