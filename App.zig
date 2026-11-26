//! fastfetch's config, generated whole: the logo, how lines look and which modules show.
//! Field names are fastfetch's in Zig casing (`padding_left` is written `paddingLeft`).

const App = @This();

const std = @import("std");
const kosm = @import("kosm");

/// The config kosm owns, which fastfetch reads by default. Default:
/// `~/.config/fastfetch/config.jsonc`.
file: []const u8 = "~/.config/fastfetch/config.jsonc",
/// `logo`: what is drawn beside the modules.
logo: Logo = .{},
/// `display`: how every module's line looks.
display: Display = .{},
/// `modules`, in order. Default: fastfetch's own list (`Module.defaults`).
modules: []const Module = Module.defaults,
/// Settings the fields don't cover, by path (`display.size.binaryPrefix`), written after the
/// app's own. One repeating a set field fails the apply. Default: none.
extra: []const kosm.Setting = &.{},

/// `logo`.
pub const Logo = @import("Logo.zig");
/// `display`.
pub const Display = @import("Display.zig");
/// One of `modules`.
pub const Module = @import("Module.zig");

/// The schema editors check the config against.
const schema = "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json";

/// Colors from the theme's roles: keys and the title the accent, values the foreground, the
/// separator and a bar's rest and border the foreground's `emphasis.muted`, a bar's used part
/// the accent, percentages and temperatures success, warning and error; the logo's first two
/// colors the accent and the secondary.
pub fn from(theme: kosm.Theme) App {
    const roles = theme.roles;
    const muted = theme.variations.emphasis.muted.apply(roles.foreground);
    const states: Display.States = .{ .green = roles.success, .yellow = roles.warning, .red = roles.@"error" };
    var logo_colors: [9]?kosm.Color = @splat(null);
    logo_colors[0] = roles.accent;
    logo_colors[1] = roles.secondary;
    return .{
        .logo = .{ .color = logo_colors },
        .display = .{
            .color = .{ .keys = roles.accent, .title = roles.accent, .output = roles.foreground, .separator = muted },
            .bar = .{ .color = .{ .elapsed = roles.accent, .total = muted, .border = muted } },
            .percent = .{ .color = states },
            .temp = .{ .color = states },
        },
    };
}

/// What `kosm doctor` checks: fastfetch installed, as the `fastfetch` command.
pub fn checkup(self: App) kosm.Checkup {
    _ = self;
    return .{ .program = .{ .command = "fastfetch" } };
}

/// Writes the whole config.
pub fn apply(self: App, output: *kosm.Output) !void {
    const allocator = output.allocator;
    var entries: std.ArrayList(kosm.Value.Entry) = .empty;
    try entries.append(allocator, .{ .key = "$schema", .value = .{ .string = schema } });
    if (try tableOf(allocator, self.logo)) |logo| try entries.append(allocator, .{ .key = "logo", .value = logo });
    if (try tableOf(allocator, self.display)) |display| try entries.append(allocator, .{ .key = "display", .value = display });
    const modules = try allocator.alloc(kosm.Value, self.modules.len);
    for (self.modules, modules) |module, *value| value.* = try moduleValue(output, self.file, module);
    try entries.append(allocator, .{ .key = "modules", .value = .{ .list = modules } });
    const own = try kosm.Setting.leaves(allocator, .{ .table = entries.items });
    const all = try kosm.Setting.withExtras(output, self.file, own, self.extra, .{});
    try output.generate(.{ .file = self.file, .lang = "json" }, try kosm.Setting.tree(allocator, all));
}

/// A module as fastfetch takes it: its name alone when only `type` is set, else an object.
fn moduleValue(output: *kosm.Output, file: []const u8, module: Module) !kosm.Value {
    const allocator = output.allocator;
    var entries: std.ArrayList(kosm.Value.Entry) = .empty;
    try entries.append(allocator, .{ .key = "type", .value = .{ .string = @tagName(module.type) } });
    if (module.key) |key| try entries.append(allocator, .{ .key = "key", .value = .{ .string = key } });
    if (module.format) |format| try entries.append(allocator, .{ .key = "format", .value = .{ .string = format } });
    if (module.key_color) |color| try entries.append(allocator, .{ .key = "keyColor", .value = .{ .color = color } });
    if (module.output_color) |color| try entries.append(allocator, .{ .key = "outputColor", .value = .{ .color = color } });
    if (entries.items.len == 1 and module.extra.len == 0) return .{ .string = @tagName(module.type) };
    const own = try kosm.Setting.leaves(allocator, .{ .table = entries.items });
    const all = try kosm.Setting.withExtras(output, file, own, module.extra, .{});
    return kosm.Setting.tree(allocator, all);
}

/// The set fields of `section` by fastfetch's names; null when none is set, so empty objects
/// are not written.
fn tableOf(allocator: std.mem.Allocator, section: anytype) std.mem.Allocator.Error!?kosm.Value {
    var entries: std.ArrayList(kosm.Value.Entry) = .empty;
    inline for (@typeInfo(@TypeOf(section)).@"struct".field_names) |name| {
        if (try valueOf(allocator, @field(section, name))) |value|
            try entries.append(allocator, .{ .key = comptime camelCase(name), .value = value });
    }
    return if (entries.items.len == 0) null else .{ .table = entries.items };
}

/// A field's value as fastfetch takes it; null when it is not set. Enums are written with
/// `-` for `_` (`command-raw`), and the logo's colors as `"1"` .. `"9"`.
fn valueOf(allocator: std.mem.Allocator, field: anytype) std.mem.Allocator.Error!?kosm.Value {
    const T = @TypeOf(field);
    if (T == kosm.Color) return .{ .color = field };
    if (T == []const u8) return .{ .string = field };
    return switch (@typeInfo(T)) {
        .optional => if (field) |present| try valueOf(allocator, present) else null,
        .@"struct" => try tableOf(allocator, field),
        .@"enum" => .{ .string = try std.mem.replaceOwned(u8, allocator, @tagName(field), "_", "-") },
        .int => .{ .integer = field },
        .array => try numbered(allocator, field),
        else => @compileError("fastfetch has no value of type " ++ @typeName(T)),
    };
}

/// The set items of `items` keyed by position from `"1"`; null when none is set.
fn numbered(allocator: std.mem.Allocator, items: anytype) std.mem.Allocator.Error!?kosm.Value {
    var entries: std.ArrayList(kosm.Value.Entry) = .empty;
    inline for (items, 0..) |item, index| {
        if (try valueOf(allocator, item)) |value|
            try entries.append(allocator, .{ .key = std.fmt.comptimePrint("{d}", .{index + 1}), .value = value });
    }
    return if (entries.items.len == 0) null else .{ .table = entries.items };
}

/// `name` with each `_` dropped and the letter after it capitalized: `padding_left` is
/// `paddingLeft`.
fn camelCase(comptime name: []const u8) []const u8 {
    comptime {
        var result: [name.len]u8 = undefined;
        var length = 0;
        var capitalize = false;
        for (name) |character| {
            if (character == '_') {
                capitalize = true;
                continue;
            }
            result[length] = if (capitalize) std.ascii.toUpper(character) else character;
            length += 1;
            capitalize = false;
        }
        const final = result[0..length].*;
        return &final;
    }
}

const testing = std.testing;
const root = @import("root.zig");

const Fixture = struct {
    tmp: testing.TmpDir,
    arena: std.heap.ArenaAllocator,
    plan: kosm.Plan,
    diagnostics: kosm.Diagnostics = .{},
    warnings: kosm.Warnings = undefined,
    home_buffer: [std.Io.Dir.max_path_bytes]u8 = undefined,
    output: kosm.Output = undefined,

    fn init(fixture: *Fixture) !void {
        fixture.* = .{ .tmp = testing.tmpDir(.{}), .arena = .init(testing.allocator), .plan = .init(testing.allocator, testing.io) };
        fixture.warnings = .init(fixture.arena.allocator());
        const length = try fixture.tmp.dir.realPath(testing.io, &fixture.home_buffer);
        fixture.output = .{
            .allocator = fixture.arena.allocator(),
            .home = fixture.home_buffer[0..length],
            .adapters = &.{root.json_adapter},
            .plan = &fixture.plan,
            .diagnostics = &fixture.diagnostics,
            .warnings = &fixture.warnings,
            .app = "fastfetch",
            .kosmos = "krystallos.dark",
        };
    }

    fn deinit(fixture: *Fixture) void {
        fixture.plan.deinit();
        fixture.arena.deinit();
        fixture.tmp.cleanup();
    }

    fn planned(fixture: *Fixture) []const u8 {
        for (fixture.plan.files.items) |file| {
            if (std.mem.eql(u8, file.display_path, "~/.config/fastfetch/config.jsonc")) return file.new;
        }
        return "(not planned)";
    }
};

test "an app with no fields set writes fastfetch's own modules by name" {
    var fixture: Fixture = undefined;
    try fixture.init();
    defer fixture.deinit();
    const app: App = .{ .modules = Module.defaults[0..3] };
    try app.apply(&fixture.output);
    try testing.expectEqualStrings(
        \\{
        \\  "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
        \\  "modules": [
        \\    "title",
        \\    "separator",
        \\    "os"
        \\  ]
        \\}
        \\
    , fixture.planned());
}

test "fields are written by fastfetch's names, with the theme's colors" {
    var fixture: Fixture = undefined;
    try fixture.init();
    defer fixture.deinit();
    var app = from(.from(.{ .palette = .{
        .black = kosm.hex("000000"),
        .white = kosm.hex("ffffff"),
        .red = kosm.hex("ff0000"),
        .yellow = kosm.hex("ffff00"),
        .green = kosm.hex("00ff00"),
        .cyan = kosm.hex("00ffff"),
        .blue = kosm.hex("0000ff"),
    }, .mode = .dark }));
    app.logo.type = .command_raw;
    app.logo.source = "sh logo.sh";
    app.logo.padding = .{ .top = 7, .left = 3 };
    app.display.key = .{ .width = 8, .type = .both_2, .padding_left = 2 };
    app.display.percent.type = 3;
    app.display.temp = .{};
    app.display.bar = .{ .char = .{ .elapsed = "#" } };
    app.modules = &.{
        .{ .type = .@"break" },
        .{ .type = .disk, .key = "Disk", .format = "{1} / {2}", .key_color = kosm.hex("ff0000"), .extra = &.{.{ .path = "folders", .value = .{ .string = "/" } }} },
    };
    try app.apply(&fixture.output);
    try testing.expectEqualStrings(
        \\{
        \\  "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
        \\  "logo": {
        \\    "type": "command-raw",
        \\    "source": "sh logo.sh",
        \\    "color": {
        \\      "1": "#00ffff",
        \\      "2": "#0000ff"
        \\    },
        \\    "padding": {
        \\      "top": 7,
        \\      "left": 3
        \\    }
        \\  },
        \\  "display": {
        \\    "color": {
        \\      "keys": "#00ffff",
        \\      "title": "#00ffff",
        \\      "output": "#ffffff",
        \\      "separator": "#bebebe"
        \\    },
        \\    "key": {
        \\      "width": 8,
        \\      "type": "both-2",
        \\      "paddingLeft": 2
        \\    },
        \\    "bar": {
        \\      "char": {
        \\        "elapsed": "#"
        \\      }
        \\    },
        \\    "percent": {
        \\      "type": 3,
        \\      "color": {
        \\        "green": "#00ff00",
        \\        "yellow": "#ffff00",
        \\        "red": "#ff0000"
        \\      }
        \\    }
        \\  },
        \\  "modules": [
        \\    "break",
        \\    {
        \\      "type": "disk",
        \\      "key": "Disk",
        \\      "format": "{1} / {2}",
        \\      "keyColor": "#ff0000",
        \\      "folders": "/"
        \\    }
        \\  ]
        \\}
        \\
    , fixture.planned());
}

test "an extra repeating a set field fails, at the top and in a module" {
    var fixture: Fixture = undefined;
    try fixture.init();
    defer fixture.deinit();
    const top: App = .{
        .display = .{ .separator = ": " },
        .extra = &.{.{ .path = "display.separator", .value = .{ .string = " " } }},
    };
    try testing.expectError(error.AppFailed, top.apply(&fixture.output));
    const module: App = .{ .modules = &.{.{ .type = .os, .format = "{2}", .extra = &.{.{ .path = "format", .value = .{ .string = "{1}" } }} }} };
    try testing.expectError(error.AppFailed, module.apply(&fixture.output));
    try testing.expectEqualStrings("(not planned)", fixture.planned());
}
