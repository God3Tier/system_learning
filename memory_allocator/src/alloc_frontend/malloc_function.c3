module alloc_frontend;
import allocator;
import std::core::mem;

fn void* my_malloc(uint size) @export 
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

	return res;
}


fn void my_free(void* ptr) @export 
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

fn void* my_realloc(void* pointer, uint size) @export 
{
	void* new = malloc(size);
	SBlock* block_metadata = pointer - SBlock::size;
	mem::copy(new, pointer, block_metadata.data_size);
	return new;
}