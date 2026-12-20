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
	find_locations(&instructions, &known, arena_alloc)
	pos := known["SHOVEL"]
	fmt.printf("%d,%d\n", pos[0], pos[1])

	// --[ Part 2
	pos = known["X"]
	fmt.printf("%d,%d\n", pos[0], pos[1])
}

find_locations :: proc(
	instructions: ^map[string]string,
	known: ^map[string]Pos,
	alloc: mem.Allocator,
) {
	changed := true

	for changed {
		changed = false

		for name, ins in instructions^ {
			if strings.contains(ins, "between") {
				left, right := parse_between(ins, alloc)

				// Forward: midpoint known from both endpoints.
				if left_pos, left_ok := known^[left]; left_ok {
					if right_pos, right_ok := known^[right]; right_ok {
						if !(name in known^) {
							known^[name] = (left_pos + right_pos) / 2
							changed = true
						}
					}
				}

				// Reverse: infer one endpoint from the midpoint and
				// the other endpoint.
				if mid_pos, mid_ok := known^[name]; mid_ok {
					if right_pos, right_ok := known^[right]; right_ok {
						if !(left in known^) {
							known^[left] = mid_pos * 2 - right_pos
							changed = true
						}
					}

					if left_pos, left_ok := known^[left]; left_ok {
						if !(right in known^) {
							known^[right] = mid_pos * 2 - left_pos
							changed = true
						}
					}
				}
			} else if strings.contains(ins, "from") {
				from, d := parse_from(ins, alloc)

				// Forward: output = source + offset.
				if from_pos, from_ok := known^[from]; from_ok {
					if !(name in known^) {
						known^[name] = from_pos + d
						changed = true
					}
				}

				// Reverse: source = output - offset.
				if output_pos, output_ok := known^[name]; output_ok {
					if !(from in known^) {
						known^[from] = output_pos - d
						changed = true
					}
				}
			} else {
				fmt.eprintln("Unknown instruction:", ins)
			}
		}
	}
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

parse_from :: proc(s: string, alloc: mem.Allocator) -> (string, Pos) {
	// 12,-24 from BBB
	//    0    1    2
	parts := strings.split(s, " ", allocator = alloc)
	return parts[2], parse_pos(parts[0], alloc)
}
