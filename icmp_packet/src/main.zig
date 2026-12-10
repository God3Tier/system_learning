const std = @import("std");
const c = std.c;
const icmp = @import("icmp/mod.zig");

pub fn receive_message(fd: i32, identifier: i32, buf: []const u8) bool {
    while (true) {
        const n = c.recvfrom(fd, @ptrCast(@constCast(buf)), buf.len, 0, null, null);

        if (n <= 0) {
            std.debug.print("UNABLE TO RECEIVE MESSAGE", .{});
            return false;
        }

        const len: usize = @intCast(n);

        // Check if the packet received is appropriate size
        const ihl = @as(usize, buf[0] & 0x0F) * 4;
        if (len < ihl + 8) {
            continue;
        }

        const packet = icmp.IcmpPacket.from_bit_stream(buf[ihl..len]);

        if (packet.packet_type != icmp.PacketType.ECHO_REPLY) {
            std.debug.print("Read false message {any}", .{packet});
            continue;
        }

        if (packet.identifier != identifier) {
            std.debug.print("Read false message {any}", .{packet});
            continue;
        }

        if (!packet.valid_checksum()) {
            continue;
        }

        std.debug.print("reply: {d} bytes total, payload {any} bytes\n", .{ len, packet });
        break;
    }

    return true;
}

pub fn send_ping_message(fd: c_int, id: u16, addr: [4]u8) bool {
    const empty: [0]u8 = undefined;
    const packet = icmp.IcmpPacket.init(&empty, icmp.PacketType.ECHO_REQUEST, 0, id, 0);
    var out: [1024]u8 = undefined;
    @memset(&out, 0);
    const bytes_to_send = packet.generate_bytes(&out);

    var dst: c.sockaddr.in = .{
        .family = c.AF.INET,
        .port = 0,
        .addr = @bitCast(addr), // network order
    };

    @memset(&dst.zero, 0);

    // std.debug.print("SUCCESSFULLY CONSTRUCTED MESSAGE\n", .{});
    const send_result = c.sendto(fd, @ptrCast(bytes_to_send), bytes_to_send.len, 0, @ptrCast(&dst), @sizeOf(c.sockaddr.in));
    std.debug.print("SUCCESSFULLY SENT MESSAGE\n", .{});
    return send_result != 0;
}

pub fn main(init: std.process.Init) !void {
    var it = init.minimal.args.iterate();
    defer _ = it.deinit();

    const fd = c.socket(c.AF.INET, c.SOCK.RAW, c.IPPROTO.ICMP);
    defer _ = c.close(fd);

    if (fd == 0) {
        std.debug.print("Unable to retrive socket", .{});
        return;
    }

    _ = it.next();

    const addr = it.next();

    if (addr == null) {
        std.debug.print("INCORRECT FORMAT: ADDRESS NOT AVAILABLE", .{});
        return;
    }

    var raw_address = std.mem.splitScalar(u8, @alignCast(addr), '.');
    var address: [4]u8 = undefined;

    var indx: u32 = 0;
    while (indx < address.len) : (indx += 1) {
        const byte = raw_address.next();
        if (byte == null) {
            std.debug.print("INVALID FORMAT IPADDRESS", .{});
            return;
        }

        address[indx] = try std.fmt.parseInt(u8, @alignCast(byte), 10);
    }

    const identifier = 1;

    if (!send_ping_message(fd, identifier, address)) {
        std.debug.print("ERROR: UNABLE TO SEND PING MESSAGE", .{});
        return error.SendFailed;
    }

    var buffer: [65536]u8 = undefined;
    @memset(&buffer, 0);

    if (!receive_message(fd, identifier, &buffer)) {
        std.debug.print("Unable to receive messages", .{});
    }
}
