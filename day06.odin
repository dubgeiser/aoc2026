package main

import "core:container/queue"
import "core:fmt"
import "core:mem"
import vmem "core:mem/virtual"
import "core:slice"
import "core:strconv"
import "core:strings"

import "aoc/input"

Adjacency_List :: map[int][dynamic]int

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
	for v, _ in adj {
		distances := bfs(adj, v, arena_alloc)
		ecc := 0
		for _, distance in distances do ecc = max(ecc, distance)
		if ecc < ecc_min {
			ecc_min = ecc
			center = v
		}
	}

	fmt.println(center)
}

add_neighbor :: proc(adj: ^Adjacency_List, src, dst: int) {
	nbs, exists := adj^[src]
	if !exists do nbs = [dynamic]int{}
	if !slice.contains(nbs[:], dst) {
		append(&nbs, dst)
		adj^[src] = nbs
	}
}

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
