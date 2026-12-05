package main

import "core:container/queue"
import "core:fmt"
import vmem "core:mem/virtual"
import "core:slice"
import "core:strconv"
import "core:strings"

import comb "aoc/combinatory"
import "aoc/input"

@(private = "file")
Button :: struct {
	op:    Operation,
	num:   int,
	num_r: int,
}

@(private = "file")
Operation :: enum {
	Add,
	Mul,
	Div,
	Oct,
	Bksp,
	Rep,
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
			btn.op = .Add
			btn.num = to_digit(sb[0])
		} else if sb[0] == '/' {
			btn.op = .Div
			btn.num = to_digit(sb[1])
		} else if sb[0] == '*' {
			btn.op = .Mul
			btn.num = to_digit(sb[1])
		} else if sb == "oct" {
			btn.op = .Oct
			btn.num = 0
		} else if sb == "bksp" {
			btn.op = .Bksp
			btn.num = 0
		} else if strings.contains(sb, "->") {
			btn.op = .Rep
			ns := strings.split(sb, "->", allocator = arena_alloc)
			btn.num = to_digit(ns[0][0])
			btn.num_r = to_digit(ns[1][0])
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
			display = button_press(buttons[i], display)
		}
		if !slice.contains(unique_results[:], display) do append(&unique_results, display)
	}

	sum := 0
	for n in unique_results do sum += n
	fmt.println(sum)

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
			result := button_press(b, display)
			if result <= 9999 && !slice.contains(unique_results[:], result) do queue.enqueue(&q, result)
		}
	}

	sum = 0
	for n in unique_results do sum += n
	fmt.println(sum)
}

@(private = "file")
to_digit :: proc(s: u8) -> int {
	return int(s) - int('0')
}

@(private = "file")
button_press :: proc(btn: Button, display: int) -> int {
	if display == 0 {
		if btn.op == .Mul || btn.op == .Div || btn.op == .Oct || btn.op == .Bksp do return 0
		if btn.op == .Add do return btn.num
	}

	switch (btn.op) {
	case .Add:
		return display * 10 + btn.num
	case .Mul:
		return display * btn.num
	case .Div:
		return display / btn.num
	case .Oct:
		octal_s := fmt.aprintf("%o", display)
		defer delete(octal_s)
		return strconv.parse_int(octal_s, 10) or_else -1
	case .Bksp:
		return display / 10
	case .Rep:
		display_s := fmt.aprintf("%d", display)
		defer delete(display_s)
		source := fmt.aprintf("%d", btn.num)
		defer delete(source)
		replacement := fmt.aprintf("%d", btn.num_r)
		defer delete(replacement)

		display_s, _ = strings.replace_all(display_s, source, replacement)
		return strconv.parse_int(display_s) or_else -1
	}
	return -1
}
