package main

import "core:container/queue"
import "core:fmt"
import "core:math"
import vmem "core:mem/virtual"
import "core:slice"
import "core:strconv"
import "core:strings"

import comb "aoc/combinatory"
import "aoc/input"

@(private = "file")
Button :: struct {
	num:   int,
	num_r: int,
	press: proc(self: Button, display: int) -> int,
}

main :: proc() {
	content, arena := input.read_string()
	defer vmem.arena_destroy(&arena)
	arena_alloc := vmem.arena_allocator(&arena)

	buttons := make([dynamic]Button, allocator = arena_alloc)
	for s in strings.split_iterator(&content, " ") {
		btn := Button{}
		sb := s[1:len(s) - 1]
		if len(sb) == 1 {
			// Add
			btn.num = to_digit(sb[0])
			btn.press = proc(b: Button, display: int) -> int {
				return display * 10 + b.num
			}
		} else if sb[0] == '/' {
			// Div
			btn.num = to_digit(sb[1])
			btn.press = proc(b: Button, display: int) -> int {
				return display / b.num
			}
		} else if sb[0] == '*' {
			// Mul
			btn.num = to_digit(sb[1])
			btn.press = proc(b: Button, display: int) -> int {
				return display * b.num
			}
		} else if sb == "oct" {
			// Oct
			btn.num = 0
			btn.press = proc(b: Button, display: int) -> int {
				s := fmt.aprintf("%o", display)
				defer delete(s)
				return strconv.parse_int(s, 10) or_else -1
			}
		} else if sb == "bksp" {
			// Bksp
			btn.num = 0
			btn.press = proc(b: Button, display: int) -> int {
				return display / 10
			}
		} else if strings.contains(sb, "->") {
			// Replace
			ns := strings.split(sb, "->", allocator = arena_alloc)
			btn.num = to_digit(ns[0][0])
			btn.num_r = to_digit(ns[1][0])
			btn.press = proc(b: Button, display: int) -> int {
				s := fmt.aprintf("%d", display)
				defer delete(s)
				source := fmt.aprintf("%d", b.num)
				defer delete(source)
				replacement := fmt.aprintf("%d", b.num_r)
				defer delete(replacement)
				s, _ = strings.replace_all(s, source, replacement)
				return strconv.parse_int(s) or_else -1
			}
		} else {
			fmt.eprintln("Unknown operation for button", sb)
		}
		append(&buttons, btn)
	}

	unique_results := make([dynamic]int, allocator = arena_alloc)
	combos := comb.all_combinations(len(buttons), 3, arena_alloc)
	for combo in combos {
		display := 0
		for i in combo {
			display = buttons[i].press(buttons[i], display)
		}
		if !slice.contains(unique_results[:], display) do append(&unique_results, display)
	}

	fmt.println(math.sum(unique_results[:]))

	// --[ Part 2
	// Of course, generating all possible button presses isn't going to cut it :)
	// BFS; start at 0, see which buttons (neighbours) generate a valid display, uncle := "Bob"?
	clear(&unique_results)
	q: queue.Queue(int)
	queue.init(&q, allocator = arena_alloc)
	queue.enqueue(&q, 0)
	for queue.len(q) > 0 {
		display := queue.dequeue(&q)
		if !slice.contains(unique_results[:], display) do append(&unique_results, display)
		for b in buttons {
			result := b.press(b, display)
			if result <= 9999 && !slice.contains(unique_results[:], result) do queue.enqueue(&q, result)
		}
	}

	fmt.println(math.sum(unique_results[:]))
}

@(private = "file")
to_digit :: proc(s: u8) -> int {
	return int(s) - int('0')
}
