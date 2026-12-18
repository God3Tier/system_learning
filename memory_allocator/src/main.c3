module memory_allocator;
import allocator;
import std::io;

fn int main(String[] args)
{

	ArrayList* list = initialise(int::size);

	if (list == null) 
	{
		io::printn("FAILED TO INITIALISE ARRAYLIST");
		return 1; 
	}

	for (int i = 0; i < 5; i++)
	{
		push_back(list, (void*)(&i));
	}

	io::printn("AFTER INTIALISING 1 to 5");
	for (int i = 0; i < 5; i++)
	{
		io::printfn("Array value %d", *(int*)get(list, i));
	}

	int new_value = 69;

	set(list, 0, (void*)(&new_value));
	io::printn("AFTER SETTING 0 to 69");

	for (int i = 0; i < 5; i++)
	{
		io::printfn("Array value %d",*(int*)get(list, i));
	}

	io::printfn("SIZE: %d", size(list));

	destroy(list);

	return 0;
}
