const sokol = @import("sokol");
const slog = sokol.log;
const sg = sokol.gfx;
const sapp = sokol.app;
const sglue = sokol.glue;
const simgui = sokol.imgui;
const sgimgui = sokol.sgimgui;

const ig = @import("cimgui");
const ed = @import("node-editor");

var pass_action: sg.PassAction = undefined;
var ctx: *ed.EditorContext = undefined;

export fn init() void {
    sg.setup(.{
        .environment = sglue.environment(),
        .logger = .{ .func = slog.func },
    });

    sgimgui.setup(.{});

    simgui.setup(.{
        .sample_count = sapp.sampleCount(),
        .logger = .{ .func = slog.func },
    });

    ctx = ed.EditorContext.create(.{ .enable_smooth_zoom = true });

    pass_action = .{ .colors = .{ .{
        .load_action = .CLEAR,
        .clear_value = .{ .r = 0.25, .g = 0.25, .b = 0.25, .a = 1.0 },
    }, .{}, .{}, .{}, .{}, .{}, .{}, .{} } };
}

export fn frame() void {
    simgui.newFrame(.{
        .width = sapp.width(),
        .height = sapp.height(),
        .delta_time = sapp.frameDuration(),
        .dpi_scale = sapp.dpiScale(),
    });

    if (ig.igBeginMainMenuBar()) {
        defer ig.igEndMainMenuBar();
        sgimgui.drawMenu("sokol-gfx");
    }
    sgimgui.draw();

    // const io = ig.igGetIO();
    // if (io.?) |actual| {
    //     const io2 = actual.*;
    //     ig.igText("FPS: %.2f (%.2gms)", io2.Framerate, if (io2.Framerate > 0.0) 1000.0 / io2.Framerate else 0.0);
    // }

    {
        ig.igSetNextWindowPos(.{ .x = 10, .y = 60 }, ig.ImGuiCond_Once);
        ig.igSetNextWindowSize(.{ .x = 400, .y = 400 }, ig.ImGuiCond_Once);

        if (ig.igBegin("Editor", 0, ig.ImGuiWindowFlags_None)) {
            ed.setCurrentEditor(ctx);
            defer ed.setCurrentEditor(null);

            ed.begin("My Editor", .{ 0.0, 0.0 });
            defer ed.end();

            ed.beginNode(1);
            defer ed.endNode();
            ed.beginPin(10, .input);
            ig.igText("-> In1");
            ed.endPin();
            ed.beginPin(11, .input);
            ig.igText("-> In2");
            ed.endPin();
            ig.igSameLine();
            ed.beginPin(20, .output);
            ig.igText("Out ->");
            ed.endPin();
        }
        ig.igEnd();
    }

    ig.igSetNextWindowPos(.{ .x = 500, .y = 60 }, ig.ImGuiCond_Once);
    ig.igShowMetricsWindow(0);

    sg.beginPass(.{
        .action = pass_action,
        .swapchain = sglue.swapchain(),
    });
    simgui.render();
    sg.endPass();
    sg.commit();
}

export fn cleanup() void {
    sgimgui.shutdown();
    simgui.shutdown();
    sg.shutdown();
}

export fn event(ev: [*c]const sapp.Event) void {
    _ = simgui.handleEvent(ev.*);

    switch (ev.*.type) {
        .KEY_DOWN => {
            switch (ev.*.key_code) {
                .ESCAPE => {
                    sapp.quit();
                },
                else => {},
            }
        },
        else => {},
    }
}

pub fn main() void {
    sapp.run(.{
        .init_cb = init,
        .frame_cb = frame,
        .cleanup_cb = cleanup,
        .event_cb = event,
        .window_title = "Clear (sokol zig app)",
        .width = 800,
        .height = 600,
        .icon = .{ .sokol_default = true },
        .logger = .{ .func = slog.func },
    });
}
