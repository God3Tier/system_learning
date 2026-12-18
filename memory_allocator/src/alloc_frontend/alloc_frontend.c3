module alloc_frontend;

interface AllocFrontend  {
	fn void* malloc(int size);
	fn void free(void* ptr); 
}

