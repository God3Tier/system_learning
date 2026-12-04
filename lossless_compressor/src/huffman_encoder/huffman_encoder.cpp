#include "huffman_encoder.hpp" 
#include "heap_min/min_heap.hpp"
#include "node/node.hpp"
#include "bitwriter/bit_writer.hpp"

#include <string>
#include <unordered_map> 
#include <memory>
#include <string_view>
#include <cassert> 
#include <ranges>
#include <print> 


constexpr std::string_view delimiter = "\n\n";
constexpr std::string_view delimiter_second = "::";
/*
 * This function is to convert a tree into a map of the length and the correct bit representation
 * to be stored into the encoded file path 
 */
void deconstruct_tree(std::unique_ptr<Node> node, uint8_t current_prefix, int len, 
	std::unordered_map<char, uint8_t>& code_store, std::unordered_map<char, int>& len_store) 
{	
	if (node->left_node == nullptr && node->right_node == nullptr) {
		// std::println("PRINTER: CURRENT NODE {}, {}", node->character, node->freq); 
		code_store[node->character] = current_prefix; 
		len_store[node->character] = len; 
		return; 
	}
	deconstruct_tree(std::move(node->left_node),( current_prefix << 1) | 0, len + 1, code_store, len_store); 
	deconstruct_tree(std::move(node->right_node),( current_prefix << 1) | 1, len + 1, code_store, len_store); 
}

/*
 * This functions shifts the bits such that the entire thing is alligned from index 0, 0th bit for the 
 * next operation to be performed 
 * 
 * TODO: Try to find a way that doesnt require this odd method to retrieve the data 
 */
void move_offset(std::vector<uint8_t>& byte_list, int bit_offset) {
	// std::println("OLD BYTE LIST: {}", byte_list); 
	for (int i = 0; i < byte_list.size() - 1; i++) {
		byte_list[i] = byte_list[i] << bit_offset | byte_list[i + 1] >> (8 - bit_offset);
	}
	byte_list[byte_list.size() - 1] = byte_list[byte_list.size() - 1] << bit_offset; 
	// std::println("NEW BYTE LIST: {}", byte_list); 
}


std::string Tree::generate_compressed_text(std::string_view original_message) {
	std::string result;
	result.reserve(original_message.size());

	std::unordered_map<char, int> store; 

	for (char c : original_message) {
		store[c] = store[c] + 1;
	}

	MinHeap mh; 

	for (auto m : store) {
		mh.insert(std::unique_ptr<Node>(new Node(m.first, m.second))); 
	}

	while (mh.size() != 1) {
		// std::println("PRINTER: Minheap size {}", mh.size()); 
		auto left = mh.pop(); 
		// std::println("PRINTER: NodePopped {} {}", left->character, left->freq); 
		auto right = mh.pop(); 
		// std::println("PRINTER: NodePopped {} {}", right->character, right->freq); 
		// std::println("PRINTER: Minheap size {}", mh.size()); 

		auto interim = std::unique_ptr<Node>(new Node(left->freq + right->freq));
		// std::println("Able to create new unique node");
	 	interim->add_left_node(std::move(left)); 
		// std::println("Able to move node left");
	 	interim->add_right_node(std::move(right)); 
		// std::println("Able to move node right");
		mh.insert(std::move(interim)); 

	}
	std::unique_ptr<Node> head = mh.pop(); 
	assert(mh.size() == 0); 

	// Deconstruct the tree
	std::unordered_map<char, uint8_t> code_store; 
	std::unordered_map<char, int> len_store; 

	deconstruct_tree(std::move(head), 0, 0, code_store, len_store);
	std::println("PRINTER: CODE_STORE: {}", code_store); 
	std::println("PRINTER: LEN_STORE: {}", len_store); 
	
	// Store the tree to be decoded as charlenbytes
	for (auto m : code_store) {
		result += "\"";
		result += m.first;
		result += "\"";
		result += "::"; 
		result += std::to_string(len_store[m.first]) + "::";
		result += "\"";
		result += m.second; 
		result += "\"";
		result += "::"; 
 	}
  	
  	result += "\n\n"; 
	// construct_message the message 
	
	BitWriter br; 

	for (char c : original_message) {
		br.write_bits(code_store[c], len_store[c]); 
	}

	// std::println("PRINTER: Bitwriter {}", br.bytes());
	
	int size = br.flush();
	int total_size = size + 8 * (br.bytes().size() - 1);
	result += std::to_string(total_size); 
	result += "\n\n";

	for (uint8_t byte : br.bytes()) {
		result += static_cast<char>(byte);
	}
	
	result.shrink_to_fit(); 
	// std::println("PRINTER: FINISHED SERIALIZATION\n{}", result);
	return result; 
}

std::string Tree::display_message(std::string_view compressed_text) {
	std::vector<std::string> parts;
    for (auto part : std::views::split(compressed_text, delimiter)) {
        parts.emplace_back(part.begin(), part.end());
    } 

    std::println("PARTS: {}", parts); 

    std::unordered_map<char, uint8_t> code_store; 
	std::unordered_map<char, int> len_store; 

	std::vector<std::string> encoding_key; 

	for (auto part : std::views::split(parts[0], delimiter_second)) {
		encoding_key.emplace_back(part.begin(), part.end()); 
	}

	std::println("ENCODING_KEY\n {}", encoding_key);
	
	for (int i = 0; i + 3 < encoding_key.size(); i += 3) {
		std::println("\"{}\":\"{}\":{}", (int)encoding_key[i][1], encoding_key[i + 1], static_cast<uint8_t>(encoding_key[i + 2][1])); 
		len_store[encoding_key[i][1]] = stoi(encoding_key[i + 1]); 
		code_store[encoding_key[i][1]] = encoding_key[i + 2][1]; 
	}

	std::println("STATE: CODE_STORE: {}, LEN_STORE: {}", code_store, len_store);
	// std::println("{}", parts[1]); 
	int len = std::stoi(parts[1]); 

	std::string result;
	result.reserve(len); 

	std::vector<uint8_t> compressed_code (parts[2].begin(), parts[2].end());
	std::println("COMPRESSED_CODE: {}", compressed_code); 
	int total_moved = 0; 
	int offset = 1;
	while (total_moved < len) {

		// TODO: Check for value size of current offset to see if that particular 
		// entry is valid. I might change to custome implemented bucket indexing 
		// so i dont iterate through all (thorugh that is probably acceptable) 
			
		int8_t byte_comparison = compressed_code[0] >> (8 - offset);
		for (auto m : len_store) {
			if (m.second != offset) {
				continue; 
			}

			if ((byte_comparison ^ code_store[m.first]) != 0) {
				continue; 
			}
			result += m.first; 

			move_offset(compressed_code, offset); 
			total_moved += offset; 
			offset = 0; 
		}
		offset += 1;
	}
	// result += "\0"; 
	std::println("FINAL RESULT : {}", result); 
;	return result; 
}
