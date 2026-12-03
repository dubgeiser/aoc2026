package main

import "core:fmt"
import vmem "core:mem/virtual"

import "aoc/input"

main :: proc() {
	content, arena := input.read()
	defer vmem.arena_destroy(&arena)
	arena_alloc := vmem.arena_allocator(&arena)

	grid := make([dynamic][dynamic]u8, arena_alloc)
	row := make([dynamic]u8, arena_alloc)
	for ch in content {
		if ch == '\n' {
			append(&grid, row)
			row = make([dynamic]u8, arena_alloc)
			continue
		}
		append(&row, ch)
	}

	fmt.println(count_squares(grid))
}

@(private = "file")
count_squares :: proc(grid: [dynamic][dynamic]u8) -> int {
	R := len(grid)
	C := len(grid[0])
	count := 0

	for r in 0 ..< R {
		for rr in (r + 1) ..< R {
			d := rr - r
			for c in 0 ..< C {
				cc := c + d
				if cc >= C do break
				if grid[r][c] == '#' && grid[r][cc] == '#' && grid[rr][c] == '#' && grid[rr][cc] == '#' do count += 1
			}
		}
	}
	return count
}
