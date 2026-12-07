package main

import "core:fmt"
import "core:mem"
import vmem "core:mem/virtual"
import "core:strings"

import "aoc/input"

@(private = "file")
Pos :: [2]int

main :: proc() {
	lines, arena := input.read_string()
	defer vmem.arena_destroy(&arena)
	arena_alloc := vmem.arena_allocator(&arena)

	instructions := make(map[string]string, allocator = arena_alloc)
	known := make(map[string]Pos, allocator = arena_alloc)
	for l in strings.split_lines_iterator(&lines) {
		parts := strings.split_n(l, " is ", 2, allocator = arena_alloc)
		name, ins := parts[0], parts[1]
		if strings.contains(ins, "at ") do known[name] = parse_pos(ins, arena_alloc)
		else do instructions[name] = ins
	}
	pos:=find_location("SHOVEL", &instructions, &known, arena_alloc)
	fmt.printf("%d,%d\n", pos[0], pos[1])
}

find_location :: proc(
	name: string,
	instructions: ^map[string]string,
	known: ^map[string]Pos,
	alloc: mem.Allocator,
) -> Pos {

	if name in known do return known[name]

	ins := instructions[name]
	if strings.contains(ins, "between") {
		name1, name2 := parse_between(ins, alloc)
		known[name] = middle(
			find_location(name1, instructions, known, alloc),
			find_location(name2, instructions, known, alloc),
		)
	} else if strings.contains(ins, "from") {
		from, d := parse_from(ins, alloc)
		if from in known do known[name] = known[from] + d
		else do known[name] = find_location(from, instructions, known, alloc) + d
	}
	return known[name]
}

@(private = "file")
parse_pos :: proc(s: string, alloc: mem.Allocator) -> Pos {
	numbers := input.parse_ints(s, alloc)
	return Pos{numbers[0], numbers[1]}
}

@(private = "file")
parse_between :: proc(s: string, alloc: mem.Allocator) -> (string, string) {
	// between AAA and BBB
	//   0      1   2   3
	parts := strings.split(s, " ", allocator = alloc)
	return parts[1], parts[3]
}

@(private = "file")
middle :: proc(p1, p2: Pos) -> Pos {
	return {(p1.x + p2.x) / 2, (p1.y + p2.y) / 2}
}

parse_from :: proc(s: string, alloc: mem.Allocator) -> (string, Pos) {
	// 12,-24 from BBB
	//    0    1    2
	parts := strings.split(s, " ", allocator = alloc)
	return parts[2], parse_pos(parts[0], alloc)
}
