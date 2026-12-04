#ifndef NODE_H
#define NODE_H

#include <memory>
#include <format>

class Node { 
	public: 
		Node(char c, int freq); 
		Node(int m_freq); 
		void add_right_node(std::unique_ptr<Node> node); 
		void add_left_node(std::unique_ptr<Node> node);
		
		char character; 
		int freq;
		std::unique_ptr<Node> left_node; 
		std::unique_ptr<Node> right_node; 
}; 

#endif