module alloc_frontend;
import allocator;
import std::core::mem;
import std::io; 

fn void* my_malloc(usz size) @export ("my_malloc")
{
	Heap*? h = allocator::find_heap_with_free(size);

	if (catch err = h)
	{
		h = allocator::create(size);
	}

	void*? res = h.allocate_memory(size);

	if (catch err = res)
	{
		return null;
	}

	// io::printn("MALLOC SUCCESS"); 
	return res;
}


fn void my_free(void* ptr) @export ("my_free")
{
	foreach (Heap* h : allocator::heaps)
	{
		if (h == null)
		{
			continue;
		}

		if (catch err = h.return_memory(ptr))
		{
			continue;
		}
		else
		{
			break;
		}
	}
}

fn void* my_realloc(void* pointer, usz size) @export ("my_realloc")
{
    if (pointer == null) 
    {
        return my_malloc(size);
    }
	void* new = my_malloc(size);
	
	if (new == null) 
	{
		// io::printfn("Malloc HAS FAILED"); 
		return null; 
	}

	char* bytes = (char*)pointer;
	SBlock* block_metadata = (SBlock*)(bytes - SBlock::size);
	mem::copy(new, pointer, (sz)min(block_metadata.data_size, size));
	my_free(pointer); 
	return new;
}   