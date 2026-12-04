#ifndef BITWRITER_H
#define BITWRITER_H

#include <vector> 

class BitWriter{
	public: 
		BitWriter(); 
		/*
		 * This function takes a set of bits stored in a byte data structure and 
		 * the byte length of that particular bit 
		 */
		void write_bits(uint8_t bit, int len);
		/*
		 * Writes the current byte into the list of bytes present. It will 
		 * also pad the remainding bits to the back of the byte that stores 
		 * the last bit 
		 * 
		 * To keep with C++ confusing method names, This function also returns 
		 * the bit size of the byte it just flushed 
		 */
		int flush(); 
		/*
		 * This function returns the amount of bytes being stored in the datastructure
		 */
		const std::vector<uint8_t> bytes(); 

	private: 
		u_int8_t curr_bit; 
		int curr_size; 
		std::vector<uint8_t> bitset; 
}; 


#endif