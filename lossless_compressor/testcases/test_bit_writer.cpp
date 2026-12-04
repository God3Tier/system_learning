#include <gtest/gtest.h>
#include "bitwriter/bit_writer.hpp"


TEST(BitWriterTest, PacksBitsMsbFirst) {
    BitWriter w;
    w.write_bits(0b101, 3);
    w.write_bits(0b11001, 5);   // 101 11001 -> 10111001
    w.flush();
    ASSERT_EQ(w.bytes().size(), 1u);
    EXPECT_EQ(w.bytes()[0], 0b10111001);
}

TEST(BitWriterTest, OverSizedBits) {
    BitWriter w;
    w.write_bits(0b10111001, 8);
    w.write_bits(0b11001, 5);   // 101 11001 -> 10111001
    w.flush();
    ASSERT_EQ(w.bytes().size(), 2u);
    EXPECT_EQ(w.bytes()[0], 0b10111001);
    EXPECT_EQ(w.bytes()[1], 0b11001000);
}

TEST(BitWriterTest, ValidFlush) {
    BitWriter w;
    w.write_bits(0b11001, 5);   // 101 11001 -> 10111001
    EXPECT_EQ(w.flush(), 5);
    ASSERT_EQ(w.bytes().size(), 1u);
    EXPECT_EQ(w.bytes()[0], 0b11001000);
}

TEST(BitWriterTest, PadsFinalByte) {
    BitWriter w;
    w.write_bits(0b1, 1);
    w.flush();                  // 1 followed by seven 0s
    EXPECT_EQ(w.bytes()[0], 0b10000000);
}