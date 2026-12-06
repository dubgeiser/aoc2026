package main

import "core:fmt"
import vmem "core:mem/virtual"

import "aoc/input"

main :: proc() {
	// Read last EOL, so we don't need to append separately
	content, arena := input.read(trim = false)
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

	fmt.println(count_squares_rot(grid))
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

@(private = "file")
count_squares_rot :: proc(grid: [dynamic][dynamic]u8) -> int {
	R := len(grid)
	C := len(grid[0])
	RC := R * C
	diagonals := 0

	for i in 0 ..< RC {
		r1 := i / C
		c1 := i % C
		if grid[r1][c1] != '#' do continue
		for j in (i + 1) ..< RC {
			r2 := j / C
			c2 := j % C
			if grid[r2][c2] != '#' do continue

			dr := r2 - r1
			dc := c2 - c1

			// no int, no valid corner
			if (dr + dc) % 2 != 0 || (dr - dc) % 2 != 0 do continue

			// determine possible diagonals
			r3 := (r1 + r2 - dc) / 2
			c3 := (c1 + c2 + dr) / 2
			r4 := (r1 + r2 + dc) / 2
			c4 := (c1 + c2 - dr) / 2
			if is_tree(grid, r3, c3) && is_tree(grid, r4, c4) do diagonals += 1
		}
	}

	// We considered both diagonals, halve it.
	return diagonals / 2
}

@(private = "file")
is_tree :: proc(grid: [dynamic][dynamic]u8, r, c: int) -> bool {
	return r >= 0 && r < len(grid) && c >= 0 && c < len(grid[0]) && grid[r][c] == '#'
}
