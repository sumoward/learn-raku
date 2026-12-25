enum Level <DEBUG INFO WARN ERROR>;
subset TokenCount of Int where * >= 0;

# An untyped variable can hold values of different types.
my $raw = '120';
say "Before parsing: {$raw.^name}";
$raw = $raw.Int;
say "After parsing:  {$raw.^name}";

# A subset adds a runtime constraint to its base type.
my TokenCount $tokens = $raw;
say "Valid token count: $tokens";
say "Does -1 qualify? ", -1 ~~ TokenCount;

# Enum values belong to a type and have names and ordinals.
my Level $level = WARN;
say "$level has ordinal {$level.value}";
say "At least WARN? ", $level.value >= WARN.value;

# Exercise: Check whether '120', 0, and -1 match TokenCount. Why do they differ?
# Exercise: Use INFO as the event level and predict the last line before running.
