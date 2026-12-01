# Advent of Code in Roc

Everything is Roc: Roc 0.1.0 is pinned in `mise.toml`, and the helper itself is a Roc app on basic-cli.

## Setup (once)

```sh
mise install
cp .env.example .env   # then paste your adventofcode.com `session` cookie into AOC_SESSION
```

## Daily loop

```sh
mise run new 3          # days/03/: input.txt, puzzle.md, example.txt, Solution.roc (+ test), main.roc
mise run test 3         # runs the `expect`s in Solution.roc against the example
mise run solve 3        # runs on input.txt   (add --opt=speed for an optimised build)
mise run submit 3 1     # runs the solution and submits part 1; on success fetches part 2
mise run fetch 3        # (manual) re-pull the puzzle: fills in the part 2 example + enables its test
```

Leave out the day to use today's puzzle. `mise run solve 3 example.txt` runs on another file in the day folder.
`mise run submit 3 2 12345` submits an answer you type in.

## Layout

```
days/DD/Solution.roc   your code: part1/part2 : Str -> Str, plus expect tests
days/DD/main.roc       runner (reads the input file, prints "Part 1: …" / "Part 2: …")
days/DD/example*.txt   example input taken from the puzzle text (example2 = part 2's, if it has one)
template/              what `new` copies; edit it to change the boilerplate for every later day
tools/aoc.roc          the helper CLI: fetching, scaffolding, submitting
tools/Html.roc         hand-rolled puzzle-page parser + HTML→Markdown (with tests)
tools/AocDate.roc      "today's puzzle" in AoC's UTC-5 timezone (with tests)
```

The expected example answers are guessed from the puzzle text (the last highlighted value in each part).
Check them against `puzzle.md`.

`mise run test-tools` runs the helper's own tests.
