const std = @import("std");
const testing = std.testing;
const icmp = @import("mod.zig");
const IcmpPacket = icmp.IcmpPacket;
const PacketType = icmp.PacketType;

/// Independent verifier, deliberately not using your lib code.
fn sumsToAllOnes(pkt: []const u8) bool {
    var sum: u32 = 0;
    var i: usize = 0;
    while (i + 1 < pkt.len) : (i += 2) sum += std.mem.readInt(u16, pkt[i..][0..2], .big);
    if (pkt.len % 2 == 1) sum += @as(u32, pkt[pkt.len - 1]) << 8;
    while (sum >> 16 != 0) sum = (sum & 0xFFFF) + (sum >> 16);
    return sum == 0xFFFF;
}

// ---------- init ----------

test "init stores fields as given" {
    var payload = [_]u8{ 1, 2, 3 };
    const p = IcmpPacket.init(&payload, .ECHO_REQUEST, 0, 0x1234, 7);
    try testing.expectEqual(PacketType.ECHO_REQUEST, p.packet_type);
    try testing.expectEqual(@as(u8, 0), p.code);
    try testing.expectEqual(@as(u16, 0x1234), p.identifier);
    try testing.expectEqual(@as(u16, 7), p.sequence); // catches `.sequence = ~sequence`
    try testing.expectEqualSlices(u8, &payload, p.data_payload);
}

test "init known vector: id 0, seq 0, no payload" {
    // 0x0800 flipped = 0xF7FF
    const p = IcmpPacket.init(&.{}, .ECHO_REQUEST, 0, 0, 0);
    try testing.expectEqual(@as(u16, 0xF7FF), p.check_sum);
}

test "init known vector: id 0x1234, seq 1" {
    // 0x0800 + 0x1234 + 0x0001 = 0x1A35, flipped = 0xE5CA
    const p = IcmpPacket.init(&.{}, .ECHO_REQUEST, 0, 0x1234, 1);
    try testing.expectEqual(@as(u16, 0xE5CA), p.check_sum);
}

test "init known vector: odd payload is padded on the right for the sum" {
    // 0x0800 + 0x0100 = 0x0900, flipped = 0xF6FF
    var payload = [_]u8{0x01};
    const p = IcmpPacket.init(&payload, .ECHO_REQUEST, 0, 0, 0);
    try testing.expectEqual(@as(u16, 0xF6FF), p.check_sum);
}

test "init known vector: even payload" {
    // 0x0800 + 0xABCD = 0xB3CD, flipped = 0x4C32
    var payload = [_]u8{ 0xAB, 0xCD };
    const p = IcmpPacket.init(&payload, .ECHO_REQUEST, 0, 0, 0);
    try testing.expectEqual(@as(u16, 0x4C32), p.check_sum);
}

test "init handles carries" {
    // 0x0800 + 0xFFFF + 0xFFFF = 0x2_07FE -> fold -> 0x0800, flipped = 0xF7FF
    const p = IcmpPacket.init(&.{}, .ECHO_REQUEST, 0, 0xFFFF, 0xFFFF);
    try testing.expectEqual(@as(u16, 0xF7FF), p.check_sum);
}

// ---------- valid_checksum ----------

test "valid_checksum true for freshly built packets" {
    const payloads = [_][]u8{ &.{}, @constCast("a"), @constCast("ab"), @constCast("hello world") };
    for (payloads) |pl| {
        const p = IcmpPacket.init(pl, .ECHO_REQUEST, 0, 0xBEEF, 42);
        try testing.expect(p.valid_checksum());
    }
}

test "valid_checksum false when checksum field is wrong" {
    var p = IcmpPacket.init(&.{}, .ECHO_REQUEST, 0, 1, 1);
    p.check_sum ^= 0x0001;
    try testing.expect(!p.valid_checksum());
}

test "valid_checksum false when payload is corrupted" {
    var payload = [_]u8{ 'd', 'a', 't', 'a' };
    const p = IcmpPacket.init(&payload, .ECHO_REQUEST, 0, 1, 1);
    payload[2] ^= 0x01; // data_payload aliases this buffer
    try testing.expect(!p.valid_checksum());
}

test "valid_checksum false when identifier or sequence changed" {
    var p = IcmpPacket.init(&.{}, .ECHO_REQUEST, 0, 1, 1);
    p.identifier = 2;
    try testing.expect(!p.valid_checksum());
    p.identifier = 1;
    p.sequence = 2;
    try testing.expect(!p.valid_checksum());
}

// ---------- generate_bytes ----------

test "generate_bytes layout is big-endian" {
    var payload = [_]u8{ 0xAA, 0xBB };
    const p = IcmpPacket.init(&payload, .ECHO_REQUEST, 0, 0x0102, 0x0304);
    var out: [1024]u8 = undefined;
    @memset(&out, 0);
    var result = p.generate_bytes(&out);
    try testing.expectEqual(@as(u8, 8), result[0]);
    try testing.expectEqual(@as(u8, 0), result[1]);
    try testing.expectEqualSlices(u8, &.{ 0x01, 0x02, 0x03, 0x04 }, result[4..8]);
    try testing.expectEqual(p.check_sum, std.mem.readInt(u16, result[2..4], .big));
    try testing.expectEqualSlices(u8, &.{ 0xAA, 0xBB }, result[8..10]);
}

test "generate_bytes output sums to 0xFFFF" {
    var payload = [_]u8{ 'p', 'i', 'n', 'g', '!' }; // odd length
    const p = IcmpPacket.init(&payload, .ECHO_REQUEST, 0, 0xBEEF, 9);
    var out: [1024]u8 = undefined;
    @memset(&out, 0);
    const result = p.generate_bytes(&out);
    try testing.expect(sumsToAllOnes(result));
}

// test "generate_bytes does not write past the packet" {
//     var payload = [_]u8{ 1, 2, 3 };
//     const p = IcmpPacket.init(&payload, .echo_request, 0, 1, 1);
//     var out = [_]u8{0xCC} ** 16;
//     p.generate_bytes(&out);
//     for (out[11..]) |b| try testing.expectEqual(@as(u8, 0xCC), b);
// }

// ---------- from_bit_stream ----------

test "from_bit_stream parses hand-built bytes" {
    // bytes chosen so a precedence bug in the shift/add shows up
    var raw = [_]u8{ 0x00, 0x00, 0x12, 0x34, 0xAB, 0xCD, 0x00, 0x05, 0xDE, 0xAD };
    const p = IcmpPacket.from_bit_stream(&raw);
    try testing.expectEqual(PacketType.ECHO_REPLY, p.packet_type);
    try testing.expectEqual(@as(u16, 0x1234), p.check_sum);
    try testing.expectEqual(@as(u16, 0xABCD), p.identifier);
    try testing.expectEqual(@as(u16, 5), p.sequence);
    try testing.expectEqualSlices(u8, &.{ 0xDE, 0xAD }, p.data_payload);
}

test "from_bit_stream with empty payload" {
    var raw = [_]u8{ 8, 0, 0xF7, 0xFF, 0, 0, 0, 0 };
    const p = IcmpPacket.from_bit_stream(&raw);
    try testing.expectEqual(@as(usize, 0), p.data_payload.len);
    try testing.expect(p.valid_checksum());
}

test "round trip: init -> bytes -> from_bit_stream" {
    var payload = [_]u8{ 'r', 'o', 'u', 'n', 'd' };
    const a = IcmpPacket.init(&payload, .ECHO_REQUEST, 0, 0x7777, 300);
    var buf: [1024]u8 = undefined;
    @memset(&buf, 0);
    const result = a.generate_bytes(&buf);
    const b = IcmpPacket.from_bit_stream(result);
    try testing.expectEqual(a.packet_type, b.packet_type);
    try testing.expectEqual(a.code, b.code);
    try testing.expectEqual(a.check_sum, b.check_sum);
    try testing.expectEqual(a.identifier, b.identifier);
    try testing.expectEqual(a.sequence, b.sequence);
    try testing.expectEqualSlices(u8, a.data_payload, b.data_payload);
    try testing.expect(b.valid_checksum());
}

test "a received packet corrupted in transit fails validation" {
    var payload = [_]u8{ 1, 2, 3, 4 };
    const a = IcmpPacket.init(&payload, .ECHO_REQUEST, 0, 1, 1);
    var buf: [1024]u8 = undefined;
    @memset(&buf, 0);
    _ = a.generate_bytes(&buf);
    buf[9] ^= 0x10;
    try testing.expect(!IcmpPacket.from_bit_stream(&buf).valid_checksum());
}