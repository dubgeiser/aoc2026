// We can represent the grid as [][]u8
// Where u8 represents all the candidates for that tile.
// Since we only have 6 shapes, we can easily represent this in an u8: 1 bit for
// every possible shape.
// We can use bits to represent all possible shapes, 0 for an obstruction.
// We keep arrays for lookup values (chars, openings of each shape, etc...)
// The shapes themselves can be u8's themselves (enum?)
// If we keep everything in the same order, fori loops will easily find the values
// we want.
//
// Directions we need to have double: once in {y, x} form to find neighbors and
// once in u8 to do bit arithmetic with the grid values to check for connections
// (openings).
// For instance:
// '|' connects up and down, so it can be written as `UP | DOWN`
// '-' connects left and right => `LEFT | RIGHT`
// '7' connects left and down => `LEFT | DOWN`
// etc...
// connections are bidirectional, so that fits nice with `LEFT | RIGHT` ==
// `RIGHT | LEFT', there's no need to keep track of orientation (euhm,
// _yet_ :seenoevil:)
//
// The partially repaired mainboard can then be build by first setting all the
// tiles that we're certain of; corners.  Then reducing the candidates for the
// tiles that are along the edge of the grid and those that are next to an
// obstruction.
// And as a final step eliminating the candidates that cannot connect to each
// other... Think I'll need to write some code for that :-)
//
// Testing if a tile has an opening in a certain direction, it can be done with:
// `mask & DIRECTON != 0`
// So if we're dealing with an 'F' tile:
// tile := Tile{.Fixed, 0, RIGHT | DOWN}
// fmt.println(tile.openings & LEFT != 0)  // false
// fmt.println(tile.openings & UP != 0)    // false
// fmt.println(tile.openings & RIGHT != 0) // true
// fmt.println(tile.openings & DOWN != 0)  // true
//
// We can represent 'all shapes' as u8((1<<6) - 1)
// This is the initial state for `.`'s.
//
// Removing a shape from possible candidates:
// Since Shape is an enum 0..5, we can find its bit in the candidates by
// shape_bit := u8(1<<Shape) (we could make shape_bit a function)
// This determines its position in candidates, so we can remove it by
// `candidates &= ~shape_bit`
// For instance we start with |LJ-F7 as possible candidates
// And the remove the J
// fmt.println(shape_bit(.Up_Right))
// fmt.println(shape_bit(.Left_Right))
// tile = Tile{.Unknown, ALL_SHAPES, 0}
// fmt.println(tile.candidates) // 63  -> 111111
// tile.candidates &= ~shape_bit(.Left_Up)
// fmt.println(tile.candidates) //  55 -> 110111
//
// So, make each cell/tile a u8, being the candidates mask
// Obstruction has no candidates, Fixed has 1, Unknown has several...
// Note that this makes it impossible to distinguish an Unknown with 1 candidate
// from a fixed.  But that doesn't seem to be a problem for now.  If we need it,
// we can still store it separately.

#+feature dynamic-literals

package main

import "core:bytes"
import "core:container/queue"
import "core:fmt"
import "core:mem"
import vmem "core:mem/virtual"

import "aoc/input"

// u8 is big enough to represent the state of a tile
Grid :: [][]u8

@(private = "file")
Pos :: [2]int // To put on the queue

// The 6 shapes as 0 based indices
Shape :: enum u8 {
	Up_Right,
	Right_Down,
	Down_Left,
	Left_Up,
	Up_Down,
	Left_Right,
}

SHAPE_COUNT :: 6

// Bases for building our bit masks:
// J is `UP | LEFT` for instance
UP :: u8(1 << 0)
RIGHT :: u8(1 << 1)
DOWN :: u8(1 << 2)
LEFT :: u8(1 << 3)

// Initial state of an unknown tile
ALL_SHAPES :: u8((1 << SHAPE_COUNT) - 1)

SHAPE_OPENINGS := [SHAPE_COUNT]u8 {
	UP | RIGHT,
	RIGHT | DOWN,
	DOWN | LEFT,
	LEFT | UP,
	UP | DOWN,
	LEFT | RIGHT,
}

SHAPE_COST := [SHAPE_COUNT]int{11, 5, 7, 13, 2, 3}

D := [4]Pos{{-1, 0}, {0, 1}, {1, 0}, {0, -1}}
D_BITS := [4]u8{UP, RIGHT, DOWN, LEFT}

// Return the bit value for a Shape
// Allows for manipulating a Tile's candidates
// Example:
// fmt.println(shape_bit(.Up_Right))   //  1
// fmt.println(shape_bit(.Left_Right)) // 32
shape_bit :: proc(s: Shape) -> u8 {return 1 << s}

// Return the opposite of a given direction bitmask
opposite :: proc(d: u8) -> u8 {return ((d << 2) | (d >> 2)) & 0x0F}

// Are we dealing with a single candidate?
// If so, also return it.
single_candidate :: proc(candidates: u8) -> (Shape, bool) {
	for i in 0 ..< SHAPE_COUNT do if candidates == shape_bit(Shape(i)) do return Shape(i), true
	return {}, false
}

// Return the count of the given candidates
// ! Do not pass an obstacle!
candidate_count :: proc(candidates: u8) -> int {
	count := 0
	for i in 0 ..< SHAPE_COUNT do if candidates & shape_bit(Shape(i)) != 0 do count += 1
	return count
}

// Takes a char and returns its state representation, i.e. the decimal of the
// binary number that has a `1` at the position for that shape.
char_candidates :: proc(ch: u8) -> u8 {
	switch ch {
	case '#':
		return 0
	case '.':
		return ALL_SHAPES
	case '|':
		return shape_bit(.Up_Down)
	case '-':
		return shape_bit(.Left_Right)
	case 'F':
		return shape_bit(.Right_Down)
	case '7':
		return shape_bit(.Down_Left)
	case 'L':
		return shape_bit(.Up_Right)
	case 'J':
		return shape_bit(.Left_Up)
	}
	return 0
}

// Convert candidates state to a char, used for printing.
candidates_char :: proc(candidates: u8) -> u8 {
	if candidates == 0 do return '#'
	s, ok := single_candidate(candidates)
	if !ok do return '.'
	switch s {
	case .Up_Down:
		return '|'
	case .Left_Right:
		return '-'
	case .Right_Down:
		return 'F'
	case .Down_Left:
		return '7'
	case .Up_Right:
		return 'L'
	case .Left_Up:
		return 'J'
	}
	return '?'
}

main :: proc() {
	content, arena := input.read()
	defer vmem.arena_destroy(&arena)
	alloc := vmem.arena_allocator(&arena)

	g_orig := bytes.split(content, []u8{'\n'}, allocator = alloc)
	g := mkgrid(g_orig, allocator = alloc)
	R, C := len(g), len(g[0])

	// In part 1, 0 candidates in the grid meant that it was an obstacle.
	// For part 2 we need to be able to distinguish between an obstacle and
	// candidates that are completely pruned.
	is_obstacle := mkobstacles(g, alloc)

	set_corners(g)
	reduce_candidates(g, is_obstacle)
	fill_unknowns(g, is_obstacle)
	fmt.println(cost(g))

	// --[ Part 2
	g = mkgrid(g_orig, allocator = alloc)
	set_corners(g)
	reduce_candidates(g, is_obstacle)
	fill_unknowns(g, is_obstacle)
	if !solve(g, is_obstacle, alloc) do fmt.eprintln("No solution")
	else do fmt.println(cost(g))
}

mkobstacles :: proc(g: Grid, allocator: mem.Allocator) -> [][]bool {
	R, C := len(g), len(g[0])
	obstacles := make([][]bool, R, allocator = allocator)
	for r in 0 ..< R do obstacles[r] = make([]bool, C, allocator = allocator)
	for r in 0 ..< R do for c in 0 ..< C do obstacles[r][c] = g[r][c] == 0
	return obstacles
}

is_full_loop :: proc(g: Grid, is_obstacle: [][]bool) -> bool {
	R, C := len(g), len(g[0])

	start: Pos
	active_count := 0

	// Ensure every active tile is solved.
	for r in 0 ..< R do for c in 0 ..< C {
		if is_obstacle[r][c] do continue
		if _, ok := single_candidate(g[r][c]); !ok do return false
		if active_count == 0 do start = {r, c}
		active_count += 1
	}

	if active_count == 0 do return false

	// Start by following the first opening of the starting tile.
	start_shape, _ := single_candidate(g[start[0]][start[1]])
	openings := SHAPE_OPENINGS[start_shape]
	first_dir := -1
	for i in 0 ..< 4 {
		if openings & D_BITS[i] != 0 {
			first_dir = i
			break
		}
	}
	if first_dir == -1 do return false

	curr := start + D[first_dir]
	came_from := opposite(D_BITS[first_dir])
	visited_count := 1

	for curr != start {
		r, c := curr[0], curr[1]
		if r < 0 || r >= R || c < 0 || c >= C do return false
		if is_obstacle[r][c] do return false

		s, ok := single_candidate(g[r][c])
		if !ok do return false

		openings = SHAPE_OPENINGS[s]

		// The current tile must connect back to the previous tile.
		if openings & came_from == 0 do return false

		// Find its other opening.
		next_dir := -1
		for i in 0 ..< 4 {
			if D_BITS[i] != came_from && openings & D_BITS[i] != 0 {
				next_dir = i
				break
			}
		}
		if next_dir == -1 do return false

		next := curr + D[next_dir]
		nr, nc := next[0], next[1]
		if nr < 0 || nr >= R || nc < 0 || nc >= C || is_obstacle[r][c] do return false

		// Check that the next tile connects back to this one.
		ns, next_ok := single_candidate(g[nr][nc])
		if !next_ok do return false
		if SHAPE_OPENINGS[ns] & opposite(D_BITS[next_dir]) == 0 do return false

		curr = next
		came_from = opposite(D_BITS[next_dir])
		visited_count += 1

		// Prevent an invalid traversal from going on indefinitely.
		if visited_count > active_count do return false
	}

	return visited_count == active_count
}

// Find where x belongs to by following its parent until it reaches a self-pointing node: that is the 
find :: proc(parent: []int, x: int) -> int {
	x := x
	for parent[x] != x {
		parent[x] = parent[parent[x]]
		x = parent[x]
	}
	return x
}

// Joins a and b. If they were already connected, returns the size of the loop
// that was closed, otherwise 0.
link :: proc(parent, size: []int, a, b: int) -> int {
	ra, rb := find(parent, a), find(parent, b)
	if ra == rb do return size[ra]
	if size[ra] < size[rb] do ra, rb = rb, ra
	parent[rb] = ra
	size[ra] += size[rb]
	return 0
}

// True if a solved tile at (r, c) opens towards `dir`.
opens_to :: proc(g: Grid, r, c: int, dir: u8) -> bool {
	s, ok := single_candidate(g[r][c])
	return ok && SHAPE_OPENINGS[s] & dir != 0
}

// Does the grid have a loop that isn't using all the tiles.
// i.e. the path of the loop doesn't include the given count of tiles that are known.
// See "disjoint-set" / "union-find":
// A fixed tile is a node and a connection between 2 neighboring tiles is an edge.
// The tiles that are connected form a path.
//   - parent[i] points from i to its 'end'
//   - size[i] store how many tiles in that path
// Initially every tile is its own end.
has_premature_cycle :: proc(
	g: Grid,
	is_obstacle: [][]bool,
	active_count: int,
	allocator: mem.Allocator,
) -> bool {
	R, C := len(g), len(g[0])
	parent := make([]int, R * C, allocator = allocator)
	size := make([]int, R * C, allocator = allocator)
	defer delete(parent, allocator)
	defer delete(size, allocator)
	for i in 0 ..< R * C {
		parent[i] = i
		size[i] = 1
	}
	for r in 0 ..< R do for c in 0 ..< C {
		if is_obstacle[r][c] do continue
		a := r * C + c
		// Only look right and down so each edge is added once
		if c + 1 < C && opens_to(g, r, c, RIGHT) && opens_to(g, r, c + 1, LEFT) {
			if loop := link(parent, size, a, a + 1); loop != 0 && loop != active_count do return true
		}
		if r + 1 < R && opens_to(g, r, c, DOWN) && opens_to(g, r + 1, c, UP) {
			if loop := link(parent, size, a, a + C); loop != 0 && loop != active_count do return true
		}
	}
	return false
}

solve :: proc(g: Grid, is_obstacle: [][]bool, allocator: mem.Allocator) -> bool {
	R, C := len(g), len(g[0])

	// Find tile with fewest remaining candidates
	active_count := 0
	best_r, best_c := -1, -1
	best_count := SHAPE_COUNT + 1
	for r in 0 ..< R do for c in 0 ..< C {
		if is_obstacle[r][c] do continue
		active_count += 1
		n := candidate_count(g[r][c])
		if n == 0 do return false // contradiction

		if n > 1 && n < best_count {
			best_count = n
			best_r, best_c = r, c
		}
	}

	// Reject loops that do not use all tiles
	if has_premature_cycle(g, is_obstacle, active_count, allocator) do return false

	// every tile solved, is it a full loop?
	if best_r == -1 do return is_full_loop(g, is_obstacle)

	// Try each remaining candidate
	candidates := g[best_r][best_c]
	for i in 0 ..< SHAPE_COUNT {
		candidate := shape_bit(Shape(i))
		if candidates & candidate == 0 do continue

		// branch out to see if this candidate yields a solution
		branch := cpgrid(g)
		branch[best_r][best_c] = candidate

		if fill_unknowns(branch, is_obstacle, {best_r, best_c}) &&
		   solve(branch, is_obstacle, allocator) {
			mvgrid(g, branch)
			for r in 0 ..< R do delete(branch[r])
			delete(branch)
			return true
		}
		for r in 0 ..< R do delete(branch[r])
		delete(branch)
	}
	// No solution
	return false
}

set_corners :: proc(g: Grid) {
	R, C := len(g), len(g[0])
	g[0][0] = char_candidates('F')
	g[0][C - 1] = char_candidates('7')
	g[R - 1][0] = char_candidates('L')
	g[R - 1][C - 1] = char_candidates('J')
}

reduce_candidates :: proc(g: Grid, is_obstacle: [][]bool) {
	R, C := len(g), len(g[0])
	for r in 0 ..< R do for c in 0 ..< C {
		if is_obstacle[r][c] do continue
		pruned := g[r][c]
		for i in 0 ..< len(D) {
			d, du8 := D[i], D_BITS[i]
			rr, cc := r + d[0], c + d[1]
			if rr < 0 || rr >= R || cc < 0 || cc >= C || is_obstacle[rr][cc] {
				pruned = prune_blocked(pruned, du8)
			}
		}
		if pruned != g[r][c] do g[r][c] = pruned
	}
}

// Prune the given candidates from the shapes that can connect to an
// obstructions
prune_blocked :: proc(candidates: u8, direction: u8) -> u8 {
	pruned := candidates
	for i in 0 ..< SHAPE_COUNT {
		bit := u8(1) << u8(i)
		if (pruned & bit) == 0 do continue
		if (SHAPE_OPENINGS[i] & direction) != 0 do pruned &= ~bit
	}
	return pruned
}

// If `from` is given, it'll put only that element on the queue
fill_unknowns :: proc(g: Grid, is_obstacle: [][]bool, from: Maybe(Pos) = nil) -> bool {
	R, C := len(g), len(g[0])
	q: queue.Queue(Pos)
	queue.init(&q)
	defer queue.destroy(&q)
	if start, ok := from.?; ok {
		if !is_obstacle[start[0]][start[1]] do queue.enqueue(&q, start)
	} else {
		for r in 0 ..< R do for c in 0 ..< C {
			if !is_obstacle[r][c] do queue.enqueue(&q, {r, c})
		}
	}
	for queue.len(q) > 0 {
		curr_pos := queue.dequeue(&q)
		curr_tile := g[curr_pos[0]][curr_pos[1]]
		for i in 0 ..< len(D) {
			nb_pos := curr_pos + D[i]
			r, c := nb_pos[0], nb_pos[1]
			if r < 0 || r >= R || c < 0 || c >= C do continue
			if is_obstacle[r][c] do continue

			pruned := prune_candidates(curr_tile, D_BITS[i], g[r][c])

			// queue changed, non contradicting candidates
			if pruned != g[r][c] {
				if pruned == 0 do return false
				g[r][c] = pruned
				queue.enqueue(&q, nb_pos)
			}
		}
	}
	return true
}

// Given a state, prune the candidates of the neighbor to the `toward_nb`.
// So if you want to check curr and its nb to the right, you pass RIGHT.
// Return the pruned candidates of the neighbor.
prune_candidates :: proc(curr, toward_nb, nb: u8) -> u8 {
	toward_curr := opposite(toward_nb)
	pruned := nb
	for nb_i in 0 ..< SHAPE_COUNT {
		nb_bit := u8(1) << u8(nb_i)
		if pruned & nb_bit == 0 do continue
		nb_opens := (SHAPE_OPENINGS[nb_i] & toward_curr) != 0
		has_support := false
		// check if we find a supporting shape in curr.
		for curr_i in 0 ..< SHAPE_COUNT {
			curr_bit := u8(1) << u8(curr_i)
			if curr & curr_bit == 0 do continue
			curr_opens := (SHAPE_OPENINGS[curr_i] & toward_nb) != 0
			if curr_opens == nb_opens {
				has_support = true
				break
			}
		}
		if !has_support do pruned &= ~nb_bit
	}
	return pruned
}

mkgrid :: proc(g_orig: [][]u8, allocator: mem.Allocator) -> Grid {
	R, C := len(g_orig), len(g_orig[0])
	g := make(Grid, R, allocator = allocator)
	for r in 0 ..< R do g[r] = make([]u8, C, allocator = allocator)
	for r in 0 ..< R do for c in 0 ..< C do g[r][c] = char_candidates(g_orig[r][c])
	return g
}

cpgrid :: proc(g: Grid) -> Grid {
	R := len(g)
	cp := make(Grid, R)
	for r in 0 ..< R {
		cp[r] = make([]u8, len(g[r]))
		for c in 0 ..< len(g[r]) do cp[r][c] = g[r][c]
	}
	return cp
}

mvgrid :: proc(dst, src: Grid) {
	R, C := len(dst), len(dst[0])
	for r in 0 ..< R do for c in 0 ..< C do dst[r][c] = src[r][c]
}

tile_cost :: proc(candidates: u8, r, c: int) -> int {
	s, ok := single_candidate(candidates)
	if !ok do return 0
	return SHAPE_COST[s] * (1 + r + c * 1000)
}

@(private = "file")
cost :: proc(g: Grid) -> int {
	R, C := len(g), len(g[0])
	cost := 0
	for r in 0 ..< R do for c in 0 ..< C do cost += tile_cost(g[r][c], r, c)
	return cost
}

@(private = "file")
gprint :: proc(g: Grid) {
	R, C := len(g), len(g[0])
	for r in 0 ..< R {
		for c in 0 ..< C {
			fmt.printf("%c", candidates_char(g[r][c]))
		}
		fmt.println()
	}
}
