app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

import pf.OsStr
import pf.Stdout
import pf.Path
import Solution

# Usage: roc main.roc [path/to/input.txt]
main! : List(OsStr) => Try({}, _)
main! = |args| {
	input_path : Path
	input_path = match args {
		[first, ..] => Path.from_os_str(first)
		[] => "input.txt"
	}
	input = input_path.read_utf8!()?

	Stdout.line!("Part 1: ${Solution.part1(input)}")?
	Stdout.line!("Part 2: ${Solution.part2(input)}")?
	Ok({})
}
