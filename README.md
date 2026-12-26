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

## Day 8
Part 1 was fine to generate, part 2 took me a really long time to get my head
around, I was giving up, until I "saw" Gauss (at least I think it was Gauss, I
haven't looked it up), this gave me the initial spark to be able to keep on
digging.

## Day 9
Part 1 was reasonably easy.
Part 2 blew my mind and a basic solution (after fixing numerous bugs due to the fact that I couldn't differentiate between an obstacle and a pruning that had exhausted all possible candidates), i.e. recurse and when `fill_unknown` found a solution, test it with bfs that it was a loop, did not yield anything after almost an hour of running... Tried some more stuff, but couldn't find any decent optimizations.
That is until I saw https://www.youtube.com/watch?v=-VUy2v2QUZo
There's still room for optimization, I feel; when creating a branch, I just copy the grid and destroy the branch afterwards... we could probably use a stack there (maybe double buffering?).

## Day 10
While part 1 was pretty straightforward BFS, part 2 was smacking me down considerably.
Got there in the end, by BFS and reducing memory footprint, but still minutes and gigs of RAM were needed.
For part 2, I think it'll be worth investigating things like A* with manhattan distance as heuristic, or maybe there's something to be done with storing the shortest paths for each robot in part 1 and then that can be used to apply some heuristics?  (for instance: we know that the minimum amount of steps needed for all robots to arrive will be the largest number of steps of the robots.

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
