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
	part1 = |input| solve(input, |freqs| freqs.take_first(3))

	part2 : Str -> Str
	part2 = |input| solve(input, |freqs| freqs.take_last(3))

	solve : Str, (List((I64, U64)) -> List((I64, U64))) -> Str
	solve = |input, pick| {
		picked = pick(frequencies(parse(input)))
		I64.to_str(picked.fold(1, |acc, (v, _)| acc * v))
	}

	parse : Str -> List(I64)
	parse = |input| input.trim().split_on("\n").map(|l| I64.from_str(l).ok_or(0))

	frequencies : List(I64) -> List((I64, U64))
	frequencies = |nums| {
		counts = nums.fold(Dict.empty(), |d, x| d.update(x, increment))
		counts.to_list().sort_by_reversed(|(_, c)| c)
	}

	increment : Try(U64, [Missing]) -> Try(U64, [Missing])
	increment = |found| match found {
		Ok(n) => Ok(n + 1)
		Err(Missing) => Ok(1)
	}

}

expect Solution.part1(example) == "186276"
expect Solution.part2(example2) == "193050"

# expect Solution.part2(example2) == "TODO: part 2 example answer"  (enabled by `mise run fetch` once part 2 unlocks)
