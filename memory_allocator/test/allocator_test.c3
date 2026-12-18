module heap_test;
import std::core::test;
import allocator;

// Unwrap create() or abort the test with the fault message.
fn Heap* must_create(uint request_size)
{
    Heap*? res = allocator::create(request_size);
    Heap* h = res!!;              // propagates fault if error
    assert(h != null);
    return h;
}

// Walk the free list and count blocks (also validates no cycles).
fn int count_free_blocks(Heap* h)
{
    int n = 0;
    SBlock* b = h.free_list;
    while (b != null) {
        assert(b.heap == h);      // every free block points back to its heap
        n++;
        b = b.next;
        assert(n <= 1_000_000);   // cycle guard
    }
    return n;
}

// True if h appears in the group's heap list.
fn bool heap_is_linked(Heap* h)
{
    Heap* cur = allocator::heaps[h.group];
    while (cur != null) {
        if (cur == h) return true;
        cur = cur.next;
    }
    return false;
}


fn void test_create_small_heap() @test
{
    Heap* h = must_create(64);

    assert(h.group != THeapGroup.LARGE);
    assert(h.total_size == allocator::heap_size_for(h.group));
    assert(h.block_count == allocator::NUM_OF_BLOCKS);       // [fails now — see bug 1]
    assert((uint)count_free_blocks(h) == allocator::NUM_OF_BLOCKS); // [fails now — see bug 2]
    assert(heap_is_linked(h));                    // inserted at list head
    assert(allocator::heaps[h.group] == h);                  // newest is head
}

fn void test_create_large_heap() @test
{
    Heap* h = must_create(1024 * 1024);   // assume > max small class

    assert(h.group == THeapGroup.LARGE);
    assert(h.block_count == 1);
    assert(h.free_list != null);
    assert(h.free_list.freed == true);
    assert(h.free_list.data_size == 1024 * 1024);
    assert(h.total_size >= Heap::size + SBlock::size + allocator::align_up(1024 * 1024));
    assert(heap_is_linked(h));
}

fn void test_create_multiple_heaps_same_group() @test
{
    Heap* a = must_create(64);
    Heap* b = must_create(64);

    // Both must be in the same group list, linked correctly.
    assert(a.group == b.group);
    assert(heap_is_linked(a));
    assert(heap_is_linked(b));
    assert(b.next == a);          // b pushed as new head
    assert(a.prev == b);          // a.prev updated
}

fn void test_create_different_groups() @test
{
    Heap* small = must_create(32);
    Heap* big   = must_create(1024 * 1024);

    assert(small.group != THeapGroup.LARGE);
    assert(big.group == THeapGroup.LARGE);
    assert(allocator::heaps[small.group] == small);
    assert(allocator::heaps[THeapGroup.LARGE] == big);
}

fn void test_allocate_small_returns_valid_pointer() @test
{
    Heap* h = must_create(64);
    void*? p = h.allocate_memory(16);

    if (catch err = p) {
    	assert(false);
    }
                            // current stub returns null
    assert((iptr)p % 16 == 0);                // at least 16-byte aligned
    assert((iptr)p >= (iptr)h);               // inside the mmap region
    assert((iptr)p < (iptr)h + h.total_size);
}

fn void test_allocate_many_exhausts_then_fails() @test
{
    Heap* h = must_create(64);

    int n = 0;
    while (true) {
        void*? p = h.allocate_memory((int)h.group.max_size); // fill whole blocks
        if (catch err = p) {
        	break;
        }
        n++;
        assert((uint)n <= allocator::NUM_OF_BLOCKS);           // can't hand out more than blocks
    }
    assert((uint)n == allocator::NUM_OF_BLOCKS);               // exactly the block count
}

fn void test_allocate_reduces_free_list() @test
{
    Heap* h = must_create(64);
    int before = count_free_blocks(h);

    void*? p = h.allocate_memory(16);
    if (catch err = p) {
    	assert(false);
    }

    assert(p != null);

    int after = count_free_blocks(h);
    assert(after == before - 1);              // one block moved out of free list
}

fn void test_return_reinserts_block_into_free_list() @test
{
    Heap* h = must_create(64);
    int before = count_free_blocks(h);

    void*? p = h.allocate_memory(16);

    if (catch err = p) {
    	assert(false);
    }

    if (catch err = h.return_memory(p)) {
    	assert(false);
    }

    int after = count_free_blocks(h);
    assert(after == before);                  // block is back on the free list
}

fn void test_allocate_return_roundtrip() @test
{
    Heap* h = must_create(64);
    int baseline = count_free_blocks(h);

    for (uint i = 0; i < allocator::NUM_OF_BLOCKS; i++) {
        void*? p = h.allocate_memory(h.group.max_size);

        if (catch err = p) {
        	assert(false, "Should allocate pointer memory pointer");
        }

        if (catch err = h.return_memory(p)) {
        	assert(false, "Error in freeing memory");
        }
    }
    assert(count_free_blocks(h) == baseline); // no leak, no duplication
}

fn void test_double_free_is_rejected_or_noop() @test
{
    Heap* h = must_create(64);
    void*? p = h.allocate_memory(16);
    if (catch err = p) {
    	assert(false);
    }

    if (catch err = h.return_memory(p)) {
    	assert(false, "Error in freeing memory");
    }
    int after_first = count_free_blocks(h);

    if (catch err = h.return_memory(p)) {
    	assert(err == allocator::DOUBLE_FREE);
    }
    // double free
    // Contract: either it's a no-op or asserts. Pick one.
    assert(count_free_blocks(h) == after_first);
}

fn void test_find_heap_with_free_returns_created_heap() @test
{
    Heap* h = must_create(64);
    Heap*? found = allocator::find_heap_with_free(h.group.max_size);
    
    if (catch err = found) 
    {
    	assert(false, "INCORRECT LACK OF FREE HEAP PRESENT");
    }
    
    assert(found.group == h.group);
    assert(found.free_list != null);
}

fn void test_find_heap_with_free_skips_full_heaps() @test
{  
	allocator::heaps = {}; 
	Heap* h = must_create(64);

    // Exhaust this heap so it has no free blocks.
    while (true) {
    	if (catch err = h.allocate_memory(h.group.max_size))
     	{
      		break;
        }
    }

    if (catch err = allocator::find_heap_with_free(h.group.max_size))
    {
    	assert(err == allocator::NO_FREE_HEAP);   
    } 
    else 
    {
    	assert(false, "FOUND HEAP UNKNOWINGLY"); 
    }
}
