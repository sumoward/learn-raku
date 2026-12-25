use lib $?FILE.IO.parent.parent.add('lib').Str;
use SwarmLog;

# Decimal literals are Rat; scientific notation creates a floating-point Num.
my Rat $exact = 0.10 + 0.20;
my Num $approximate = 0.10e0 + 0.20e0;
my ($numerator, $denominator) = $exact.nude;
say "Exact: $exact = $numerator/$denominator";
say sprintf('Floating-point: %.17g', $approximate);

# Formatting changes the text, not the value. JSON keeps terminating decimals exact.
my Rat $tiny = 0.00001;
say sprintf('Text report: %.4f', $tiny);
say "JSON value:  ", to-json($tiny);

# Exercise: Print the numerator and denominator for 0.125.
# Exercise: Sum three copies of $tiny and compare the text and JSON lines again.
