#include "min_heap.hpp"


void MinHeap::insert(std::unique_ptr<Node> node) {
	current_list.push_back(std::move(node));
	current_size += 1;

	int indx = current_size - 1;

	while (indx > 0 && current_list[(indx - 1) / 2]->freq > current_list[indx]->freq) {
		auto n = std::move(current_list[indx]);
		current_list[indx] = std::move(current_list[(indx - 1) / 2]); 
		current_list[(indx - 1) / 2] = std::move(n); 
		indx = (indx - 1) / 2; 
	} 
}

std::unique_ptr<Node> MinHeap::pop() {
	std::unique_ptr<Node> res = std::move(current_list[0]);
	current_list[0] = std::move(current_list[current_size - 1]);
	current_list.pop_back();
	current_size--;
	int indx = 0; 

	// Check if the left most is valid 
	while (true) {
		int left = 2 * indx + 1; 
		int right = 2 * indx + 2;
		int smallest = indx; 

		if (left < current_size && current_list[smallest]->freq > current_list[left]->freq) {
			smallest = left; 
		}

		if (right < current_size && current_list[smallest]->freq > current_list[right]->freq) {
			smallest = right; 
		} 

		if (smallest != indx) {
			auto n = std::move(current_list[indx]);
			current_list[indx] = std::move(current_list[smallest]); 
			current_list[smallest] = std::move(n); 
			indx = smallest;
		} else {
			break;
		}
		
	}
	
	return res;
}

int  MinHeap::size() {
	return current_size; 
}

MinHeap::MinHeap() {
	current_size = 0;
}