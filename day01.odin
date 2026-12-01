package main

import "core:fmt"
import vmem "core:mem/virtual"
import "core:sort"
import "core:strconv"
import "core:strings"

import "aoc/input"

Freq :: struct {
	id:    int,
	count: int,
}

main :: proc() {
	lines, arena := input.read_string()
	defer vmem.arena_destroy(&arena)
	arena_alloc := vmem.arena_allocator(&arena)

	freqmap := make(map[int]int, allocator = arena_alloc)
	freqs := make([dynamic]Freq, allocator = arena_alloc)

	for l in strings.split_lines_iterator(&lines) {
		id, _ := strconv.parse_int(l)
		freqmap[id] += 1
	}

	for id, count in freqmap {
		append(&freqs, {id, count})
	}

	sort.quick_sort_proc(freqs[:], proc(f1, f2: Freq) -> int {
		return sort.compare_ints(f2.count, f1.count)
	})

	fmt.println(freqs[0].id * freqs[1].id * freqs[2].id)
	fmt.println(freqs[len(freqs) - 1].id * freqs[len(freqs) - 2].id * freqs[len(freqs) - 3].id)
}
