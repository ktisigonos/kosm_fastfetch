//! fastfetch's `display`: how every module's line looks. Every field left null is not written,
//! so fastfetch's own default applies.

const kosm = @import("kosm");

/// Text between a key and its value. null: `": "`.
separator: ?[]const u8 = null,
/// The colors of keys, titles, values and the separator.
color: Color = .{},
/// How keys are shown.
key: Key = .{},
/// Usage bars, such as memory's and disk's.
bar: Bar = .{},
/// Percentages, such as memory's and disk's.
percent: Percent = .{},
/// Temperatures, such as the CPU's.
temp: Temp = .{},

/// The colors of a module's line. null: fastfetch's, from the logo.
pub const Color = struct {
    /// Keys (`OS`, `Kernel`).
    keys: ?kosm.Color = null,
    /// The title's user and host names.
    title: ?kosm.Color = null,
    /// Values.
    output: ?kosm.Color = null,
    /// The separator between key and value.
    separator: ?kosm.Color = null,
};

/// How keys are shown.
pub const Key = struct {
    /// Characters every key is padded to, so values line up; 0 turns that off. null: 0.
    width: ?u32 = null,
    /// Whether a key is its name, an icon (needs a Nerd Font), both, or nothing. null: `string`.
    type: ?Type = null,
    /// Spaces before every key. null: 0.
    padding_left: ?u32 = null,

    /// What a key shows; `both_N` puts N spaces between icon and name (`both` is `both_1`).
    pub const Type = enum { none, string, icon, both, both_0, both_1, both_2, both_3, both_4 };
};

/// Usage bars.
pub const Bar = struct {
    /// Characters in a bar. null: 10.
    width: ?u32 = null,
    /// The characters a bar is drawn with.
    char: Char = .{},
    /// A bar's colors.
    color: BarColor = .{},

    /// The characters a bar is drawn with. null: fastfetch's.
    pub const Char = struct {
        /// The used part. null: a square.
        elapsed: ?[]const u8 = null,
        /// The rest. null: `-`.
        total: ?[]const u8 = null,
    };

    /// A bar's colors. null: fastfetch's.
    pub const BarColor = struct {
        /// The used part. null: the percent's state color.
        elapsed: ?kosm.Color = null,
        /// The rest.
        total: ?kosm.Color = null,
        /// The brackets around the bar.
        border: ?kosm.Color = null,
    };
};

/// Percentages.
pub const Percent = struct {
    /// What a percentage shows, fastfetch's flags added up: 1 the number, 2 a bar, 4 hides the
    /// other values, 8 colors the number, 16 a single-color bar (3: number and bar).
    /// null: 9, a colored number.
    type: ?u8 = null,
    /// The colors of low, middle and high values.
    color: States = .{},
};

/// Temperatures.
pub const Temp = struct {
    /// The colors of low, middle and high temperatures.
    color: States = .{},
};

/// Colors of a value's three states. null: fastfetch's green, yellow and red.
pub const States = struct {
    /// Low usage, or a cool temperature.
    green: ?kosm.Color = null,
    /// Middle usage or temperature.
    yellow: ?kosm.Color = null,
    /// High usage, or a hot temperature.
    red: ?kosm.Color = null,
};
