#include <iostream> 
#include <fstream> 
#include <string.h>
#include <memory>
#include "huffman_encoder/huffman_encoder.hpp"
#include "heap_min/min_heap.hpp"
#include "node/node.hpp"


int main (int argc, char* argv[]) {
	if (argc < 1) {
		std::println("Not enough arguments"); 
		std::println("\"encode filename\" to encode a file");
		std::println("\"decode filename\" to decode a file");
		return 0; 
	}

	if (!strcmp(argv[1], "h")) {
		std::println("Huffman Encoder challenge");
		std::println("\"encode filename\" to encode a file");
		std::println("\"decode filename\" to decode a file");
	} else if (!strcmp(argv[1], "help")) {
		std::println("Huffman Encoder challenge");
		std::println("\"encode filename\" to encode a file");
		std::println("\"decode filename\" to decode a file");
	} else if (!strcmp(argv[1], "encode")) {
		if (argc < 3) {
			std::println("Please provide filename");
			return 0;
		}
		std::string file_name = argv[2]; 

		std::ifstream file(file_name);

		if (!file.is_open()) {
			std::println("Unable to find file"); 
			return 0; 
		}
		
		std::string text((std::istreambuf_iterator<char>(file)),
                      std::istreambuf_iterator<char>());

		Tree hf; 
		std::string compressed_text = hf.generate_compressed_text(text); 
     	file.close();

		
		std::ofstream compressed_file(file_name + ".nga");
		compressed_file << compressed_text; 
		compressed_file.close(); 
		
	} else if (!strcmp(argv[1], "decode")) {
		if (argc < 3) {
			std::println("Please provide filename");
			return 0;
		}
		std::string file_name = argv[2]; 

		std::ifstream file(file_name);

		if (!file.is_open()) {
			std::println("Unable to find file"); 
			return 0; 
		}
		
		std::string text((std::istreambuf_iterator<char>(file)),
                      std::istreambuf_iterator<char>());
		std::println("TEXT READ: {}", text); 

		Tree hf; 
		std::string decoded_text = hf.display_message(text); 
     	file.close();
      	std::println("{}", decoded_text); 
		
		std::ofstream compressed_file(file_name.replace(file_name.length() - 4, file_name.length(), ""));
		compressed_file << decoded_text; 
		compressed_file.close(); 
		
	} else {
		std::println("Unknown command");
		std::println("\"encode filename\" to encode a file");
		std::println("\"decode filename\" to decode a file");
	}
	
}