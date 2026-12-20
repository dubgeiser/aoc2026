package main

import "core:bytes"
import "core:fmt"
import vmem "core:mem/virtual"

// Can't be arsed to parse
// Return pass, start, len
// start is 1 based
input :: proc() -> ([dynamic]u8, int, int) {return mkbytes("cwnfmhvt"), 1347, 16}
sample :: proc() -> ([dynamic]u8, int, int) {return mkbytes("abcde"), 60, 8}
mkbytes :: proc(s: string) -> [dynamic]u8 {
	b := make([dynamic]u8)
	append(&b, ..transmute([]u8)s)
	return b
}

main :: proc() {
	arena: vmem.Arena
	err_alloc := vmem.arena_init_growing(&arena)
	ensure(err_alloc == nil)
	alloc := vmem.arena_allocator(&arena)

	pass, start, length := input()

	for i := 1; len(pass) < (start + length); i += 1 {
		suffix := bytes.reverse(bytes.clone(pass[i - 1:2 * i - 1]))
		for c in suffix do append(&pass, c)
	}

	fmt.println(string(pass[start - 1:start + length - 1]))

	// Part 2 will not be solved by doing the same with start += 100000000000000
	// We'll probably need to determine what the char at a certain position
	// will be through some mathematical equation.
	delete(pass)
	pass, start, length = sample()
	start += 100000000000000
	defer delete(pass)
}
