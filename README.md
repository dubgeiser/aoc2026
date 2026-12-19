# Advent of Code 2026
My solutions and notes for Advent of Code 2026 in Odin.

## Day 2
Started on the wrong foot, got pressured for time and ended up with code that doesn't feel right.

## Day 3
Pfiew, this is getting more difficult quickly...

## Day 5
Hung over and a lot of time was spent on `aoc/combinatory/selection.odin` for something that could've been 2 BFS solutions.
Still, I'm thinking the `all_combinations` will come in handy again some time in the future.
Might be interesting to implement this as an iterator?

## Day 11
I think that some of the `Range` code could be fairly reusable for AoC...
### Part 1
Pretty straightforward

### Part 2
Quite some effort to wrap the brain around.
Didn't want to raw dog the line as a string again, stored it in a more readable struct.
Cool find on _double buffering_: `ranges, next = next, ranges` + `clear(&next)` in `merge_ranges`, it allows reuse of the memory of 2 dynamic arrays instead of allocating each iteration.
```
ranges: {2026, 2026}
next: {}

after first instruction:
ranges: {2026, 2026}
next: {2384, 2385}

We no longer need the {2026, 2026}, so we can swap and then delete:
ranges: {2384, 2385}
next: {2026, 2026}
clear(&next)

```
