module allocator;

extern fn void* mmap(void* addr, usz len, CInt prot, CInt flags, CInt fd, CLong offset);
extern fn CInt munmap(void* addr, uint len);
extern fn CInt getpagesize();

const CInt PROT_READ  = 1;
const CInt PROT_WRITE = 2;
const CInt MAP_PRIVATE = 2;
const CInt MAP_ANONYMOUS = 0x1000; 
const CInt MAP_FAILED = -1; 

const int ALIGN = 16; 
const uint NUM_OF_BLOCKS = 100; 

interface Alloc {
	fn void*? allocate_memory(uint size);
	fn void? return_memory(void* pointer);
}