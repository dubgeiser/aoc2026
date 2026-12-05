package input

import "core:strings"
import vmem "core:mem/virtual"
import "core:os"

// Read a file in memory.
// Performs a raw read, no trimming or other alterations on the file content.
read :: proc(fn := "") -> ([]u8, vmem.Arena) {
	arena: vmem.Arena
	err_alloc := vmem.arena_init_growing(&arena)
	ensure(err_alloc == nil)
	arena_alloc := vmem.arena_allocator(&arena)

	f := file_or_stdin(fn)
	defer if fn != "" do os.close(f)

	content, err_read := os.read_entire_file(f, arena_alloc)
	ensure(err_read == nil)
	return content, arena
}

// Read a file into a string.
// Removes leading and trailing whitespace.
read_string :: proc(fn := "") -> (string, vmem.Arena) {
	content, arena := read(fn)
	return strings.trim_space(string(content)), arena
}

// Return a file handle for a given file name, or STDIN if no name given.
@(private)
file_or_stdin :: proc(fn := "") -> ^os.File {
	if fn == "" do return os.stdin
	f, err := os.open(fn)
	ensure(err == nil)
	return f
}
