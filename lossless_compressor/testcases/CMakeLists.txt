include(FetchContent)
FetchContent_Declare(
		googletest
		URL https://github.com/google/googletest/archive/refs/tags/v1.14.0.zip
)
FetchContent_MakeAvailable(googletest)

add_executable(all_tests
	test_min_heap.cpp
	test_bit_writer.cpp
	test_huffman_encoder.cpp
)

target_link_libraries(all_tests PRIVATE huffman_lib GTest::gtest_main)

include(GoogleTest)
gtest_discover_tests(all_tests)
