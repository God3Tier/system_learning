#include <gtest/gtest.h>
#include "huffman_encoder/huffman_encoder.hpp"

TEST(HuffmanTest, TrueDesirialisation) {
    Tree tree;
    std::string compressed_text = tree.generate_compressed_text("aaabbbccc");
    // std::println("PRINTER: Successfully compressed\n{}", compressed_text);
    std::string result = tree.display_message(compressed_text); 
    ASSERT_EQ(result, "aaabbbccc");
}

TEST(HuffmanTest, LargerTestcase) {
    Tree tree;
    std::string compressed_text = tree.generate_compressed_text("aaaSADFHASKJFHLADFAHSLKDBJALXFV:NAVDC\nJ<JKSL:DMNDVA<BJDEFKLSbbbccc");
    // std::println("PRINTER: Successfully compressed\n{}", compressed_text);
    std::string result = tree.display_message(compressed_text); 
    ASSERT_EQ(result, "aaaSADFHASKJFHLADFAHSLKDBJALXFV:NAVDC\nJ<JKSL:DMNDVA<BJDEFKLSbbbccc");
}