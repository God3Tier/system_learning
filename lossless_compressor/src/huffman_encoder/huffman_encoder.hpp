#ifndef TREE_H
#define TREE_H

#include <string_view> 

class Tree {
	public: 
		std::string display_message(std::string_view compressed_text);
		std::string generate_compressed_text(std::string_view original_message); 
}; 

#endif 