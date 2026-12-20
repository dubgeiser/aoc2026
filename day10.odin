package main

import "core:bytes"
import "core:container/queue"
import "core:fmt"
import vmem "core:mem/virtual"

import "aoc/input"

@(private = "file")
Pos :: [2]int

@(private = "file")
Grid :: [][]u8

@(private = "file")
Pos_Q :: struct {
	pos:   Pos,
	steps: int,
}

main :: proc() {
	content, arena := input.read()
	defer vmem.arena_destroy(&arena)
	alloc := vmem.arena_allocator(&arena)

	regions_raw := bytes.split(content, []u8{'\n', '\n'}, allocator = alloc)
	grids := make([dynamic]Grid)
	for reg in regions_raw do append(&grids, bytes.split(reg, []u8{'\n'}, allocator = alloc))

	total := 1
	for g in grids {
		robots := make([dynamic]Pos)
		shelters := make([dynamic]Pos)
		for r := 0; r < len(g); r += 1 {
			for c := 0; c < len(g[0]); c += 1 {
				if g[r][c] == '@' do append(&robots, {r, c})
				if g[r][c] == 'S' do append(&shelters, {r, c})
			}
		}
		assert(len(robots) == len(shelters))
		steps := 0
		for i in 0 ..< len(robots) do steps += shortest_path(g, robots[i], shelters[i])
		total *= steps
	}
	fmt.println(total)
}

DIR :: []Pos{{-1, 0}, {1, 0}, {0, -1}, {0, 1}}

@(private = "file")
shortest_path :: proc(g: Grid, start, end: Pos) -> int {
	visited := make(map[Pos]struct{})
	defer delete(visited)
	q: queue.Queue(Pos_Q)
	queue.init(&q)
	defer queue.destroy(&q)
	queue.enqueue(&q, {start, 0})
	for queue.len(q) > 0 {
		curr := queue.dequeue(&q)
		visited[curr.pos] = {}
		if curr.pos == end do return curr.steps
		nbs := neighbors(g, curr.pos)
		defer delete(nbs)
		for nb in nbs {
			if nb in visited do continue
			queue.enqueue(&q, {nb, curr.steps + 1})
		}
	}
	return -1
}

@(private = "file")
neighbors :: proc(g: Grid, p: Pos) -> [dynamic]Pos {
	ps := make([dynamic]Pos)
	for d in DIR {
		pp := p + d
		// Grids are surrounded by '#', no need to check grid boundaries.
		if g[pp[0]][pp[1]] == '#' do continue
		append(&ps, pp)
	}
	return ps
}
