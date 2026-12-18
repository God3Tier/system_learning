module allocator;
import std::os::posix;
import std::io; 

Heap*[3] heaps;

excuse FREE_NO_ALLOCATION, UNABLE_TO_ALLOCATE_HEAP, DOUBLE_FREE, NO_FREE_HEAP;

macro block_total(THeapGroup group)
{
	return SBlock::size + group.max_size;
}

macro blocks_per_heap(Heap heap, THeapGroup group)
{
	return (heap.total_size - Heap::size) / block_total(group);
}

macro heap_shift(start)
{
	return ((void*)start + Heap::size);
}

macro block_shift(start)
{
	return ((void*)start + SBlock::size);
}

macro align_up (n)
{
	return (n + ALIGN - 1) & ~(ALIGN - 1);
}

macro page_allign(n)
{
	return (n + page_size() - 1) & ~(page_size() - 1);
}

macro page_size()
{
    return posix::sysconf(posix::_SC_PAGESIZE);
}

macro heap_size_for(THeapGroup group)
{
	uint block_total = SBlock::size + group.max_size;
	return page_allign(Heap::size + (long)NUM_OF_BLOCKS * block_total);
}

enum THeapGroup: int (uint max_size)
{
	TINY {128},
	SMALL {1024},
	LARGE {uint::max},
}

fn THeapGroup get_heap_group(usz size) {
	if (size <= THeapGroup.TINY.max_size)
	{
		return THeapGroup.TINY;
	}

	if (size <= THeapGroup.SMALL.max_size)
	{
		return THeapGroup.SMALL;
	}

	return THeapGroup.LARGE;
}

struct SBlock
{
	SBlock* prev;
	SBlock* next;
	Heap* heap;
	usz data_size;
	bool freed;
}

struct Heap (Alloc)
{
	Heap* prev;
	Heap* next;
	THeapGroup group;
	long total_size;
	long free_size;
	long block_count;
	SBlock* free_list;
	SBlock* active_list;
}

fn SBlock*? Heap.pop_free(Heap* self)
{
	SBlock *b = self.free_list;
	if (b == null)
	{
		return FREE_NO_ALLOCATION~;
	}
	self.free_list = self.free_list.next; 
	if (self.free_list != null)
	{
		self.free_list.prev = null; 	
	}
	b.next = null;
	b.prev = null;
	b.freed = false;
	b.next = self.active_list;
	if (self.active_list != null)
	{
		self.active_list.prev = b;
	}

	self.active_list = b;
	return b;
}

fn void Heap.push_free(Heap* self, SBlock* block)
{
	block.freed = true;
	block.prev = null;
	block.next = self.free_list;
	if (self.free_list != null)
	{
		self.free_list.prev = block;
	}
	self.free_list = block;
}

fn Heap*? create(usz request_size)
{
	THeapGroup group_size = get_heap_group(request_size);
	long size = (group_size == THeapGroup.LARGE) ?
		page_allign (Heap::size + SBlock::size + align_up((int)request_size)) :
		heap_size_for(group_size);

	// io::printn("ATTEMPTING MMAP"); 
	Heap *h = mmap(null, (usz)size, PROT_READ | PROT_WRITE , MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
	// io::printn("MMAP SUCCESSFUL"); 
	if (h == null || ((iptr)h == MAP_FAILED))
	{
		return UNABLE_TO_ALLOCATE_HEAP~;
	}

	h.next = heaps[group_size];

	if (heaps[group_size] != null) {
		heaps[group_size].prev = h;
	}

	heaps[group_size] = h;

	h.group = group_size;

	if (group_size == THeapGroup.LARGE)
	{
		h.total_size = size;
		h.block_count = 1;
		h.free_list = heap_shift(h);
		h.free_list.freed = true;
		h.free_list.data_size = request_size;
	}
	else
	{
		void* current_addr = heap_shift(h);
		h.total_size = size;

		for (uint i = 0; i < NUM_OF_BLOCKS; i++)
		{
			SBlock* b = (SBlock*) current_addr;
			b.prev = null;
			b.next = h.free_list;
			if (h.free_list != null)
			{
				h.free_list.prev = b;
			}
			h.free_list = b;
			b.heap = h;
			b.freed = true;
			b.data_size = group_size.max_size;

			current_addr += block_total(group_size);
		}
		h.block_count = NUM_OF_BLOCKS;
	}

	return h;
}

<*
	@require size > 0 : "Must allocate memory greater than 0"
	@require size <= self.group.max_size : "MUST ALLOCATE SMALLER THAN BLOCK ALLOWANCE"
*>
fn void*? Heap.allocate_memory(Heap* self, usz size) @dynamic
{
	SBlock*? b = self.pop_free();
	if (catch err = b) 
	{
		return err~; 
	}
	b.data_size = size; 
	return block_shift(b);
}

fn void? Heap.return_memory(Heap* self, void* pointer) @dynamic
{
	SBlock* b = self.active_list;

	while (b != null)
	{
		if (block_shift(b) != pointer) {
			b = b.next;
			continue;
		}

		SBlock* next = b.next;
		SBlock* prev = b.prev;

		if (prev == null && next == null)
		{
			self.active_list = null;
		}
		else if (prev == null)
		{
			self.active_list = next;
			next.prev = null;
		}
		else if (next == null)
		{
			prev.next = null;
		}
		else
		{
			prev.next = next;
			next.prev = prev;
		}
	
		self.push_free(b);
		
		return;
	}

	return DOUBLE_FREE~;
}

fn Heap*? find_heap_with_free(usz raw)
{
	THeapGroup group = get_heap_group(raw); 
	
	Heap* searching = heaps[group];

	while (searching != null)
	{
		if (searching.free_list != null)
		{
			if (THeapGroup.LARGE != group)
			{
				return searching; 
			}
			else if ((ulong)searching.total_size <= raw) 
			{
				return searching; 	
			}
			else 
			{
				continue; 
			}
		}
		searching = searching.next;
	}

	
	return NO_FREE_HEAP~;
}
