# Advent of Code 2026 — Day 02
# https://adventofcode.com/2026/day/2
#
# Test:  mise run test 2
# Run:   mise run solve 2

import "example.txt" as example : Str
import "example2.txt" as example2 : Str

Solution := [].{
	part1 : Str -> Str
	part1 = |input| distance(parse(input)).to_str()

	part2 : Str -> Str
	part2 = |input| {
		program = parse(input)
		order = pattern.take_first(1).concat(pattern.drop_first(1).rev())
		farthest = order.join_map(|c| List.repeat(c, program.count_if(|x| x == c)))
		distance(farthest).to_str()
	}

	parse : Str -> List(U8)
	parse = |input| input.trim().to_utf8()

	pattern : List(U8)
	pattern = "roygbv".to_utf8()

	distance : List(U8) -> U64
	distance = |program| program.fold(0, next_position)

	next_position : U64, U8 -> U64
	next_position = |position, wanted| {
		step = position + 1
		if pattern.get(step % pattern.len()) == Ok(wanted) {
			step
		} else {
			next_position(step, wanted)
		}
	}
}

expect Solution.part1(example) == "35"
expect Solution.part2(example2) == "103"
