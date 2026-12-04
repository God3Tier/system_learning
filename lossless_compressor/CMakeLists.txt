cmake_minimum_required(VERSION 3.20)
project(huffman VERSION 1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# One library containing all the modules (everything except main.cpp)
add_library(huffman_lib
    src/heap_min/min_heap.cpp
    src/huffman_encoder/huffman_encoder.cpp
    src/node/node.cpp
    src/bitwriter/bit_writer.cpp
)

# Make "src/" the include root
target_include_directories(huffman_lib PUBLIC src)

# The executable is just main.cpp + the library
add_executable(huffman src/main.cpp)
target_link_libraries(huffman PRIVATE huffman_lib)

enable_testing()
add_subdirectory(testcases) 