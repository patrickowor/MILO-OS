

pub export fn kernel_main() callconv(.c) noreturn {
    const VGA: [*]volatile u16 = @ptrFromInt(0xb8000);

    const msg = "HELLO FROM ZIG OS";
    var i: usize = 0;
    while (i < msg.len) : (i += 1) {
        VGA[i] = (@as(u16, msg[i]) | (@as(u16, 0x0F) << 8));
    }

    while (true) {}
}