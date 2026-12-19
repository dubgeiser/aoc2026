package main

import "core:fmt"
import "core:mem"
import vmem "core:mem/virtual"
import "core:slice"
import "core:strings"

import "aoc/input"

@(private = "file")
Op :: enum {
	Add,
	Sub,
}

@(private = "file")
Condition :: enum {
	None,
	Less,
	Greater,
}

@(private = "file")
Instruction :: struct {
	op:        Op,
	value:     int,
	condition: Condition,
	limit:     int,
}

@(private = "file")
Range :: struct {
	lo, hi: int,
}

main :: proc() {
	lines, arena := input.read_string()
	defer vmem.arena_destroy(&arena)
	alloc := vmem.arena_allocator(&arena)

	// We need to keep the instructions for part 2
	// usage of iterator will exhaust `lines`.
	instructions := make([dynamic]Instruction, allocator = alloc)

	acc := 2026
	for l in strings.split_lines_iterator(&lines) {
		append(&instructions, parse_line(l, alloc)) // store for part 2
		n := input.parse_ints(l, alloc)

		// %d - acc exists, but %d + acc does not
		// acc + %d exists, but acc - %d does not
		if strings.starts_with(l, "acc = acc +") {
			// acc = acc + %d[ if acc </> %d]
			if len(n) == 1 {
				// acc = acc + %d
				acc += n[0]
			} else {
				// acc = acc + %d if acc </> %d
				if strings.contains(l, "<") {
					if acc < n[1] do acc += n[0]
				} else {
					if acc > n[1] do acc += n[0]
				}
			}
		} else {
			// acc = %d - acc[ if acc </> %d]
			if len(n) == 1 {
				// acc = %d - acc
				acc = n[0] - acc
			} else {
				// acc = %d - acc if acc </> %d
				if strings.contains(l, "<") {
					if acc < n[1] do acc = n[0] - acc
				} else {
					if acc > n[1] do acc = n[0] - acc
				}
			}
		}
	}

	fmt.println(acc)

	// --[ Part 2
	//
	// Go backwards through the lines:
	//
	// Puzzle input:
	// acc = acc + 303               -> acc = 2026-303    = 1723
	// acc = 3739 - acc	             -> acc = 3739 - 1723 = 2016
	// acc = acc + -443	             -> acc = 2016 + 443  = **2459**
	// acc = 4919 - acc if acc > **2459**   <--- Does not seem to be a coincidence?
	//     So, if acc > 2459, it must be 2460 (because 4919 - 2460 = 2459)
	//     Meaning that acc can be either 2459 or 2460
	//     Observation: 4919 = 2*2459 + 1
	//
	// Sample data
	// acc = acc + -359
	// 2026 = acc -359 <=> 2026+359 = acc
	// <=> acc = **2385**
	// acc = 4769 - acc if acc < **2385**   <--- Not a coincidence
	//     So, if acc < 2385, it must be 2384 (because 4769 - 2384 = 2385)
	//     Meaning that acc can be eihter 2384 or 2385
	//     Observation: 4769 = 2*2385 - 1
	//     Going by the if acc > ... we need to do +1 we can assume the
	//     less/greater than sign determines which one it is.
	//     Which means to determine which 2 solutions hit the target, we need
	//     to take the number of the if branch branch and the number +/- 1
	//     depending on the >/< sign respectively.
	//     In this case we know now know that 2384 and 2385 point to the same result.
	//     This becomes a range that we need to track.
	//     There's a limited amount of operations, and can probably be written with ranges:
	//       - acc = acc +/- %d  -> shift the range by %d
	//       - acc = %d - acc    -> reverse range
	//       - ...if acc </> %d  -> split range into smaller ranges
	//
	// Sooooooo,
	// basically, we don't calculate all possible values, but all possible ranges of values.
	// We backtrack ranges, starting with {2026,2026}
	// Each instruction we process, we merge adjacent and overlapping ranges,
	// so we don't count values multiple times.
	// At the end, we go through all the ranges and count...

	// fmt.println(inverse(Range{2026, 2026}, Instruction{op = .Add, value = -359}))
	// fmt.println(inverse(Range{2384, 2385}, Instruction{op = .Add, value = -359}))
	// ranges := make([dynamic]Range, allocator = alloc)
	// append(&ranges, {2026, 2026})
	// append(&ranges, {2384, 2385})
	// append(&ranges, {2025, 2389})
	// fmt.println(ranges)
	// merge_ranges(&ranges)
	// fmt.println(ranges)

	ranges := make([dynamic]Range, allocator = alloc)
	next := make([dynamic]Range, allocator = alloc)
	append(&ranges, {2026, 2026})
	for i := len(instructions) - 1; i >= 0; i -= 1 {
		ins := instructions[i]
		clear(&next)
		for r in ranges {
			// Instruction was skipped, condition not met
			unchanged, unchanged_ok := restrict(r, ins, false)
			if unchanged_ok do append(&next, unchanged)

			// Condition met
			undone := inverse(r, ins)
			changed, changed_ok := restrict(undone, ins, true)
			if changed_ok do append(&next, changed)
		}
		merge_ranges(&next)
		ranges, next = next, ranges
	}
	count := 0
	for r in ranges {
		count += r.hi - r.lo + 1
	}
	fmt.println(count)
}

parse_line :: proc(line: string, alloc: mem.Allocator) -> Instruction {
	n := input.parse_ints(line, alloc)
	ins := Instruction{}
	if strings.starts_with(line, "acc = acc +") do ins.op = .Add
	else do ins.op = .Sub
	ins.value = int(n[0])
	if len(n) > 1 {
		ins.limit = int(n[1])
		if strings.contains(line, "<") do ins.condition = .Less
		else do ins.condition = .Greater
	}
	return ins
}

inverse :: proc(r: Range, ins: Instruction) -> Range {
	switch ins.op {
	case .Add:
		return {lo = r.lo - ins.value, hi = r.hi - ins.value}
	case .Sub:
		return {lo = ins.value - r.hi, hi = ins.value - r.lo}
	}
	return {}
}

// Restrict range by an instruction where the condition `cond` is met or not.
restrict :: proc(r: Range, ins: Instruction, cond: bool) -> (Range, bool) {
	lo, hi := r.lo, r.hi
	switch ins.condition {
	case .None:
		if !cond do return {}, false
	case .Less:
		if cond do hi = min(hi, ins.limit - 1)
		else do lo = max(lo, ins.limit)
	case .Greater:
		if cond do lo = max(lo, ins.limit + 1)
		else do hi = min(hi, ins.limit)
	}
	if lo > hi do return {}, false
	return Range{lo, hi}, true
}

merge_ranges :: proc(ranges: ^[dynamic]Range) {
	slice.sort_by(ranges[:], proc(a, b: Range) -> bool {return a.lo < b.lo})
	length := 0
	for r in ranges^ {
		if length > 0 && r.lo <= ranges[length - 1].hi + 1 do ranges[length - 1].hi = max(ranges[length - 1].hi, r.hi)
		else {
			ranges[length] = r
			length += 1
		}
	}
	resize(ranges, length)
}
