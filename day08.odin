package main

import "core:bytes"
import "core:fmt"
import vmem "core:mem/virtual"

main :: proc() {
	arena: vmem.Arena
	err_alloc := vmem.arena_init_growing(&arena)
	ensure(err_alloc == nil)
	alloc := vmem.arena_allocator(&arena)

	// Can't be arsed to parse
	pass_s := "cwnfmhvt"
	start := 1347 // 1 based
	length := 16
	pass := make([dynamic]u8, alloc)
	for i := 0; i < len(pass_s); i += 1 do append(&pass, pass_s[i])

	for i := 1; len(pass) < (start + length); i += 1 {
		suffix := bytes.reverse(bytes.clone(pass[i - 1:2 * i - 1]))
		for c in suffix do append(&pass, c)
	}

	fmt.println(string(pass[start-1:start+length-1]))
}
