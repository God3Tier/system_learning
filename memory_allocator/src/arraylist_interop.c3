module memory_allocator; 

struct ArrayList 
{
	void* start; 
	int capacity;
	int current_size; 
}


extern fn ArrayList* initialise(CInt size_of_value); 
extern fn void push_back(ArrayList* self, void* value); 
extern fn void* get(ArrayList* self, CInt index); 
extern fn void* set(ArrayList* self, int index, void* value); 
extern fn int size(ArrayList* self); 
extern fn void destroy(ArrayList* self); 