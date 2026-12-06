package input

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

// Return a file handle for a given file name, or STDIN if no name given.
@(private)
file_or_stdin :: proc(fn := "") -> ^os.File {
	if fn == "" do return os.stdin
	f, err := os.open(fn)
	ensure(err == nil)
	return f
}
