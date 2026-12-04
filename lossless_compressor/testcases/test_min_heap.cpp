#include <gtest/gtest.h>
#include <memory>
#include "heap_min/min_heap.hpp"
#include "node/node.hpp"

TEST(MinHeapTest, TestInit) {
    MinHeap h;
    EXPECT_EQ(h.size(), 0u);
}

TEST(MinHeapTest, AddNodesIntoHeap) {
    MinHeap h;
    // std::cout << "inserting 2 \n"; 
    h.insert(std::make_unique<Node>(2));
    // std::cout << "inserting 3 \n"; 
    h.insert(std::make_unique<Node>(3));
    EXPECT_EQ(h.size(), 2u);
}

TEST(MinHeapTest, PopReturnsInSortedOrder) {
    MinHeap h;
    for (int f : {5, 1, 4, 2, 3}) {
    	std::cout << "inserting " << f << "\n"; 
        h.insert(std::make_unique<Node>(f));
    }
    EXPECT_EQ(h.size(), 5);

    for (int expected = 1; expected <= 5; ++expected) {
        auto n = h.pop();              // unique_ptr<Node>
        ASSERT_NE(n, nullptr);
        EXPECT_EQ(n->freq, expected);
    }
    EXPECT_EQ(h.size(), 0);
}

TEST(MinHeapTest, InsertRandomly) {
    MinHeap h;
    for (int f : {5, 1, 4, 2, 3}) {
    	std::cout << "inserting " << f << "\n"; 
        h.insert(std::make_unique<Node>(f));
    }
    EXPECT_EQ(h.size(), 5);

    for (int expected = 1; expected <= 3; ++expected) {
        auto n = h.pop();              // unique_ptr<Node>
        ASSERT_NE(n, nullptr);
        EXPECT_EQ(n->freq, expected);
    }

    for (int f : {7, 6 ,9, 8}) {
    	std::cout << "inserting " << f << "\n"; 
        h.insert(std::make_unique<Node>(f));
    }
    EXPECT_EQ(h.size(), 6);

    for (int expected = 4; expected <= 9; ++expected) {
        auto n = h.pop();              // unique_ptr<Node>
        ASSERT_NE(n, nullptr);
        EXPECT_EQ(n->freq, expected);
    }
    
    EXPECT_EQ(h.size(), 0);
}

TEST(MinHeapTest, HandlesDuplicateFrequencies) {
    MinHeap h;
    h.insert(std::make_unique<Node>('a', 2));
    h.insert(std::make_unique<Node>('b', 2));
    h.insert(std::make_unique<Node>('c', 1));
    
    EXPECT_EQ(h.size(), 3); 
    EXPECT_EQ(h.pop()->freq, 1);
    EXPECT_EQ(h.size(), 2);
    EXPECT_EQ(h.pop()->freq, 2);
    EXPECT_EQ(h.size(), 1);
    EXPECT_EQ(h.pop()->freq, 2);
    EXPECT_EQ(h.size(), 0);
}