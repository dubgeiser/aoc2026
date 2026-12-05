package combinatory

import "core:mem"
// Generate all possible combinations of max k len out of the numbers {0..n}
// Example:
// ```
// l := generate_ordered_selections_without_repitition(3, 2)
// fmt.println(l)
// ```
// Will output
// ```
// [0]
// [1]
// [2]
// [0, 0]
// [0, 1]
// [0, 2]
// [1, 0]
// [1, 1]
// [1, 2]
// [2, 0]
// [2, 1]
// [2, 2]
// ```
all_combinations :: proc(n, k: int, alloc: mem.Allocator) -> [dynamic][dynamic]int {
	ensure(n >= 0 && k >= 0)
	results := make([dynamic][dynamic]int, allocator = alloc)
	current := make([]int, k)
	defer delete(current)

	for target_len in 1 ..= k {
		helper(n, target_len, 0, current, &results, alloc)
	}
	return results

	helper :: proc(
		n, target_len, depth: int,
		current: []int,
		results: ^[dynamic][dynamic]int,
		alloc: mem.Allocator,
	) {
		if depth == target_len {
			combination := make([dynamic]int, allocator = alloc)
			for i in 0 ..< target_len {
				append(&combination, current[i])
			}
			append(results, combination)
			return
		}

		for i in 0 ..< n {
			current[depth] = i
			helper(n, target_len, depth + 1, current, results, alloc)
		}
	}
}
