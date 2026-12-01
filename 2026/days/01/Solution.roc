# Advent of Code 2026 — Day 01
# https://adventofcode.com/2026/day/1
#
# Test:  mise run test 1
# Run:   mise run solve 1
import pf.Stdout

import "example.txt" as example : Str
import "example2.txt" as example2 : Str

Solution := [].{
	part1 : Str -> Str
	part1 = |input| {
		lines = input.trim().split_on("\n").map(|l| I64.from_str(l).ok_or(0)).sort()
		top3 = {
			runs = lines.fold(
				[],
				|acc, x|
					match acc.last() {
						Ok((prev, n)) if prev == x => acc.drop_last(1).append((x, n + 1))
						_ => acc.append((x, 1))
					},
			)
			runs.sort_by_reversed(|(_, c)| c).take_first(3)
		}
		factor = top3.map(|(v, _)| v).fold(1, |acc, x| acc * x)

		I64.to_str(factor)
	}

	part2 : Str -> Str
	part2 = |input| {
		lines = input.trim().split_on("\n").map(|l| I64.from_str(l).ok_or(0)).sort()
		bot3 = {
			runs = lines.fold(
				[],
				|acc, x|
					match acc.last() {
						Ok((prev, n)) if prev == x => acc.drop_last(1).append((x, n + 1))
						_ => acc.append((x, 1))
					},
			)
			runs.sort_by_reversed(|(_, c)| c).take_last(3)
		}
		factor = bot3.map(|(v, _)| v).fold(1, |acc, x| acc * x)

		I64.to_str(factor)
	}
}

expect Solution.part1(example) == "186276"
expect Solution.part2(example2) == "193050"

# expect Solution.part2(example2) == "TODO: part 2 example answer"  (enabled by `mise run fetch` once part 2 unlocks)
