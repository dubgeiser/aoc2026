package main

import "core:bytes"
import "core:container/queue"
import "core:fmt"
import "core:mem"
import vmem "core:mem/virtual"
import "core:slice"
import "core:strings"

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

@(private = "file")
Pos_Small :: u16

@(private = "file")
Pos_Q_Broadcast :: struct {
	positions: []Pos_Small,
	steps:     int,
}
@(private = "file")
pack_pos :: proc(r, c: int) -> Pos_Small {
	return (u16(r) << 8) | u16(c)
}
@(private = "file")
unpack_pos :: proc(p: Pos_Small) -> Pos {
	return {int(p >> 8), int(p & 0x00ff)}
}

@(private = "file")
Visited_Broadcast :: map[string]struct{}

main :: proc() {
	content, arena := input.read()
	defer vmem.arena_destroy(&arena)
	alloc := vmem.arena_allocator(&arena)

	regions_raw := bytes.split(content, []u8{'\n', '\n'}, allocator = alloc)
	grids := make([dynamic]Grid, allocator = alloc)
	for reg in regions_raw do append(&grids, bytes.split(reg, []u8{'\n'}, allocator = alloc))

	total := 1
	for g in grids {
		robots, shelters := find_robots_and_shelters(g)
		steps := 0
		for i in 0 ..< len(robots) do steps += shortest_path(g, robots[i], shelters[i])
		total *= steps
		delete(robots)
		delete(shelters)
	}
	fmt.println(total)

	// --[ Part 2
	// Do the same but for all the robots "at once"
	total = 1
	for g in grids {
		robots, shelters := find_robots_and_shelters_broadcast(g)
		total *= shortest_path_broadcast(g, robots[:], shelters[:])
		delete(robots)
		delete(shelters)
	}
	fmt.println(total)
}

@(private = "file")
find_robots_and_shelters :: proc(g: Grid) -> ([dynamic]Pos, [dynamic]Pos) {
	robots := make([dynamic]Pos)
	shelters := make([dynamic]Pos)
	for r := 0; r < len(g); r += 1 {
		for c := 0; c < len(g[0]); c += 1 {
			if g[r][c] == '@' do append(&robots, {r, c})
			if g[r][c] == 'S' do append(&shelters, {r, c})
		}
	}
	return robots, shelters
}

@(private = "file")
find_robots_and_shelters_broadcast::proc(g: Grid) -> ([dynamic]Pos_Small, [dynamic]Pos_Small) {
	robots := make([dynamic]Pos_Small)
	shelters := make([dynamic]Pos_Small)
	for r := 0; r < len(g); r += 1 {
		for c := 0; c < len(g[0]); c += 1 {
			if g[r][c] == '@' do append(&robots, pack_pos(r, c))
			if g[r][c] == 'S' do append(&shelters, pack_pos(r, c))
		}
	}
	return robots, shelters
}

@(private = "file")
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
			visited[nb] = {}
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

@(private = "file")
shortest_path_broadcast :: proc(g: Grid, robots, shelters: []Pos_Small) -> int {
	visited := make(Visited_Broadcast)
	defer {
		for v in visited do delete(v)
		delete(visited)
	}
	q: queue.Queue(Pos_Q_Broadcast)
	queue.init(&q)
	defer {
		for queue.len(q) > 0 {
			s := queue.dequeue(&q)
			delete(s.positions)
		}
		queue.destroy(&q)
	}
	start := slice.clone(robots)
	visited[strings.clone(hash(start))] = {}
	queue.enqueue(&q, {start, 0})
	for queue.len(q) > 0 {
		curr := queue.dequeue(&q)
		if arrived(curr.positions, shelters) {
			delete(curr.positions)
			return curr.steps
		}
		nbs := neighbors_broadcast(g, curr.positions, &visited)
		for nb in nbs do queue.enqueue(&q, {nb, curr.steps + 1})
		delete(nbs)
		delete(curr.positions)
	}
	return -1
}

@(private = "file")
neighbors_broadcast :: proc(
	g: Grid,
	positions: []Pos_Small,
	visited: ^Visited_Broadcast,
) -> [dynamic][]Pos_Small {
	nbs := make([dynamic][]Pos_Small)
	temp := make([]Pos_Small, len(positions))
	defer delete(temp)
	for d in DIR {
		changed := false
		for p, i in positions {
			pp := unpack_pos(p) + d
			if g[pp[0]][pp[1]] != '#' {
				temp[i] = pack_pos(pp[0], pp[1])
				changed = true
			} else do temp[i] = p
		}
		if !changed do continue
		key := hash(temp)
		if key in visited^ do continue
		visited[strings.clone(key)] = {}
		append(&nbs, slice.clone(temp))
	}
	return nbs
}

@(private = "file")
hash :: proc(positions: []Pos_Small) -> string {
	return string(mem.slice_to_bytes(positions))
}

@(private = "file")
arrived :: proc(robots, shelters: []Pos_Small) -> bool {
	for i in 0 ..< len(robots) do if robots[i] != shelters[i] do return false
	return true
}
