# Advent of Code {{YEAR}} — Day {{DAY}}
# https://adventofcode.com/{{YEAR}}/day/{{DAY_NUM}}
#
# Test:  mise run test {{DAY_NUM}}
# Run:   mise run solve {{DAY_NUM}}

import "example.txt" as example : Str
import "example2.txt" as example2 : Str

Solution := [].{
	part1 : Str -> Str
	part1 = |input| {
		lines = input.trim().split_on("\n")
		U64.to_str(lines.len())
	}

	part2 : Str -> Str
	part2 = |_input| "TODO"
}

expect Solution.part1(example) == "{{P1_ANSWER}}"
# expect Solution.part2(example2) == "{{P2_ANSWER}}"  (enabled by `mise run fetch` once part 2 unlocks)
