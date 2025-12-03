const std = @import("std");
const fat12 = @import("./tools/fat.zig").main;

pub fn main() !u8 {
    // Prints to stderr, ignoring potential errors.
    var args = std.process.args();
    defer args.deinit();

    _ =  try fat12(&args);
    return 0;
}

