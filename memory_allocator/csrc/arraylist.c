#include <stdint.h>
#include <string.h>

extern void* my_malloc(uint32_t size); 
extern void my_free(void* ptr); 
extern void* my_realloc(void* ptr, uint32_t size); 

const int MULTIPLIER = 2;

typedef struct ArrayList
{
	void* start;
	int capacity; 
	int current_size;
} ArrayList; 

ArrayList* initialise() 
{
	return (ArrayList*)my_malloc(sizeof(ArrayList)); 
}

// Using void to allow for 
void push_back(ArrayList* self, void* value, int size_of_value)
{
	if (self->current_size <= self->capacity) 
	{
		self->start = my_realloc(self->start, self->capacity * MULTIPLIER);
		self->capacity = self->capacity * MULTIPLIER; 
	}

	memcpy(&(self->start[self->capacity]), value, size_of_value); 
	self->capacity += 1; 
}


void* get(ArrayList* self, int index) 
{
	if (index >= self->capacity) 
	{
		return NULL; 
	}

	return &(self->start[index]); 
}

void* set(ArrayList* self, int index, void* value, int size_of_value)
{
	if (index >= self->capacity) 
	{
		return NULL; 
	}

	memcpy(&(self->start[index]), value, size_of_value); 
	return &(self->start[index]); 
}

int size(ArrayList* self) 
{
	return self->capacity; 
}