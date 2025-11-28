const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.resolveTargetQuery(.{
        .cpu_arch = .x86_64,
        .os_tag = .freestanding,
    });
    const optimize = b.standardOptimizeOption(.{});

    const exe = b.addExecutable(.{
        .name = "milo",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/kernel.zig"),
            .target = target,
            .optimize = optimize
        }),
    });

    exe.pie = false;
    exe.setLinkerScript(b.path("linker.ld"));
    b.installArtifact(exe);


    const assemble = b.addSystemCommand(&[_][]const u8{
        "nasm", "-f", "bin", "boot/boot.asm", "-o", "zig-out/bin/boot.bin",
    });

    const merge = b.addSystemCommand(&[_][]const u8{
        "bash", "-c",
        \\ dd if=/dev/zero of=zig-out/bin/milo.bin bs=512 count=2048 >/dev/null 2>&1 && \
        \\ dd if=zig-out/bin/boot.bin of=zig-out/bin/milo.bin conv=notrunc >/dev/null 2>&1 && \
        \\ dd if=zig-out/bin/milo of=zig-out/bin/milo.bin seek=2048 conv=notrunc >/dev/null 2>&1
    });


    merge.step.dependOn(&assemble.step);
    merge.step.dependOn(&exe.step);

    const install_step = b.getInstallStep();
    install_step.dependOn(&merge.step);


    // const run_step = b.step("run", "Run the app");

    // const run_cmd = b.addRunArtifact(exe);
    // run_step.dependOn(&run_cmd.step);
    // run_cmd.step.dependOn(b.getInstallStep());

    // if (b.args) |args| {
    //     run_cmd.addArgs(args);
    // }




    // const exe_tests = b.addTest(.{
    //     .root_module = exe.root_module,
    // });

    // const run_exe_tests = b.addRunArtifact(exe_tests);

    // const test_step = b.step("test", "Run tests");
    // test_step.dependOn(&run_exe_tests.step);

}
