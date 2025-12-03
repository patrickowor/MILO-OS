const std = @import("std");


pub fn main(args: *std.process.ArgIterator) !u8 {
    const count = args.inner.count;

    if (count < 3){
        std.debug.print("syntax {?s} <disk image> <file>\n", .{args.next()});
        return 1;
    }
    if (!args.skip()) return 1;

    const disk = try std.fs.cwd().openFile(args.next() orelse "", .{ .mode = .read_only });
    _ = disk; // autofix

    return 0;
}
