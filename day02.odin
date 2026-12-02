package main

import "core:bytes"
import "core:fmt"
import "core:mem"
import vmem "core:mem/virtual"
import "core:slice"

import "aoc/input"

@(private = "file")
wp := []u8{'r', 'o', 'y', 'g', 'b', 'v'}

main :: proc() {
	program, arena := input.read()
	defer vmem.arena_destroy(&arena)
	arena_alloc := vmem.arena_allocator(&arena)

	fmt.println(distance(program))

	prg := make([dynamic]u8, allocator = arena_alloc)
	freqmap := make(map[u8]int, allocator = arena_alloc)
	for w in wp do freqmap[w] = bytes.count(program, {w})
	wpr := []u8{'r', 'v', 'b', 'g', 'y', 'o'}
	for w in wpr do for i in 0..<freqmap[w] do append(&prg, w)
	fmt.println(distance(prg[:]))
}

@(private = "file")
distance :: proc(program: []u8) -> int {
	// Brain farted a little bit.
	wp_curr := wp[1:]

	distance := 0
	for p in program {
		index, found := slice.linear_search(wp_curr, p)
		if found {
			distance += index + 1
			wp_curr = wp_curr[index + 1:]
		} else {
			index, found := slice.linear_search(wp, p)
			if !found do break
			distance += len(wp_curr) + index + 1
			wp_curr = wp[index + 1:]
		}
	}
	return distance
}
