const std = @import("std");

pub fn ones_complement(bit1: u16, bit2: u16) u16 {
    const bytes1 = std.mem.asBytes(&bit1);
    const bytes2 = std.mem.asBytes(&bit2);

    // std.log.debug("Starting state {any} + {any}", .{ bytes1, bytes2 });
    var bytes_res = [2]u8{ 0, 0 };

    var i: u32 = 0;

    var carry = false;
    while (i < 2) : (i += 1) {
    	// std.log.debug("-----------------------------", .{});
        var j: u4 = 0;
        while (j <= 7) : (j += 1) {
            // std.log.debug("Current state {any}", .{bytes_res});
            const shift: u3 = @truncate(j);
            // std.log.debug("Ad state {any} + {any}", .{ ((bytes1[i] >> shift) & 0x1), ((bytes2[i] >> shift) & 0x1) });
            var bit: u8 = ((bytes1[i] >> shift) & 0x1) + ((bytes2[i] >> shift) & 0x1);
            // std.log.debug("Bit state {any}", .{bit});

            if (carry) {
                bit += 0x1;
                carry = false; 
            }

            if (bit >> 1 != 0) {
            	// std.log.debug("OVERFLOW OCCURED", .{});
                carry = true;
            }

            bytes_res[i] += (bit & 0x1) << shift;
        }
        // std.log.debug("-----------------------------", .{});
    }

    var res: u16 = @intCast(bytes_res[1]);
    // std.log.debug("Final state {d}", .{res});
    res =  bytes_res[0] + (res << 8);
    // std.log.debug("Final state {d}", .{res});

    if (carry) {
        res += 1;
    }
    return res;
}
