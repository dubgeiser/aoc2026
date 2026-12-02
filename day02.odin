package main

import "core:fmt"
import "core:mem"
import vmem "core:mem/virtual"
import "core:slice"

import "aoc/input"

// waypoints: r, o, y, g, b, v
// vvvvvv -> 35
main :: proc() {
	program, arena := input.read()
	defer vmem.arena_destroy(&arena)
	arena_alloc := vmem.arena_allocator(&arena)

	wp := []u8{'r', 'o', 'y', 'g', 'b', 'v'}
	wp_curr := wp[1:]

	distance := 0
	for p in program {
		fmt.printf("searching %s in %s", string([]u8{p}), string(wp_curr))
		index, found := slice.linear_search(wp_curr, p)
		if found {
			fmt.printf("... found at %d", index)
			distance += index + 1
			wp_curr = wp_curr[index + 1:]
		} else {
			fmt.printf("... not found")
			distance += len(wp_curr)
			index, found := slice.linear_search(wp, p)
			ensure(found)
			distance += index + 1
			wp_curr = wp[index + 1:]
		}
		fmt.printf("... traveled %d\n", distance)
	}
	// fmt.println(distance)
}
