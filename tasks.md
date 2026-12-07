# Systems Programming Project Roadmap

This is a transcription and structured rewrite of the 20 projects from the video, with the Unix shell project omitted because it has already been completed, and a 21st project added: building a toy operating system.

> **Transcript note:** The supplied transcript was auto-generated and contained speech-recognition errors. Obvious technical terms have been normalized (for example, `regex`, `epoll`, `BitTorrent`, `Redis`, and `Raft`).

## C-tier — OS and Process Basics

These projects focus on single-machine programs, files, bytes, and operating-system system calls.

### 1. Lossless Huffman File Compressor (C)

- Count byte frequencies across an input file.
- Repeatedly merge the two lowest-weight nodes to build a binary Huffman tree.
- Assign variable-length prefix codes to each byte.
- Pack the codes into the output using bitwise operations.
- Decompress the result and verify that it exactly matches the original file.

### 2. Regular Expression Engine

- Build a regex engine without using regex libraries.
- Compile patterns into a Thompson nondeterministic finite automaton (NFA).
- Track and step through active states while matching input.
- Avoid naive recursive backtracking, which can take exponential time on pathological patterns.

### 3. Concurrent TCP Port Scanner (C)

- Create TCP sockets and set them to non-blocking mode with `fcntl`.
- Launch many connection attempts concurrently.
- Use `poll` to multiplex socket readiness rather than waiting on each connection sequentially.
- Optionally identify services by reading their banners, such as SSH and HTTP.

### ~~4. Unix Shell (C) — omitted~~

Already completed, so this project is intentionally excluded from this roadmap.

## B-tier — Networking and I/O

These projects work directly with sockets, binary wire protocols, and concurrent I/O.

### 5. Raw Packet Sniffer and Ping Tool

- Open a raw socket.
- Construct an ICMP echo-request header manually.
- Calculate the Internet checksum using one's-complement arithmetic.
- Send the request and measure round-trip latency.

### 6. HTTP/1.1 Server from Scratch

- Build a server without web frameworks.
- Bind a TCP port and handle concurrent connections using non-blocking I/O and `epoll`.
- Parse HTTP request lines and headers.
- Stream static files back to clients.
- Start with a simple hard-coded HTML response, then add keep-alive connections and MIME types.
- Test the server with `curl` and confirm it returns a successful response.

### 7. Reverse Proxy and Layer-7 Load Balancer

- Place the proxy in front of three backend servers.
- Forward incoming HTTP requests to the backends using round-robin selection.
- Run background health checks.
- Stop routing traffic to a backend when it becomes unhealthy.

### 8. BitTorrent Client

- Parse a `.torrent` file's bencoded dictionary.
- Query the tracker and communicate using BitTorrent's binary protocol over TCP.
- Implement the handshake and messages such as `bitfield`, `interested`, `unchoke`, and `request`.
- Download blocks from multiple peers concurrently.
- Verify each piece against its SHA-1 hash.
- Assemble the verified pieces into the final file on disk.

## A-tier — Storage and Memory

These projects explore memory management and crash-resilient storage structures.

### 9. `malloc`/`free` and Arena Allocator

- Request raw virtual-memory pages from the kernel using `mmap`.
- Divide memory into blocks and store allocation metadata in headers.
- Implement allocation and freeing.
- Coalesce adjacent free blocks to reduce heap fragmentation.
- Build an arena allocator as an alternative allocation strategy.

### 10. Tiny Redis-Compatible In-Memory Server

- Start with a TCP server that echoes received bytes.
- Parse a subset of the Redis wire protocol.
- Implement commands such as `SET` and `GET`.
- Store keys in a hash table.
- Add active TTL expiration for keys.
- Test the server using the official Redis CLI client.

### 11. Persistent Log-Structured Merge-Tree (LSM-Tree) Key-Value Store

- Append writes to a write-ahead log (WAL).
- Keep recent writes in an in-memory memtable.
- Flush sorted string tables (SSTables) to disk.
- Add a Bloom filter so lookups for missing keys can avoid unnecessary disk reads.

### 12. SQLite-Like B-Tree Page Engine

- Store a database in a single file divided into fixed-size 4 KiB pages.
- Implement B-tree internal and leaf nodes.
- Handle node splits when pages become full.
- Add a small SQL parser.
- Search the tree efficiently, with logarithmic-time lookup.

## S-tier — Compilers and Engines

These projects involve graphics, emulation, language implementation, and virtual machines.

### 13. 3D Ray Tracer (C++)

- Render an image without GPU libraries.
- Cast a ray through each pixel.
- Calculate ray-sphere intersections by solving the quadratic equation.
- Use surface normals to calculate diffuse lighting and mirror reflections.
- Write the rendered image as a raw PPM file.

### 14. CHIP-8 Hardware Emulator

- Allocate 4 KiB of memory, 16 registers, and a 64×32-pixel display.
- Implement the CPU's fetch-decode-execute cycle.
- Fetch 16-bit opcodes and decode their bit fields.
- Implement instructions, including drawing sprites with bitwise XOR.
- Run the emulated system with appropriate clock and timer behavior.

### 15. Tree-Walk Interpreter

- Write a lexer that converts source code into tokens.
- Use a Pratt parser to handle operator precedence.
- Build an abstract syntax tree (AST).
- Evaluate expressions and implement closures and lexical scopes.

### 16. Bytecode Virtual Machine and Garbage Collector

- Compile the interpreter's syntax tree into bytecode for a stack-based virtual machine.
- Implement the VM's execution loop.
- Add a mark-and-sweep garbage collector:
  - Pause execution.
  - Trace reachable allocations from stack roots.
  - Sweep heap allocations that are no longer reachable.

## S+-tier — Systems at Scale

These projects introduce isolation, distributed logs, consensus, and an end-to-end coding-agent execution loop.

### 17. Build Docker Without Docker: Linux Container Runtime

- Write a small container runtime in Go or C.
- Use Linux `clone` with namespace flags to isolate process IDs and mounts.
- Use `pivot_root` to enter a minimal root filesystem.
- Apply memory limits through Linux cgroups.

### 18. Kafka-Style Partitioned Commit Log

- Build a log replicated across brokers and divided into partitions.
- Append messages to ordered segment files.
- Assign monotonically increasing offsets.
- Memory-map the index.
- Use the Linux `sendfile` system call to transfer data from the kernel page cache to the network without copying it through a userspace buffer.

### 19. Raft Consensus Engine

- Implement Raft across a five-node cluster.
- Add randomized election timeouts.
- Implement leader heartbeats and quorum-based log replication.
- Test failure handling by killing the leader during a write.
- Verify that the remaining nodes elect a new leader and preserve committed data.

### 20. Sandboxed Coding-Agent Harness

- Build an execution loop rather than a simple chat wrapper.
- Stream tool calls from a large language model.
- Apply validated file diffs inside a container sandbox (building on the container-runtime project).
- Run the test suite and feed compiler errors back to the model.
- Repeat until the tests pass.

## 21. Build a Toy Operating System (`toy_os`)

This is an additional project, not one of the projects listed in the video. Build a small operating system to understand how a computer boots and how a kernel manages hardware and programs.

Suggested milestones:

1. **Boot:** Create a bootable image and get the machine to load your kernel, initially printing a message to the screen.
2. **Kernel entry:** Set up a minimal kernel entry point and basic runtime environment.
3. **Text output:** Implement basic screen or serial-console output for debugging.
4. **Interrupts and exceptions:** Set up an interrupt descriptor table (IDT) and handle CPU exceptions and hardware interrupts.
5. **Timer:** Configure a hardware timer and handle periodic timer interrupts.
6. **Memory management:** Detect available physical memory, implement a physical page allocator, and set up virtual memory and paging.
7. **Kernel heap:** Add a simple kernel heap allocator.
8. **Keyboard input:** Handle keyboard interrupts and read key presses.
9. **Processes and context switching:** Define a process or task structure and switch between kernel tasks.
10. **System calls and user mode:** Introduce a user-mode program and a controlled system-call interface.
11. **Filesystem:** Add a simple filesystem or read-only filesystem support.
12. **Shell:** Optionally build a small shell inside the OS to interact with its features.

**Suggested scope:** Start with a tiny kernel that boots in an emulator such as QEMU. Add one subsystem at a time, and keep the first version deliberately small. The goal is to understand the boot process, interrupts, memory, and privilege boundaries—not to recreate a production operating system.

---

## Suggested approach

- Pick one project and finish a working version before moving on.
- Avoid adding third-party libraries for the core mechanisms the project is intended to teach.
- Read the relevant operating-system man pages, protocol specifications, and hardware documentation as you implement each feature.
- Test edge cases, failure paths, and malformed inputs—not just the happy path.
- Document the architecture and the trade-offs so you can explain the implementation.
