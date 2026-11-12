//! fastfetch: its whole config, the layout and the theme's colors, owned by kosm.

const std = @import("std");

/// fastfetch's config; build one with `from`.
pub const App = @import("App.zig");
/// Colors from the theme.
pub const from = App.from;
/// The adapter the app writes the config with, so a config needs only this package.
pub const json_adapter = @import("kosm_json").adapter;

test {
    std.testing.refAllDecls(@This());
    std.testing.refAllDecls(App);
}
