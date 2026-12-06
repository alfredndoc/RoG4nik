--============================================================
--// UNIFIED THEMES & CONTRAST DERIVATION
--============================================================
local Themes = {
    Violet = {
        Background   = Color3.fromRGB(20, 17, 29),
        Sidebar      = Color3.fromRGB(26, 22, 38),
        Panel        = Color3.fromRGB(33, 29, 46),
        PanelRaised  = Color3.fromRGB(43, 38, 60),
        Hover        = Color3.fromRGB(56, 49, 77),
        Selected     = Color3.fromRGB(65, 55, 94),
        Accent       = Color3.fromRGB(185, 162, 255),
        AccentHover  = Color3.fromRGB(208, 190, 255),
        AccentSoft   = Color3.fromRGB(46, 38, 74),
        OnAccent     = Color3.fromRGB(24, 16, 44),
        PrimaryText  = Color3.fromRGB(242, 239, 251),
        MutedText    = Color3.fromRGB(174, 166, 199),
        QuietText    = Color3.fromRGB(124, 115, 152),
        Border       = Color3.fromRGB(72, 63, 102),
        Success      = Color3.fromRGB(74, 222, 128),
        Warning      = Color3.fromRGB(251, 191, 36),
        Danger       = Color3.fromRGB(248, 113, 113),
        White        = Color3.new(1, 1, 1),
        RightBg      = Color3.fromRGB(20, 17, 29),
        SegmentedBg  = Color3.fromRGB(25, 21, 37),
        GradA        = Color3.fromRGB(44, 30, 76),
        GradB        = Color3.fromRGB(20, 17, 31),
        GradC        = Color3.fromRGB(31, 20, 54),
        IsLight      = false,
    },
    Midnight = {
        Background   = Color3.fromRGB(11, 16, 28),
        Sidebar      = Color3.fromRGB(16, 23, 40),
        Panel        = Color3.fromRGB(21, 30, 52),
        PanelRaised  = Color3.fromRGB(29, 40, 68),
        Hover        = Color3.fromRGB(39, 53, 88),
        Selected     = Color3.fromRGB(45, 62, 104),
        Accent       = Color3.fromRGB(124, 196, 250),
        AccentHover  = Color3.fromRGB(162, 214, 255),
        AccentSoft   = Color3.fromRGB(26, 46, 78),
        OnAccent     = Color3.fromRGB(8, 20, 38),
        PrimaryText  = Color3.fromRGB(236, 242, 252),
        MutedText    = Color3.fromRGB(154, 172, 204),
        QuietText    = Color3.fromRGB(106, 124, 158),
        Border       = Color3.fromRGB(48, 65, 104),
        Success      = Color3.fromRGB(74, 222, 128),
        Warning      = Color3.fromRGB(251, 191, 36),
        Danger       = Color3.fromRGB(248, 113, 113),
        White        = Color3.new(1, 1, 1),
        RightBg      = Color3.fromRGB(11, 16, 28),
        SegmentedBg  = Color3.fromRGB(14, 20, 36),
        GradA        = Color3.fromRGB(24, 38, 82),
        GradB        = Color3.fromRGB(10, 14, 27),
        GradC        = Color3.fromRGB(18, 28, 62),
        IsLight      = false,
    },
    Amber = {
        Background   = Color3.fromRGB(22, 18, 14),
        Sidebar      = Color3.fromRGB(30, 24, 19),
        Panel        = Color3.fromRGB(38, 31, 24),
        PanelRaised  = Color3.fromRGB(49, 40, 31),
        Hover        = Color3.fromRGB(64, 53, 41),
        Selected     = Color3.fromRGB(76, 61, 44),
        Accent       = Color3.fromRGB(245, 180, 84),
        AccentHover  = Color3.fromRGB(255, 201, 120),
        AccentSoft   = Color3.fromRGB(64, 47, 24),
        OnAccent     = Color3.fromRGB(36, 23, 4),
        PrimaryText  = Color3.fromRGB(248, 242, 233),
        MutedText    = Color3.fromRGB(188, 174, 155),
        QuietText    = Color3.fromRGB(134, 121, 106),
        Border       = Color3.fromRGB(78, 64, 50),
        Success      = Color3.fromRGB(74, 222, 128),
        Warning      = Color3.fromRGB(251, 191, 36),
        Danger       = Color3.fromRGB(248, 113, 113),
        White        = Color3.new(1, 1, 1),
        RightBg      = Color3.fromRGB(22, 18, 14),
        SegmentedBg  = Color3.fromRGB(27, 22, 17),
        GradA        = Color3.fromRGB(60, 42, 24),
        GradB        = Color3.fromRGB(22, 18, 14),
        GradC        = Color3.fromRGB(42, 29, 18),
        IsLight      = false,
    },
    Crimson = {
        Background   = Color3.fromRGB(24, 17, 20),
        Sidebar      = Color3.fromRGB(32, 23, 26),
        Panel        = Color3.fromRGB(41, 29, 33),
        PanelRaised  = Color3.fromRGB(52, 38, 43),
        Hover        = Color3.fromRGB(68, 49, 55),
        Selected     = Color3.fromRGB(82, 54, 62),
        Accent       = Color3.fromRGB(255, 134, 142),
        AccentHover  = Color3.fromRGB(255, 166, 172),
        AccentSoft   = Color3.fromRGB(72, 34, 42),
        OnAccent     = Color3.fromRGB(42, 11, 15),
        PrimaryText  = Color3.fromRGB(250, 240, 242),
        MutedText    = Color3.fromRGB(194, 169, 174),
        QuietText    = Color3.fromRGB(138, 114, 120),
        Border       = Color3.fromRGB(82, 59, 66),
        Success      = Color3.fromRGB(74, 222, 128),
        Warning      = Color3.fromRGB(251, 191, 36),
        Danger       = Color3.fromRGB(255, 102, 102),
        White        = Color3.new(1, 1, 1),
        RightBg      = Color3.fromRGB(24, 17, 20),
        SegmentedBg  = Color3.fromRGB(29, 20, 24),
        GradA        = Color3.fromRGB(66, 29, 39),
        GradB        = Color3.fromRGB(24, 17, 20),
        GradC        = Color3.fromRGB(46, 22, 30),
        IsLight      = false,
    },
    Obsidian = {
        Background   = Color3.fromRGB(11, 12, 16),
        Sidebar      = Color3.fromRGB(16, 17, 23),
        Panel        = Color3.fromRGB(22, 24, 31),
        PanelRaised  = Color3.fromRGB(30, 32, 41),
        Hover        = Color3.fromRGB(41, 44, 56),
        Selected     = Color3.fromRGB(48, 50, 68),
        Accent       = Color3.fromRGB(160, 145, 255),
        AccentHover  = Color3.fromRGB(184, 172, 255),
        AccentSoft   = Color3.fromRGB(38, 34, 66),
        OnAccent     = Color3.fromRGB(18, 14, 40),
        PrimaryText  = Color3.fromRGB(244, 245, 249),
        MutedText    = Color3.fromRGB(164, 168, 180),
        QuietText    = Color3.fromRGB(110, 114, 128),
        Border       = Color3.fromRGB(50, 53, 66),
        Success      = Color3.fromRGB(74, 222, 128),
        Warning      = Color3.fromRGB(251, 191, 36),
        Danger       = Color3.fromRGB(248, 113, 113),
        White        = Color3.new(1, 1, 1),
        RightBg      = Color3.fromRGB(11, 12, 16),
        SegmentedBg  = Color3.fromRGB(15, 16, 21),
        GradA        = Color3.fromRGB(34, 28, 58),
        GradB        = Color3.fromRGB(10, 11, 15),
        GradC        = Color3.fromRGB(20, 19, 36),
        IsLight      = false,
    },
    Alabaster = {
        Background   = Color3.fromRGB(244, 243, 239),
        Sidebar      = Color3.fromRGB(235, 234, 229),
        Panel        = Color3.fromRGB(253, 253, 251),
        PanelRaised  = Color3.fromRGB(247, 246, 242),
        Hover        = Color3.fromRGB(224, 223, 217),
        Selected     = Color3.fromRGB(218, 226, 248),
        Accent       = Color3.fromRGB(52, 97, 242),
        AccentHover  = Color3.fromRGB(38, 80, 218),
        AccentSoft   = Color3.fromRGB(223, 232, 255),
        OnAccent     = Color3.new(1, 1, 1),
        PrimaryText  = Color3.fromRGB(22, 26, 36),
        MutedText    = Color3.fromRGB(84, 92, 108),
        QuietText    = Color3.fromRGB(128, 136, 152),
        Border       = Color3.fromRGB(206, 205, 198),
        Success      = Color3.fromRGB(22, 163, 74),
        Warning      = Color3.fromRGB(202, 138, 4),
        Danger       = Color3.fromRGB(214, 52, 62),
        White        = Color3.new(1, 1, 1),
        RightBg      = Color3.fromRGB(244, 243, 239),
        SegmentedBg  = Color3.fromRGB(228, 227, 221),
        GradA        = Color3.fromRGB(226, 234, 255),
        GradB        = Color3.fromRGB(245, 244, 240),
        GradC        = Color3.fromRGB(219, 228, 248),
        IsLight      = true,
    },
}

local themeOrder = { "Violet", "Midnight", "Amber", "Crimson", "Obsidian", "Alabaster" }
local themeDisplayNames = {
    Violet    = "Obsidian Violet",
    Midnight  = "Midnight Frost",
    Amber     = "Ember Amber",
    Crimson   = "Crimson Velvet",
    Obsidian  = "Obsidian Stealth",
    Alabaster = "Alabaster Frost",
}

local LEGACY_THEME_MAP = {
    Dark         = "Violet",
    White        = "Alabaster",
    Blue         = "Midnight",
    MidnightBlue = "Midnight",
    Red          = "Crimson",
    CursorBlack  = "Obsidian",
    Purple       = "Violet",
}

local function resolveThemeName(name)
    if Themes[name] then return name end
    if LEGACY_THEME_MAP[name] and Themes[LEGACY_THEME_MAP[name]] then
        return LEGACY_THEME_MAP[name]
    end
    return "Violet"
end

local function deriveHighContrastPalette(basePreset)
    local out = {}
    for k, v in pairs(basePreset) do out[k] = v end
    if basePreset.IsLight then
        out.Background   = Color3.fromRGB(248, 248, 245)
        out.RightBg      = out.Background
        out.Sidebar      = Color3.fromRGB(236, 236, 231)
        out.Panel        = Color3.fromRGB(255, 255, 255)
        out.PanelRaised  = Color3.fromRGB(244, 244, 240)
        out.PrimaryText  = Color3.fromRGB(9, 11, 16)
        out.MutedText    = Color3.fromRGB(36, 42, 54)
        out.QuietText    = Color3.fromRGB(64, 72, 88)
        out.Border       = Color3.fromRGB(72, 78, 94)
        out.Accent       = Color3.fromRGB(29, 72, 224)
        out.AccentHover  = Color3.fromRGB(20, 56, 188)
        out.OnAccent     = Color3.new(1, 1, 1)
    else
        local black = Color3.new(0, 0, 0)
        local white = Color3.new(1, 1, 1)
        out.Background   = basePreset.Background:Lerp(black, 0.35)
        out.RightBg      = out.Background
        out.Sidebar      = basePreset.Sidebar:Lerp(black, 0.28)
        out.Panel        = basePreset.Panel:Lerp(black, 0.16)
        out.PanelRaised  = basePreset.PanelRaised:Lerp(white, 0.06)
        out.SegmentedBg  = basePreset.SegmentedBg:Lerp(black, 0.3)
        out.PrimaryText  = white
        out.MutedText    = white:Lerp(out.Background, 0.16)
        out.QuietText    = white:Lerp(out.Background, 0.28)
        out.Border       = basePreset.Border:Lerp(white, 0.42)
        out.Accent       = basePreset.Accent:Lerp(white, 0.18)
        out.AccentHover  = basePreset.AccentHover:Lerp(white, 0.24)
        out.Danger       = Color3.fromRGB(255, 128, 128)
        out.Success      = Color3.fromRGB(110, 242, 158)
        out.Warning      = Color3.fromRGB(255, 212, 82)
    end
    return out
end
