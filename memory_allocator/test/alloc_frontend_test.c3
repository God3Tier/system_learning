module test;
import alloc_frontend;
import allocator;
import std::core::test;

fn void fill_pattern(void* p, char value, usz n)
{
    char* b = (char*)p;
    for (usz i = 0; i < n; i++) b[i] = value;
}

fn bool check_pattern(void* p, char value, usz n)
{
    char* b = (char*)p;
    for (usz i = 0; i < n; i++) if (b[i] != value) return false;
    return true;
}

fn int count_nonnull_heaps()
{
    int n = 0;
    foreach (Heap* h : allocator::heaps) if (h != null) n++;
    return n;
}

// Implement per your allocator. Tests that need isolation call this first;
// the rest tolerate whatever heaps exist. If you have no unmap/cleanup path,
// expose one — otherwise tests share global state and order matters.
fn void reset_allocator()
{
    // for each non-null h: munmap it, then set slot to null
    for (int i = 0; i < 3; i++)
    {
        Heap* traverser = allocator::heaps[i];
        if (traverser == null)
        {
            continue; 
        }
        
        while (traverser.next != null) {
            traverser = traverser.next;
        }

        while (traverser != null)
        {
            // allocator::munmap(traverser, (uint)traverser.total_size + Heap::size);
            traverser = traverser.prev; 
        }

        allocator::heaps[i] = null;
        
    }
}


fn void test_malloc_returns_non_null() @test
{
    void* p = alloc_frontend::my_malloc(64);
    assert(p != null);
    alloc_frontend::my_free(p);
}

fn void test_malloc_alignment() @test
{
    void* p = alloc_frontend::my_malloc(24);
    assert(p != null);
    assert(((iptr)p) % 16 == 0);     // adjust to your promised alignment
    alloc_frontend::my_free(p);
}

fn void test_malloc_distinct_pointers() @test
{
    void* a = alloc_frontend::my_malloc(32);
    void* b = alloc_frontend::my_malloc(32);
    assert(a != null && b != null);
    assert(a != b);
    alloc_frontend::my_free(a);
    alloc_frontend::my_free(b);
}

fn void test_malloc_no_overlap() @test
{
    void* a = alloc_frontend::my_malloc(32);
    void* b = alloc_frontend::my_malloc(32);
    assert(a != null && b != null);

    fill_pattern(a, 0xAA, 32);
    fill_pattern(b, 0xBB, 32);

    assert(check_pattern(a, 0xAA, 32));
    assert(check_pattern(b, 0xBB, 32));

    alloc_frontend::my_free(a);
    alloc_frontend::my_free(b);
}

fn void test_malloc_creates_heap_when_none_exists() @test
{
    reset_allocator();
    assert(count_nonnull_heaps() == 0);

    void* p = alloc_frontend::my_malloc(32);
    assert(p != null);
    assert(count_nonnull_heaps() >= 1);   // create() was invoked

    alloc_frontend::my_free(p);
}

fn void test_malloc_reuses_freed_block() @test
{
    reset_allocator();
    void* a = alloc_frontend::my_malloc(32);
    assert(a != null);
    alloc_frontend::my_free(a);

    int heaps_before = count_nonnull_heaps();

    void* b = alloc_frontend::my_malloc(32);
    assert(b != null);
    assert(count_nonnull_heaps() == heaps_before);  // no new heap needed

    alloc_frontend::my_free(b);
}

fn void test_free_null_is_noop() @test
{
    alloc_frontend::my_free(null);    // must not crash
}

fn void test_free_then_alloc_roundtrip() @test
{
    reset_allocator();
    for (int i = 0; i < 100; i++) {
        void* p = alloc_frontend::my_malloc(48);
        assert(p != null);
        fill_pattern(p, (char)i, 48);
        assert(check_pattern(p, (char)i, 48));
        alloc_frontend::my_free(p);
    }
    // shouldn't have created ~100 heaps
    assert(count_nonnull_heaps() < 10);
}

fn void test_free_of_foreign_pointer_does_not_crash() @test
{
    // Not guaranteed to be a defined outcome, but should not corrupt state.
    // If you want a hard contract, make return_memory() reject it loudly
    // in debug and assert here.
    char[64] local;
    alloc_frontend::my_free(&local[0]);

    // Allocator still usable afterwards.
    void* p = alloc_frontend::my_malloc(32);
    assert(p != null);
    alloc_frontend::my_free(p);
}

fn void test_realloc_grow_preserves_data() @test
{
    void* p = alloc_frontend::my_malloc(32);
    assert(p != null);
    fill_pattern(p, 0x5A, 32);

    void* q = alloc_frontend::my_realloc(p, 128);
    assert(q != null);
    assert(q != p);                    // grew → moved
    assert(check_pattern(q, 0x5A, 32)); // old prefix intact

    alloc_frontend::my_free(q);
}

fn void test_realloc_null_pointer_behaves_like_malloc() @test   // CATCHES BUG B
{
    void* p = alloc_frontend::my_realloc(null, 64);
    assert(p != null);                 // should behave as malloc(64)
    fill_pattern(p, 0x33, 64);
    assert(check_pattern(p, 0x33, 64));
    alloc_frontend::my_free(p);
}

fn void test_realloc_shrink_does_not_overflow() @test           // CATCHES BUG A
{
    void* p = alloc_frontend::my_malloc(128);
    assert(p != null);
    fill_pattern(p, 0xCC, 128);

    // Shrink: current code copies data_size (128) bytes into a
    // 32-byte block → writes past the end of `q`.
    void* q = alloc_frontend::my_realloc(p, 32);
    assert(q != null);

    // Only the first 32 bytes are guaranteed; the rest must be gone.
    assert(check_pattern(q, 0xCC, 32));
    alloc_frontend::my_free(q);
}

fn void test_realloc_same_size_preserves_data() @test
{
    void* p = alloc_frontend::my_malloc(64);
    assert(p != null);
    fill_pattern(p, 0x77, 64);

    void* q = alloc_frontend::my_realloc(p, 64);
    assert(q != null);
    assert(check_pattern(q, 0x77, 64));

    alloc_frontend::my_free(q);
}


fn void test_realloc_result_is_aligned() @test
{
    void* p = alloc_frontend::my_malloc(24);
    fill_pattern(p, 0x99, 24);

    void* q = alloc_frontend::my_realloc(p, 48);
    assert(q != null);
    assert(((iptr)q) % 16 == 0);

    alloc_frontend::my_free(q);
}

fn void test_realloc_uses_min_of_old_and_new() @test
{
    void* p = alloc_frontend::my_malloc(16);
    fill_pattern(p, 0x22, 16);

    void* q = alloc_frontend::my_realloc(p, 256);
    assert(check_pattern(q, 0x22, 16));
    // Bytes [16, 256) are uninitialized — don't assert on them.
    alloc_frontend::my_free(q);
}