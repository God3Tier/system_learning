#include "bit_writer.hpp"

const std::vector<uint8_t> BitWriter::bytes() {
	return bitset; 
}

int BitWriter::flush() {
	int res = curr_size; 
	curr_bit = curr_bit << (8 - curr_size); 
	bitset.push_back(curr_bit);
	curr_bit = 0; 
	curr_size = 0; 
	return res; 
}

void BitWriter::write_bits(uint8_t byte, int len) {
	for (int i = 0; i < len; i++) {
		if (curr_size == 8) {
			flush(); 
		}
		// Write bit into buffer 
		uint8_t byte_processed = (byte >> (len - i - 1)) & 0b1; 
		// std::println("BIT TO BE PROCESSED {}", byte_processed);
		curr_bit = (curr_bit << 1) | byte_processed;
		// std::println("CURR BIT TO BE PROCESSED {}", curr_bit);
		curr_size++;
	}
}

BitWriter::BitWriter() {
	curr_size = 0;
	curr_bit = 0;
}

