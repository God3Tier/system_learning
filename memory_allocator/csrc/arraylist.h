#ifndef ARRAYLIST_H
#define ARRAYLIST_H

const int MULTIPLIER = 2;

typedef struct ArrayList
{
	void* start;
	int capacity; 
	int current_size;
	int elem_size; 
} ArrayList; 


ArrayList* initialise(int size_of_value); 
void push_back(ArrayList* self, void* value);
void* get(ArrayList* self, int index);
void* set(ArrayList* self, int index, void* value);
int size(ArrayList* self); 
void destroy(ArrayList* self); 


#endif 