const std = @import("std");
const lib = @import("ones_complement.zig");

pub const PacketType = enum(u8) {
    ECHO_REPLY = 0,
    DESTINATION_UNREACHABLE = 3,
    REDIRECT_MESSAGE = 5,
    ECHO_REQUEST = 8,
    TIME_EXCEEDED = 11,
    PARAMETER_PROBLEM = 12,
};

pub const IcmpPacket = struct {
    packet_type: PacketType,
    code: u8,
    check_sum: u16,
    identifier: u16,
    sequence: u16,
    data_payload: []const u8,

    /// This function is intended to be used in the event a stream is received from the socket and needs to be
    /// reconstructed
    pub fn from_bit_stream(bit_stream: []const u8) IcmpPacket {
        const packet_type: PacketType = @fromBackingInt(bit_stream[0]);
        const code = bit_stream[1];

        var check_sum: u16 = @intCast(bit_stream[2]);
        check_sum = (check_sum << 8) + bit_stream[3];

        var identifier: u16 = @intCast(bit_stream[4]);
        identifier = (identifier << 8) + bit_stream[5];

        var sequence: u16 = @intCast(bit_stream[6]);
        sequence = (sequence << 8) + bit_stream[7];

        const max_len = for (8..bit_stream.len) |i| {
            if (bit_stream[i] == 0) {
            	// std.debug.print("value {d} at index {d}\n", .{value, i});
                break i;
            }
        } else bit_stream.len;

        // std.debug.print("max len = {d}\n", .{max_len});

        const data_payload = bit_stream[8..max_len];
        return IcmpPacket{ .packet_type = packet_type, .code = code, .check_sum = check_sum, .identifier = identifier, .sequence = sequence, .data_payload = data_payload };
    }

    /// To generate IcmpPacket when constructing a message
    /// Should contain an optional extended header parameter if necessary
    /// It is up to the controller to determine fragmentation of the packet
    pub fn init(data_payload: []const u8, packet_type: PacketType, code: u8, identifier: u16, sequence: u16) IcmpPacket {
        // const temp = lib.ones_complement(0, 0);
        var check_sum: u16 = 0;

        const packet_bit: u16 = @backingInt(packet_type);
        const first_word: u16 = (packet_bit << 8) + code;

        check_sum = lib.ones_complement(check_sum, first_word);
        check_sum = lib.ones_complement(check_sum, identifier);
        check_sum = lib.ones_complement(check_sum, sequence);

        var i: u32 = 0;
        while (i + 1 < data_payload.len) : (i += 2) {
            const first_segment: u16 = @intCast(data_payload[i]);
            const next_word: u16 = (first_segment << 8) + data_payload[i + 1];

            check_sum = lib.ones_complement(check_sum, next_word);
        }

        if (i < data_payload.len) {
            var next_word: u16 = @intCast(data_payload[i]);
            next_word = next_word << 8;
            check_sum = lib.ones_complement(check_sum, next_word);
        }

        return IcmpPacket{ .packet_type = packet_type, .code = code, .check_sum = ~check_sum, .identifier = identifier, .sequence = sequence, .data_payload = data_payload };
    }

    pub fn valid_checksum(self: *const IcmpPacket) bool {
        var check_sum: u16 = 0;

        const packet_bit: u16 = @intCast(@backingInt(self.packet_type));
        const first_word: u16 = (packet_bit << 8) + self.code;

        check_sum = lib.ones_complement(check_sum, first_word);
        check_sum = lib.ones_complement(check_sum, self.identifier);
        check_sum = lib.ones_complement(check_sum, self.sequence);

        var i: u32 = 0;
        while (i + 1 < self.data_payload.len) : (i += 2) {
            const first_segment: u16 = @intCast(self.data_payload[i]);
            const next_word: u16 = (first_segment << 8) + self.data_payload[i + 1];

            check_sum = lib.ones_complement(check_sum, next_word);
        }

        if (i < self.data_payload.len) {
            var next_word: u16 = @intCast(self.data_payload[i]);
            next_word = next_word << 8;
            check_sum = lib.ones_complement(check_sum, next_word);
        }

        return self.check_sum == ~check_sum;
    }

    pub fn generate_bytes(self: *const IcmpPacket, out: []u8) []const u8 {
        out[0] = @backingInt(self.packet_type);
        out[1] = self.code;

        std.mem.writeInt(u16, out[2..4], self.check_sum, .big);
        std.mem.writeInt(u16, out[4..6], self.identifier, .big);
        std.mem.writeInt(u16, out[6..8], self.sequence, .big);
        @memcpy(out[8 .. 8 + self.data_payload.len], self.data_payload);

        return out[0..8 + self.data_payload.len]; 
    }
};
