const std = @import("std");
const zcc = @import("compile_commands");

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    var cflags_buf: [16][]const u8 = undefined;
    var cflags = std.ArrayListUnmanaged([]const u8).initBuffer(&cflags_buf);
    try cflags.appendBounded("-fno-sanitize=undefined");

    const examples_step = b.step("examples", "Build examples");

    var targets = std.ArrayListUnmanaged(*std.Build.Step.Compile){};

    const lazy_dep_cimgui = b.lazyDependency("cimgui", .{
        .target = target,
        .optimize = optimize,
    });

    const lazy_dep_sokol = b.lazyDependency("sokol", .{
        .target = target,
        .optimize = optimize,
        .with_sokol_imgui = true,
        .with_tracing = true,
    });

    const mod_imgui_node_editor = b.addModule("imgui-node-editor", .{
        .link_libc = true,
        .link_libcpp = true,
        .target = target,
        .optimize = optimize,
    });
    if (lazy_dep_cimgui) |dep_cimgui| {
        mod_imgui_node_editor.addIncludePath(dep_cimgui.path("src"));

        if (lazy_dep_sokol) |dep_sokol| {
            dep_sokol.artifact("sokol_clib").addIncludePath(dep_cimgui.path("src"));
            dep_sokol.artifact("sokol_clib").linkLibrary(dep_cimgui.artifact("cimgui_clib"));
        }
    }
    mod_imgui_node_editor.addIncludePath(b.path("."));
    mod_imgui_node_editor.addCSourceFiles(.{
        .flags = cflags.items,
        .language = .cpp,
        .root = b.path("."),
        .files = &[_][]const u8{
            "crude_json.cpp",
            "imgui_canvas.cpp",
            "imgui_node_editor.cpp",
            "imgui_node_editor_api.cpp",
        },
    });
    // mod_cimgui_node_editor.addCSourceFiles(.{
    //     .flags = cflags.items,
    //     .language = .cpp,
    //     .root = b.path("."),
    //     .files = &[_][]const u8{
    //         "crude_json.cpp",
    //         "imgui_canvas.cpp",
    //         "imgui_node_editor_api.cpp",
    //     },
    // });
    // mod_imgui_node_editor.addCSourceFile(.{
    //     .flags = cflags.items,
    //     .language = .c,
    //     .file = b.path("cimgui_node_editor.cpp"),
    // });

    const lib_imgui_node_editor = b.addLibrary(.{
        .name = "lib_imgui-node-editor",
        .root_module = mod_imgui_node_editor,
    });

    targets.append(b.allocator, lib_imgui_node_editor) catch @panic("OOM");

    b.installArtifact(lib_imgui_node_editor);

    _ = examples_step;

    _ = zcc.createStep(b, "compile_commands", targets.toOwnedSlice(b.allocator) catch @panic("OOM"));
}
