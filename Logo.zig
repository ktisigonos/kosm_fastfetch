//! fastfetch's `logo`: what is drawn beside the modules. Every field left null is not written,
//! so fastfetch's own default applies.

const kosm = @import("kosm");

/// How `source` is read. null: fastfetch's `auto` (a built-in logo by name, else a file, else
/// the distribution's logo).
type: ?Type = null,
/// The logo's name, file, text or command, as `type` says. null: detected.
source: ?[]const u8 = null,
/// `color.1` .. `color.9`: the colors `$1` .. `$9` in a built-in or file logo stand for, first
/// to ninth. null: the logo's own.
color: [9]?kosm.Color = @splat(null),
/// Space around the logo, in characters.
padding: Padding = .{},
/// Width of an image logo, in characters. null: the image's own.
width: ?u32 = null,
/// Height of an image logo, in characters. null: the image's own.
height: ?u32 = null,

/// How a logo's `source` is read; fastfetch's names with `-` written `_`.
pub const Type = enum {
    auto,
    builtin,
    small,
    file,
    file_raw,
    data,
    data_raw,
    command_raw,
    sixel,
    kitty,
    kitty_direct,
    kitty_icat,
    iterm,
    chafa,
    raw,
    spin,
    none,
};

/// Space around the logo, in characters. null: none.
pub const Padding = struct {
    /// Above the logo.
    top: ?u32 = null,
    /// Below the logo, when it is drawn above the modules.
    bottom: ?u32 = null,
    /// Left of the logo.
    left: ?u32 = null,
    /// Between the logo and the modules.
    right: ?u32 = null,
};
