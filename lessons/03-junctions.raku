my @wanted = <lead worker-2>;
my @seen = <lead worker-1 worker-2>;

# A junction describes how many alternatives must satisfy a comparison.
say "worker-2 wanted? ", so 'worker-2' eq any(@wanted);
say "All seen equal to lead? ", so all(@seen) eq 'lead';
say "Exactly one lead? ", so one(@seen) eq 'lead';
say "No worker-3? ", so none(@seen) eq 'worker-3';

# A Str parameter does not accept a Junction, so Raku calls this routine
# once per alternative (autothreading). The result is still a junction.
sub worker-name(Str $agent --> Bool) { $agent.starts-with('worker-') }
my $result = worker-name(any(@seen));
say "Result type: ", $result.^name;
say "At least one worker? ", so $result;

# Exercise: Replace any(@seen) with all(@seen). What changes after applying so?
# Exercise: Add a second 'lead' to @seen and predict the one() comparison.
