#include "arraylist.h"
#include <stdio.h>
#include <stdint.h>
#include <string.h>

extern void* my_malloc(uint32_t size); 
extern void my_free(void* ptr); 
extern void* my_realloc(void* ptr, uint32_t size); 


static inline char* slot(ArrayList* self, size_t index)
{
    return (char*)self->start + index * self->elem_size;
}

ArrayList* initialise(int size_of_value) 
{
	ArrayList* res = my_malloc(sizeof(ArrayList) * 1); 
	if (res == NULL) {
		printf("FAILED TO START ARRAYLIST"); 
		return NULL; 
	}
	res -> start = my_malloc(1 * size_of_value); 
	res->capacity = 1;
	res->current_size = 0;
	res->elem_size = size_of_value; 
	return res; 
}

// Using void to allow for 
void push_back(ArrayList* self, void* value)
{
	if (self->current_size >= self->capacity) 
	{
		void *new_start  = my_realloc(self->start, self->capacity * MULTIPLIER * self->elem_size);
		if (new_start == NULL) 
		{
			printf("UNABLE TO INCREASE SIZE\n"); 
			return;
		}
		self->start = new_start; 
		self->capacity = self->capacity * MULTIPLIER; 
	}

	memcpy(slot(self, self->current_size), value, self->elem_size);
	self->current_size += 1; 
	// printf("PUSH BACK SUCCESSFUL\n"); 
}


void* get(ArrayList* self, int index) 
{
	if (index >= self->capacity) 
	{
		return NULL; 
	}

	if (index >= self->current_size) {
	    return NULL;
	}
    return (char*)self->start + index * self->elem_size; 
}

void* set(ArrayList* self, int index, void* value)
{
	if (index >= self->capacity) 
	{
		return NULL; 
	}

	memcpy(slot(self, index), value, self->elem_size);
	if (index >= self->current_size) {
	    return NULL;
	}
	
    return (char*)self->start + index * self->elem_size; 
}

int size(ArrayList* self) 
{
	return self->capacity; 
}

void destroy(ArrayList* self)
{
    my_free(self->start); 
	my_free(self); 
}