package input

import "core:os"
import "core:strings"

// Read lines from a given file name.
// If no file name was given, read from STDIN.
read_lines :: proc(fn := "") -> ([]string, os.Error) {
	f, err := file_or_stdin(fn)
	if err != nil do return {}, err
	defer if fn != "" do os.close(f)

	content, err_read := os.read_entire_file(f, context.allocator)
	if err_read != nil do return {}, err_read
	defer delete(content)

	lines, err_mem := strings.split_lines(strings.trim_space(string(content)))
	if err_mem != nil do return {}, err_mem

	for &line in lines do line = strings.clone(line)
	return lines, nil
}

// Read the contents of a file name as 1 string.
// If no file name was given, read from STDIN.
read_one_string :: proc(fn := "") -> (string, os.Error) {
	f, err := file_or_stdin(fn)
	if err != nil do return "", err
	defer if fn != "" do os.close(f)

	content, err_read := os.read_entire_file(f, context.allocator)
	if err_read != nil do return "", err_read
	defer delete(content)

	return strings.clone(strings.trim_space(string(content))), nil
}

// Return a file handle for a given file name, or STDIN if no name given.
@(private)
file_or_stdin :: proc(fn := "") -> (^os.File, os.Error) {
	if fn == "" do return os.stdin, nil
	f, err := os.open(fn)
	if err != nil do return nil, err
	return f, nil
}
