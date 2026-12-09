package input

import "core:bytes"
import "core:mem"
import vmem "core:mem/virtual"
import "core:os"
import "core:strings"

// Read a file in memory.
// Leading- and trailing whitspace are trimmed, unless `trim = false`.
read :: proc(fn := "", trim := true) -> ([]u8, vmem.Arena) {
	arena: vmem.Arena
	err_alloc := vmem.arena_init_growing(&arena)
	ensure(err_alloc == nil)
	arena_alloc := vmem.arena_allocator(&arena)

	f := file_or_stdin(fn)
	defer if fn != "" do os.close(f)

	content, err_read := os.read_entire_file(f, arena_alloc)
	ensure(err_read == nil)
	if !trim do return content, arena

	start, end := 0, len(content)
	for start < end && strings.is_ascii_space(rune(content[start])) do start += 1
	for start < end && strings.is_ascii_space(rune(content[end - 1])) do end -= 1
	return content[start:end], arena
}

// Read a file into a string.
// Removes leading and trailing whitespace.
read_string :: proc(fn := "") -> (string, vmem.Arena) {
	content, arena := read(fn, trim = true)
	return string(content), arena
}

// Read the input as a rectangular grid of bytes
read_grid :: proc(fn := "") -> ([][]u8, vmem.Arena) {
	content, arena := read(fn, trim = true)
	return bytes.split(content, []u8{'\n'}, allocator = vmem.arena_allocator(&arena)), arena
}

// Parse a given string and return all the ints found.
// Use the passed memory allocator to create the list of integers.
parse_ints :: proc(s: string, alloc: mem.Allocator) -> [dynamic]int {
	ints := make([dynamic]int, allocator = alloc)
	i := 0
	for i < len(s) {
		is_digit := s[i] >= '0' && s[i] <= '9'
		is_minus := s[i] == '-'
		if is_minus && i + 1 < len(s) do is_digit = s[i + 1] >= '0' && s[i + 1] <= '9'
		if is_minus do i += 1

		if !is_digit {
			i += 1
			continue
		}

		n := 0
		for ; i < len(s) && s[i] >= '0' && s[i] <= '9'; i += 1 do n = n * 10 + int(s[i] - '0')
		if is_minus do n = -n
		append(&ints, n)
	}
	return ints
}

// Return a file handle for a given file name, or STDIN if no name given.
@(private)
file_or_stdin :: proc(fn := "") -> ^os.File {
	if fn == "" do return os.stdin
	f, err := os.open(fn)
	ensure(err == nil)
	return f
}
