my @reported = <lead worker-2 worker-2 worker-1 worker-2>;
my $expected = set <lead worker-1 worker-2 worker-3>;
my $seen = Set.new(@reported);
my $counts = Bag.new(@reported);

# A Set remembers membership; a Bag remembers how many times each item appeared.
say "Events: ", @reported.elems;
say "Distinct agents: ", $seen.elems;
for $counts.keys.sort -> $agent {
    say "$agent: {$counts{$agent}} events";
}

# (-) is set difference: keep only members of the left set not in the right.
my $missing = $expected (-) $seen;
say "Missing: ", $missing.keys.sort.join(', ');

# Exercise: Add worker-3 twice to @reported. What changes in each collection?
# Exercise: Swap the operands of (-). What question does it answer now?
