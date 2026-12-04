#ifndef MINHEAP_H 
#define MINHEAP_H

#include <vector> 
#include "node/node.hpp"

class MinHeap{

	public: 
		/*
		 * I'm not explaining this go and google it 
		 */
		MinHeap(); 
		void insert(std::unique_ptr<Node> node); 
		std::unique_ptr<Node> pop(); 
		int size(); 
	private:
		std::vector<std::unique_ptr<Node>> current_list; 
		int current_size; 
}; 

#endif