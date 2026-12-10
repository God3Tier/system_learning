const std = @import("std"); 
const lib = @import("ones_complement.zig"); 
const testing = std.testing;

test "no carry" {
    try testing.expectEqual(@as(u16, 0x0003), lib.ones_complement(0x0001, 0x0002));
    try testing.expectEqual(@as(u16, 0x1234), lib.ones_complement(0x1234, 0x0000));
}

test "carry wraps around and is added back" {
    // 0xFFFF + 0x0001 = 0x1_0000 -> 0x0000 + carry 1
    try testing.expectEqual(@as(u16, 0x0001), lib.ones_complement(0xFFFF, 0x0001));
    // 0x8000 + 0x8000 = 0x1_0000 -> 0x0001
    try testing.expectEqual(@as(u16, 0x0001), lib.ones_complement(0x8000, 0x8000));
    // 0xFFFE + 0x0002 = 0x1_0000 -> 0x0001
    try testing.expectEqual(@as(u16, 0x0001), lib.ones_complement(0xFFFE, 0x0002));
}

test "max values" {
    // 0xFFFF + 0xFFFF = 0x1_FFFE -> 0xFFFE + 1 = 0xFFFF
    try testing.expectEqual(@as(u16, 0xFFFF), lib.ones_complement(0xFFFF, 0xFFFF));
}

test "commutative" {
    try testing.expectEqual(lib.ones_complement(0xF203, 0xF4F5), lib.ones_complement(0xF4F5, 0xF203));
}

test "RFC 1071 example checksum" {
    // Words from RFC 1071 section 3: 0001 f203 f4f5 f6f7
    var sum: u16 = 0;
    for ([_]u16{ 0x0001, 0xF203, 0xF4F5, 0xF6F7 }) |w| {
        sum = lib.ones_complement(sum, w);
    }
    try testing.expectEqual(@as(u16, 0xDDF2), sum);
    // The Internet checksum is the one's complement of that sum.
    try testing.expectEqual(@as(u16, 0x220D), ~sum);
}
