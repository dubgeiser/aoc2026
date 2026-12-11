package main

import "core:fmt"
import vmem "core:mem/virtual"
import "core:strings"

import "aoc/input"

main :: proc() {
	lines, arena := input.read_string()
	defer vmem.arena_destroy(&arena)
	alloc := vmem.arena_allocator(&arena)

	acc := 2026
	ins := make([dynamic][]int, allocator = alloc)
	for l in strings.split_lines_iterator(&lines) {
		n := input.parse_ints(l, alloc)

		// %d - acc exists, but %d + acc does not
		// acc + %d exists, but acc - %d does not
		if strings.starts_with(l, "acc = acc +") {
			// acc = acc + %d[ if acc </> %d]
			if len(n) == 1 {
				// acc = acc + %d
				acc += n[0]
			} else {
				// acc = acc + %d if acc </> %d
				if strings.contains(l, "<") {
					if acc < n[1] do acc += n[0]
				} else {
					if acc > n[1] do acc += n[0]
				}
			}
		} else {
			// acc = %d - acc[ if acc </> %d]
			if len(n) == 1 {
				// acc = %d - acc
				acc = n[0] - acc
			} else {
				// acc = %d - acc if acc </> %d
				if strings.contains(l, "<") {
					if acc < n[1] do acc = n[0] - acc
				} else {
					if acc > n[1] do acc = n[0] - acc
				}
			}
		}
	}

	fmt.println(acc)
}
