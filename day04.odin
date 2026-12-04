package main

import "core:fmt"
import "core:mem"
import vmem "core:mem/virtual"
import "core:strings"

import "aoc/input"

main :: proc() {
	lines, arena := input.read_string()
	defer vmem.arena_destroy(&arena)
	arena_alloc := vmem.arena_allocator(&arena)

	// For part 2, before `lines` gets consumed by `strings.split_lines_iterator`
	line, _ := strings.replace_all(lines, "\n", "", allocator = arena_alloc)

	total := 0
	for l in strings.split_lines_iterator(&lines) {
		total += smallest_period(l, arena_alloc)
	}
	fmt.println(total)

	fmt.println(smallest_period(line, arena_alloc))
}

@(private = "file")
smallest_period :: proc(s: string, alloc: mem.Allocator) -> int {
	// "Smallest period of a string"
	// p: candidate for the period length
	// seen: slot for each position in a possible pattern of len(p)
	//       holds the letters assigned to that pos, 0 for "no letter seen yet"
	// r: remainder, position in the pattern that the current char in the string must match.
	//
	// Example: `o??v???y` and p = 5
	// Position 0 and 5 both map to pattern position 0
	// Position 2 and 7 both map to pattern position 2
	// The fixed o and y are recorded in those slots, while ? leaves a slot
	// unchanged. If a later fixed character conflicts with the letter already
	// recorded for that slot, the candidate period is invalid.
	n := len(s)
	for p in 1 ..= n {
		seen := make([]u8, p, allocator = alloc)

		valid := true
		for i in 0 ..< n {
			c := s[i]
			if c == '?' do continue
			r := i % p
			if seen[r] != 0 && seen[r] != c do valid = false
			else do seen[r] = c
		}

		if valid do return p
	}

	// No period, return full length
	return n
}
