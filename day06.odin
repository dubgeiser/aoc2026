#+feature dynamic-literals
package main

import "core:container/queue"
import "core:fmt"
import "core:math"
import "core:mem"
import vmem "core:mem/virtual"
import "core:slice"
import "core:strconv"
import "core:strings"

import "aoc/input"

@(private = "file")
Adjacency_List :: map[int][dynamic]int
Pos :: struct {
	x, y: int,
}
Distance_Map :: map[int]map[int]int

main :: proc() {
	lines, arena := input.read_string()
	defer vmem.arena_destroy(&arena)
	arena_alloc := vmem.arena_allocator(&arena)

	adj := make(Adjacency_List, allocator = arena_alloc)
	for l in strings.split_lines_iterator(&lines) {
		parts := strings.split(l, "-")
		src := strconv.parse_int(parts[0]) or_else -1
		for nb in strings.split_iterator(&parts[1], ",") {
			dst := strconv.parse_int(nb) or_else -1
			add_neighbor(&adj, src, dst)
			add_neighbor(&adj, dst, src)
		}
		delete(parts)
	}

	// There's something called 'eccentricity of a vertex':
	// "The vertex with the smallest maximum distance to every other vertex."
	// The graph is unweighted, so we could use BFS to find all the distances from
	// one vertex to all the others.
	// The maximum distance for each vertex is its "eccentricity".
	// The vertex with the smallest eccentricity would be the center.
	center := -1
	ecc_min := max(int)

	// BFS distances lookup for part2
	// All distances from one id to all the other id's
	id2distances := make(Distance_Map, allocator = arena_alloc)

	for v, _ in adj {
		distances := bfs(adj, v, arena_alloc)
		id2distances[v] = distances
		ecc := 0
		for _, distance in distances do ecc = max(ecc, distance)
		if ecc < ecc_min {
			ecc_min = ecc
			center = v
		}
	}

	fmt.println(center)

	// --[ Part 2
	// Create a list of known ID's and their positions map[int]Pos
	// Determine the Pos of a given ID by using the known Pos and distances or
	// try infering from assigning {0, 0} to known corners?
	//
	// I've sorted the adjacent list and stored it as txt file, to examine it
	// visually.
	// Worth noting:
	//   - The source ID's neatly increase from 1 to 1680 and then has 2026 as last ID
	//   - none of the ID's 1681 through 2025 appear as neighbors
	//   - If we're dealing with rectangular grid without gaps (as the puzzle
	//   _suggests_), BFS distances will be the same as Manhattan distances.

	// Given that we have the BFS distance of each anchor to 2026 and their
	// positions, we should be able to deduce the position of 2026.
	//     d = |x-x'| + |y-y'| == d_bfs
	// We loop through a range of x values, for each x we go through a range of
	// y values, see if all manhattan distances for anchor 1, 2, 3 are equal to
	// the bfs ones and "boom", we have found it?
	// Future Per: we find **9**

	anchors := map[int]Pos {
		1 = {47, 30},
		2 = {29, 59},
		3 = {56, 35},
	}

	// This finds 9 candidates that I don't know how to reduce yet.
	// Just try them all and see ¯\_(ツ)_/¯
	// 39,35 X
	// 40,36 X
	// 41,37 <-- FOUND IT!
	// 42,38
	// 43,39 X
	// 44,40
	// 45,41
	// 46,42 X
	// 47,43 X
	//
	// print_candidates(find_candidates(2026, anchors, id2distances, arena_alloc))

	// Let's try finding all the anchors first...
	// for id, _ in adj {
	// 	c := find_candidates(id, anchors, id2distances, arena_alloc)
	// 	if len(c) == 1 do anchors[id] = c[0]
	// }
	// Trying all id's takes almost a minute to come up with a result, but it _does_ come up with _one_ solution
	// Let's reduce to some special cases (I already tried the corners, they yield more than 1 candidate...
	// But sides seems interesting... 
	for id, nb in adj {
		if len(nb) != 3 do continue
		c := find_candidates(id, anchors, id2distances, arena_alloc)
		if len(c) == 1 do anchors[id] = c[0]
	}
	print_candidates(find_candidates(2026, anchors, id2distances, arena_alloc))
}

@(private = "file")
print_candidates :: proc(candidates: []Pos) {
	for each in candidates do fmt.printf("%d,%d\n", each.x, each.y)
}

@(private = "file")
add_neighbor :: proc(adj: ^Adjacency_List, src, dst: int) {
	nbs, exists := adj^[src]
	if !exists do nbs = [dynamic]int{}
	if !slice.contains(nbs[:], dst) {
		append(&nbs, dst)
		adj^[src] = nbs
	}
}

@(private = "file")
bfs :: proc(adj: Adjacency_List, start: int, alloc: mem.Allocator) -> map[int]int {
	distances := make(map[int]int, allocator = alloc)
	q: queue.Queue(int)
	queue.init(&q, allocator = alloc)

	distances[start] = 0
	queue.enqueue(&q, start)

	for queue.len(q) > 0 {
		current := queue.dequeue(&q)
		nbs, exists := adj[current]
		if !exists do continue

		for nb in nbs {
			_, visited := distances[nb]
			if !visited {
				distances[nb] = distances[current] + 1
				queue.enqueue(&q, nb)
			}
		}
	}

	return distances
}

@(private = "file")
find_candidates :: proc(
	id: int,
	anchors: map[int]Pos,
	dmap: Distance_Map,
	allocator: mem.Allocator,
) -> []Pos {

	candidates := make([dynamic]Pos, allocator = allocator)
	xx, yy := anchors[1].x, anchors[1].y
	d := dmap[1][id]
	for x in xx - d ..= xx + d do for y in yy - d ..= yy + d {
		valid := true
		for i, pos in anchors do valid = valid && manhattan({x, y}, pos) == dmap[i][id]
		if valid do append(&candidates, {x, y})
	}
	return candidates[:]
}

@(private = "file")
manhattan :: proc(a, b: Pos) -> int {
	return math.abs(a.x - b.x) + math.abs(a.y - b.y)
}
