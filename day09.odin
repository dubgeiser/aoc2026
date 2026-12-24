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

	g := mkgrid(bytes.split(content, []u8{'\n'}, allocator = alloc), allocator = alloc)
	set_corners(g)
	reduce_candidates(g)
	fill_unknowns(g)
	fmt.println(cost(g))
}

set_corners :: proc(g: Grid) {
	R, C := len(g), len(g[0])
	g[0][0] = char_candidates('F')
	g[0][C - 1] = char_candidates('7')
	g[R - 1][0] = char_candidates('L')
	g[R - 1][C - 1] = char_candidates('J')
}

reduce_candidates :: proc(g: Grid) {
	R, C := len(g), len(g[0])
	for r in 0 ..< R do for c in 0 ..< C {
		if g[r][c] == 0 do continue
		pruned := g[r][c]
		for i in 0 ..< len(D) {
			d, du8 := D[i], D_BITS[i]
			rr, cc := r + d[0], c + d[1]
			if rr < 0 || rr >= R || cc < 0 || cc >= C || g[rr][cc] == 0 {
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

fill_unknowns :: proc(g: Grid) {
	q: queue.Queue(Pos)
	queue.init(&q)
	defer queue.destroy(&q)
	R, C := len(g), len(g[0])
	for r in 0 ..< R do for c in 0 ..< C do if g[r][c] != 0 do queue.enqueue(&q, {r, c})
	for queue.len(q) > 0 {
		curr_pos := queue.dequeue(&q)
		curr_tile := g[curr_pos[0]][curr_pos[1]]
		for i in 0 ..< len(D) {
			nb_pos := curr_pos + D[i]
			r, c := nb_pos[0], nb_pos[1]
			if r < 0 || r >= R || c < 0 || c >= C do continue
			if g[r][c] == 0 do continue
			pruned := prune_candidates(curr_tile, D_BITS[i], g[r][c])
			// state changed, put it on the queue
			if pruned != g[r][c] {
				g[r][c] = pruned
				queue.enqueue(&q, nb_pos)
			}
		}
	}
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
	for i in 0 ..< R do g[i] = make([]u8, C, allocator = allocator)
	for r in 0 ..< R do for c in 0 ..< C do g[r][c] = char_candidates(g_orig[r][c])
	return g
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
