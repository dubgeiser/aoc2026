package main

import "core:bytes"
import "core:fmt"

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
	pass, start, length := input()
	defer delete(pass)

	// Since we're going to need the original one again in part 2...
	orig := bytes.clone(pass[:])
	defer delete(orig)

	for i := 1; len(pass) < (start + length); i += 1 {
		suffix := bytes.reverse(bytes.clone(pass[i - 1:2 * i - 1]))
		for c in suffix do append(&pass, c)
	}

	fmt.println(string(pass[start - 1:start + length - 1]))

	// Part 2...
	//
	// ... will not be solved by doing the same with start += 100000000000000
	// Running an empty loop for so many iterations already takes _ages_.
	//
	// We'll probably need to determine what the char at a certain position
	// will be through some mathematical equation:
	//
	// char_at :: proc(i: int) -> u8 { ??? }
	//
	// Is there an easy to spot relation between an arbitrary index and the
	// index in the original base string?
	//
	// abcdeacbedccaedebcaecdebcaaccdebc
	// 012345678911111111112222222222333
	//           01234567890123456789012
	//
	// i: 0 -> a -> 0
	// i: 1 -> b -> 1
	// i: 2 -> c -> 2
	// i: 3 -> d -> 3
	// i: 4 -> e -> 4
	// i: 5 -> a -> 0
	// i: 6 -> c -> 2
	// i: 7 -> b -> 1
	// ...
	// I've written this out for about 30 steps and could not immediately see a
	// relation between the steps and the index in the original string.
	//
	// What do we know about the growing of the original string?
	// Can we reverse the function of part 1 somehow?
	// The original string grows with each _step_, so starting with "abcde" and
	// `i` steps:
	// i: 1 -> pass[0:1] = "a"     reversed: "a"     -> "abcdea"
	// i: 2 -> pass[1:3] = "bc"    reversed: "cb"    -> "abcdeacb"
	// i: 3 -> pass[2:5] = "cde"   reversed: "edc"   -> "abcdeacbedc"
	// i: 4 -> pass[3:7] = "deac"  reversed: "caed"  -> "abcdeacbedccaed"
	// i: 5 -> pass[4:9] = "eacbe" reversed: "ebcae" -> "abcdeacbedccaedebcae"
	// ...
	//
	// Each step `i` appends `i` bytes to the existing string-so-far...
	// So after steps 1 through i: 1+2+3+...+i total is added.
	//
	// (Note to self, this is the moment I saw some droplet of hope)
	//
	// Which reminds me of that Gauss story (I think?) where he had to add the
	// numbers 1 through 100 and instantly came with the solution of 5050 by
	// doing (1+100)*50
	//
	// So after i steps, we can say that the length of the generated password
	// string is (L is the length of the original source string):
	//     L + (1+i) * (i/2)
	// <=> L + (i+i^2)/2
	// <=> L + (i*(i+1))/2
	//
	// When generating the initial long string, each step takes slice:
	//     `pass[i-1:2*i - 1]`, indiced: `i-1` through `2i - 2`
	// to reverse and append, since i-1 and 2*i-1 are existing indices, this
	// means only already known bytes are read, each byte that is set depends
	// on earlier bytes, so we should be able to find a character at any
	// position in the string, without actually having to generate that string.
	//
	// Take step `3`:
	// state before step 3 ('i = 2`):
	//    len(pass) = len(orig) + (2*(2+1))/2 = 5 + 3 = 8
	// Then step 3 adds 3 bytes at pos, 8, 9, 10, for a total length of 11
	// The block that was added is pass[8:11]
	//    (5 + (3*(3+1))/2 = 11)
	//
	// Given any step `i`, we can define its block by
	// pass[len(orig) + ((i-1)*(i-1+1))/2 : len(orig)+(i*(i+1))/2]
	// or `pass[L + i(i-1)/2 , L + i(i+1)/2]`
	//
	// Soooooo, to check which characters we have at a given index, we need to
	// find the block that contains that index, check its offset to the left of
	// the block and track that back to the original string!!!
	// Tracking back is then reversing the bytes of that block, which is
	// indices[2i-2..i-1], and subtracting(?) the offset!!!
	//
	// index := 10
	// curr := index
	// L := len(orig)
	// for curr >= L {
	//     i := step_whose_block_contains(curr) (start at 1 and increment until curr < end of the block
	//     start_of_block := L + i(i-1)/2
	//     offset := curr - start_of_block
	//
	//     Step i copies the slice pass[i-1:2i-1], covering indices
	//     [i-1..2i-2], and the reverses it, flipping the order.
	//     First byte written is the last byte of the source (at index 2i-2).
	//     Each following byte moves 1 step back toward the start of the
	//     original string. So `offset` holds the source byte at (2i - 2) - offset
	// }
	// This will produce...
	// curr := 10
	// for curr >= L
	//     step = 1 -> L + 1*(1+1)/2 = 6
	//     step = 2 -> L + 2*(2+1)/2 = 8
	//     step = 3 -> L + 3*(3+1)/2 = 11 <--- we've passed 10, so step 3 is the step that has the block containing 10
	//     start:= L + 3*(3-1)/2 = 8
	//     offset := 10 - 8 = 2
	//     curr = 2*3 -2 - offset = 6-2-2 = 2
	// pass[2] -> 'c'
	//
	// Which is confirmed by looking at the expanded example string.

	clear(&pass)
	start += 100000000000000
	for i in start - 1 ..< start + length - 1 do append(&pass, char_at(i, orig[:]))
	fmt.println(string(pass[:]))
}

char_at :: proc(index: int, orig: []u8) -> u8 {
	curr := index
	L := len(orig)
	for curr >= L {
		// Find the step whose block contains `curr`
		// Start at 1 and increment until the end of the block passes 'curr'
		step := 1
		for L + step * (step + 1) / 2 <= curr do step += 1

		start := L + step * (step - 1) / 2
		offset := curr - start
		curr = 2 * step - 2 - offset
	}
	return orig[curr]
}
