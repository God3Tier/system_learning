#include "node.hpp"

void Node::add_right_node(std::unique_ptr<Node> node) {
	right_node = std::move(node); 
}

void Node::add_left_node(std::unique_ptr<Node> node) {
	left_node = std::move(node);
}

Node::Node(char c, int freq) {
	this->freq = freq; 
	this->character = c; 
}
Node::Node(int freq) {
	this->freq = freq; 
}