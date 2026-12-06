--============================================================
--// UNIFIED THEME, SURFACE, ICON & ACCESSIBILITY ENGINE
--============================================================
local ThemeEngine = {
    CurrentThemeName = "Violet",
    AppliedThemeName = "Violet",
    DebugLoggingEnabled = false,
}

local RuntimeDiagnostics = {
    ThemeSwitchCount = 0,
    LastThemeSwitch = "Initial theme: " .. ThemeEngine.CurrentThemeName,
    LastThemeColorUpdates = 0,
    LastError = "None",
    LastLog = "UI boot sequence started",
    ThemeDebugLabel = nil,
    ThemeTransitionOverlay = nil,
    ThemeTransitionToken = 0,
    ThemeSaveToken = 0,
    ActiveThemeTween = nil,
    ActiveThemeConnection = nil,
    ActiveThemeProgress = nil,
    ActiveThemeObjectTweens = nil,
    Dragging = false,
    EffortSliderDragging = false,
    DragPointerType = nil,
    DragStartPointer = Vector2.new(0, 0),
    DragStartAbsolute = Vector2.new(0, 0),
    DragStartPosition = UDim2.new(),
    DragTargetPos = UDim2.new(),
}
ThemeEngine.RuntimeDiagnostics = RuntimeDiagnostics

local ThemeDebug = {
    History = {}, LastMisses = {}, TotalUpdates = 0, TotalMisses = 0,
    LastScan = nil, LastRoleRecoveries = 0, LastRoleDrops = 0,
}
ThemeEngine.ThemeDebug = ThemeDebug
_G.ThemeDebug = ThemeDebug

local function pathOf(obj)
    local parts = { obj.ClassName, obj.Name }
    local cur = obj
    while cur and cur.Parent and cur.Parent ~= playerGui do
        cur = cur.Parent
        table.insert(parts, 1, cur.Name)
    end
    return table.concat(parts, " > ")
end
ThemeEngine.pathOf = pathOf

local function debugTrace(level, message)
    if not ThemeEngine.DebugLoggingEnabled then return end
    local line = ("[Dr4gonik Hub][%s] %s"):format(tostring(level), tostring(message))
    RuntimeDiagnostics.LastLog = line
    if level == "ERROR" or level == "WARN" then
        warn(line)
        if level == "ERROR" then RuntimeDiagnostics.LastError = tostring(message) end
    else
        print(line)
    end
end
ThemeEngine.debugTrace = debugTrace

local Theme = {}
local function resolveFontEnum(primary, fallback)
    local ok, val = pcall(function() return Enum.Font[primary] end)
    return (ok and val) or fallback
end
Theme.Font       = resolveFontEnum("BuilderSans", Enum.Font.Gotham)
Theme.FontMedium = resolveFontEnum("BuilderSansMedium", Enum.Font.GothamMedium)
Theme.FontBold   = resolveFontEnum("BuilderSansBold", Enum.Font.GothamBold)
Theme.FontCode   = resolveFontEnum("RobotoMono", Enum.Font.Code)
ThemeEngine.Theme = Theme

for k, v in pairs(Themes[ThemeEngine.CurrentThemeName]) do Theme[k] = v end

local SPACE  = { xs = 4, sm = 8, md = 12, lg = 16, xl = 24 }
local RADIUS = { sm = 8, md = 10, lg = 14, xl = 18 }
ThemeEngine.SPACE = SPACE
ThemeEngine.RADIUS = RADIUS

function ThemeEngine.applyThemePreset(name, highContrast)
    local resolved = resolveThemeName(name)
    local base = Themes[resolved]
    if not base then return false end
    local effective = highContrast and deriveHighContrastPalette(base) or base
    for key, value in pairs(effective) do
        Theme[key] = value
    end
    ThemeEngine.CurrentThemeName = resolved
    ThemeEngine.AppliedThemeName = resolved
    RuntimeDiagnostics.LastThemeSwitch = "Initial theme: " .. resolved
    return true
end

--============================================================
--// ACCESSIBILITY & MOTION HELPERS
--============================================================
local GuiService = game:GetService("GuiService")
local ThemeRoleRegistry = setmetatable({}, { __mode = "k" })
local ThemeGradientRoleRegistry = setmetatable({}, { __mode = "k" })
local ThemeTextRegistry = setmetatable({}, { __mode = "k" })
local SurfaceRegistry = setmetatable({}, { __mode = "k" })
local ActiveColorTweens = setmetatable({}, { __mode = "k" })
local ConnectionMaid = {}

ThemeEngine.ThemeRoleRegistry = ThemeRoleRegistry
ThemeEngine.SurfaceRegistry = SurfaceRegistry
ThemeEngine.OnThemeChangedCallbacks = {}
ThemeEngine.OnAccessibilityChangedCallbacks = {}

function ThemeEngine.trackConnection(conn)
    if conn then ConnectionMaid[#ConnectionMaid + 1] = conn end
    return conn
end
function ThemeEngine.disconnectAll()
    for _, conn in ipairs(ConnectionMaid) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(ConnectionMaid)
end

function ThemeEngine.onThemeChanged(fn)
    if type(fn) == "function" then
        ThemeEngine.OnThemeChangedCallbacks[#ThemeEngine.OnThemeChangedCallbacks + 1] = fn
    end
end
function ThemeEngine.onAccessibilityChanged(fn)
    if type(fn) == "function" then
        ThemeEngine.OnAccessibilityChangedCallbacks[#ThemeEngine.OnAccessibilityChangedCallbacks + 1] = fn
    end
end

local function isReducedMotion()
    if type(AI) == "table" and AI.ReducedMotion == true then return true end
    local ok, v = pcall(function() return GuiService.ReducedMotionEnabled end)
    return ok and v == true
end
ThemeEngine.isReducedMotion = isReducedMotion

local PREFERRED_TEXT_MAP = {
    Medium  = 1.0,
    Large   = 1.14,
    Larger  = 1.24,
    Largest = 1.34,
}
function ThemeEngine.getTextScaleFactor()
    local mode = (type(AI) == "table" and AI.TextScaleMode) or "Auto"
    if mode ~= "Auto" then
        local num = tonumber(mode)
        if num then return math.clamp(num, 0.8, 1.4) end
    end
    local ok, pref = pcall(function() return GuiService.PreferredTextSize end)
    if ok and pref then
        return PREFERRED_TEXT_MAP[pref.Name] or 1.0
    end
    return 1.0
end

function ThemeEngine.scaleTextSize(baseSize)
    local b = tonumber(baseSize) or 13
    return math.clamp(math.floor(b * ThemeEngine.getTextScaleFactor() + 0.5), 9, 36)
end

function ThemeEngine.refreshTextScaling()
    local factor = ThemeEngine.getTextScaleFactor()
    for inst, meta in pairs(ThemeTextRegistry) do
        if inst and inst.Parent then
            inst.TextSize = math.clamp(math.floor(meta.baseSize * factor + 0.5), 9, 36)
        end
    end
end

--============================================================
--// COLOR ROLE LOOKUP & BASE CONSTRUCTORS
--============================================================
local THEME_KEY_PRIORITY = {
    BackgroundColor3     = { "Background", "Sidebar", "Panel", "PanelRaised", "Hover", "Selected", "Accent", "AccentHover", "AccentSoft", "RightBg", "SegmentedBg", "Danger", "Success", "Warning", "White" },
    TextColor3           = { "PrimaryText", "MutedText", "QuietText", "OnAccent", "Accent", "AccentHover", "Danger", "Success", "Warning", "White" },
    ImageColor3          = { "MutedText", "PrimaryText", "QuietText", "OnAccent", "Accent", "AccentHover", "White", "Danger", "Success", "Warning" },
    PlaceholderColor3    = { "QuietText", "MutedText", "PrimaryText" },
    ScrollBarImageColor3 = { "Border", "MutedText", "QuietText" },
    BorderColor3         = { "Border", "Accent", "Danger" },
    TextStrokeColor3     = { "Border", "Accent", "Danger", "PrimaryText", "White" },
    Color                = { "Accent", "AccentHover", "AccentSoft", "Border", "Danger", "Success", "Warning", "MutedText", "QuietText", "PrimaryText", "White", "GradA", "GradB", "GradC" },
}

local THEME_COLOR_KEY_FALLBACK = {}
for key, value in pairs(Themes.Violet) do
    if typeof(value) == "Color3" then
        THEME_COLOR_KEY_FALLBACK[#THEME_COLOR_KEY_FALLBACK + 1] = key
    end
end
table.sort(THEME_COLOR_KEY_FALLBACK)

local function themeKeyForColor(c, propName, sourceTheme)
    if typeof(c) ~= "Color3" then return nil end
    sourceTheme = sourceTheme or Theme
    local priority = THEME_KEY_PRIORITY[propName]
    if priority then
        for _, key in ipairs(priority) do
            if sourceTheme[key] == c then return key end
        end
    end
    for _, key in ipairs(THEME_COLOR_KEY_FALLBACK) do
        if sourceTheme[key] == c then return key end
    end
    return nil
end

local ThemeColorProperties = {
    BackgroundColor3 = true, TextColor3 = true, ImageColor3 = true, Color = true,
    PlaceholderColor3 = true, ScrollBarImageColor3 = true, BorderColor3 = true,
    TextStrokeColor3 = true,
}

local function registerRole(inst, propName, roleName)
    if not inst or not propName or not roleName then return end
    local roles = ThemeRoleRegistry[inst]
    if not roles then
        roles = {}
        ThemeRoleRegistry[inst] = roles
    end
    roles[propName] = roleName
end
ThemeEngine.registerRole = registerRole

local function create(className, props, parent)
    local inst = Instance.new(className)
    local isText = className == "TextLabel" or className == "TextButton" or className == "TextBox"
    local baseTextSize = isText and props and tonumber(props.TextSize) or nil
    for k, v in pairs(props or {}) do
        if k == "TextSize" and baseTextSize then
            inst.TextSize = ThemeEngine.scaleTextSize(baseTextSize)
        else
            local ok, err = pcall(function() inst[k] = v end)
            if not ok then
                debugTrace("WARN", ("Could not set %s.%s: %s"):format(className, tostring(k), tostring(err)))
            end
        end
    end
    if baseTextSize then
        ThemeTextRegistry[inst] = { baseSize = baseTextSize }
    end
    local roles = {}
    for propName in pairs(ThemeColorProperties) do
        local value = props and props[propName]
        if typeof(value) == "Color3" then
            local role = themeKeyForColor(value, propName, Theme)
            if role then roles[propName] = role end
        end
    end
    if next(roles) then ThemeRoleRegistry[inst] = roles end
    if inst:IsA("UIGradient") and props and typeof(props.Color) == "ColorSequence" then
        local gradientRoles = {}
        for index, keypoint in ipairs(props.Color.Keypoints) do
            local role = themeKeyForColor(keypoint.Value, "Color", Theme)
            if role then gradientRoles[index] = role end
        end
        if next(gradientRoles) then
            ThemeGradientRoleRegistry[inst] = { roles = gradientRoles, keypointCount = #props.Color.Keypoints }
        end
    end
    if parent then inst.Parent = parent end
    return inst
end

local function removeTrackedColorTween(instance, record)
    local records = ActiveColorTweens[instance]
    if not records then return end
    for index = #records, 1, -1 do
        if records[index] == record then table.remove(records, index); break end
    end
    if #records == 0 then ActiveColorTweens[instance] = nil end
end

local function cancelColorProps(instance, goals)
    local records = ActiveColorTweens[instance]
    if not records then return end
    for i = #records, 1, -1 do
        local rec = records[i]
        for prop in pairs(goals) do
            if rec.properties[prop] then
                pcall(function() rec.tween:Cancel() end)
                break
            end
        end
    end
end

local function tween(instance, goals, duration, style, direction)
    if not instance or not instance.Parent then return nil end
    cancelColorProps(instance, goals)
    if isReducedMotion() then
        for k, v in pairs(goals) do
            pcall(function() instance[k] = v end)
        end
        return nil
    end
    local info = TweenInfo.new(duration or 0.18, style or Enum.EasingStyle.Quart, direction or Enum.EasingDirection.Out)
    local anim = TweenService:Create(instance, info, goals)
    local properties = {}
    for property in pairs(goals) do
        if ThemeColorProperties[property] then properties[property] = true end
    end
    if next(properties) then
        local record = { tween = anim, properties = properties }
        local records = ActiveColorTweens[instance]
        if not records then records = {}; ActiveColorTweens[instance] = records end
        records[#records + 1] = record
        anim.Completed:Connect(function() removeTrackedColorTween(instance, record) end)
    end
    anim:Play()
    return anim
end

local function corner(parent, radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end
local function stroke(parent, color, thickness, transparency)
    return create("UIStroke", {
        Color = color or Theme.Border,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end
local function padding(parent, l, r, t, b)
    return create("UIPadding", {
        PaddingLeft = UDim.new(0, l or 0), PaddingRight = UDim.new(0, r or 0),
        PaddingTop = UDim.new(0, t or 0), PaddingBottom = UDim.new(0, b or 0),
    }, parent)
end
local function viewportSize()
    local cam = workspace.CurrentCamera
    return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

ThemeEngine.create = create
ThemeEngine.tween = tween
ThemeEngine.corner = corner
ThemeEngine.stroke = stroke
ThemeEngine.padding = padding
ThemeEngine.viewportSize = viewportSize

--============================================================
--// UNIFIED GLASS & SOLID SURFACE ENGINE
--============================================================
local function isGlassTransparent()
    -- High Contrast always renders flat, opaque base colors: no glass, gradients, or blur.
    if type(AI) == "table" and AI.HighContrast == true then return false end
    return type(AI) ~= "table" or AI.GlassTransparency ~= false
end
ThemeEngine.isGlassTransparent = isGlassTransparent

local SURFACE_SPECS = {
    root = {
        glassTrans = 0.08, solidTrans = 0, role = "Background",
        rimGlassDark = 0.42, rimGlassLight = 0.32, rimSolid = 0.15,
    },
    rail = {
        glassTrans = 0.34, solidTrans = 0, role = "Sidebar",
        rimGlassDark = 0.80, rimGlassLight = 0.52, rimSolid = 0.30,
    },
    card = {
        glassTrans = 0.24, solidTrans = 0, role = "Panel",
        rimGlassDark = 0.84, rimGlassLight = 0.58, rimSolid = 0.32,
    },
    well = {
        glassTrans = 0.28, solidTrans = 0, role = "PanelRaised",
        rimGlassDark = 0.82, rimGlassLight = 0.55, rimSolid = 0.28,
    },
    segmented = {
        glassTrans = 0.32, solidTrans = 0, role = "SegmentedBg",
        rimGlassDark = 0.82, rimGlassLight = 0.55, rimSolid = 0.28,
    },
    popup = {
        glassTrans = 0.08, solidTrans = 0, role = "PanelRaised",
        rimGlassDark = 0.74, rimGlassLight = 0.46, rimSolid = 0.14,
    },
    pill = {
        glassTrans = 0.46, solidTrans = 0, role = "PanelRaised",
        rimGlassDark = 0.85, rimGlassLight = 0.58, rimSolid = 0.35,
    },
    bubbleUser = {
        glassTrans = 0.12, solidTrans = 0, role = "AccentSoft",
        rimGlassDark = 0.36, rimGlassLight = 0.28, rimSolid = 0.22, rimRole = "Accent",
    },
    bubbleBot = {
        glassTrans = 0.20, solidTrans = 0, role = "Panel",
        rimGlassDark = 0.78, rimGlassLight = 0.54, rimSolid = 0.30,
    },
}

local function applySurfaceInstance(obj, specMeta)
    if not obj or not obj.Parent then return end
    local spec = SURFACE_SPECS[specMeta.tier] or SURFACE_SPECS.card
    local glass = isGlassTransparent()
    local highContrast = type(AI) == "table" and AI.HighContrast == true
    local role = specMeta.roleOverride or spec.role

    if specMeta.tier == "root" then
        if glass then
            obj.BackgroundColor3 = Color3.new(1, 1, 1)
            obj.BackgroundTransparency = highContrast and 0.03 or spec.glassTrans
        else
            obj.BackgroundColor3 = Theme[role] or Theme.Background
            obj.BackgroundTransparency = 0
        end
        if specMeta.backdropGradient then
            specMeta.backdropGradient.Enabled = glass
            if glass then
                specMeta.backdropGradient.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Theme.GradA),
                    ColorSequenceKeypoint.new(0.55, Theme.GradB),
                    ColorSequenceKeypoint.new(1, Theme.GradC),
                })
            end
        end
    else
        obj.BackgroundColor3 = Theme[role] or Theme.Panel
        if specMeta.hiddenWhenIdle then
            -- Surfaces that start transparent until hovered/selected only switch color role
        else
            obj.BackgroundTransparency = glass and (highContrast and math.max(0.06, spec.glassTrans - 0.14) or spec.glassTrans) or spec.solidTrans
        end
    end

    if specMeta.stroke then
        local st = specMeta.stroke
        if spec.rimRole then
            st.Color = Theme[spec.rimRole] or Theme.Accent
            registerRole(st, "Color", spec.rimRole)
        elseif glass and not highContrast then
            st.Color = Theme.IsLight and Theme.Border or Theme.White
            registerRole(st, "Color", Theme.IsLight and "Border" or "White")
        else
            st.Color = Theme.Border
            registerRole(st, "Color", "Border")
        end
        local baseT = glass and (Theme.IsLight and spec.rimGlassLight or spec.rimGlassDark) or spec.rimSolid
        if highContrast then
            st.Thickness = specMeta.tier == "root" and 2 or 1.5
            st.Transparency = glass and math.min(baseT, 0.25) or 0
        else
            st.Thickness = 1
            st.Transparency = baseT
        end
        if specMeta.rimGradient then
            specMeta.rimGradient.Enabled = glass and not highContrast
        end
    end
end

function ThemeEngine.registerSurface(obj, tier, opts)
    opts = opts or {}
    local spec = SURFACE_SPECS[tier] or SURFACE_SPECS.card
    local role = opts.role or spec.role
    if tier ~= "root" then
        registerRole(obj, "BackgroundColor3", role)
    end
    local st = opts.stroke
    if not st and opts.withRim ~= false then
        st = create("UIStroke", {
            Name = "SurfaceStroke",
            Color = Theme.Border,
            Thickness = 1,
            Transparency = 0.5,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, obj)
    end
    local rimGrad = opts.rimGradient
    if st and opts.withRimGradient and not rimGrad then
        rimGrad = Instance.new("UIGradient")
        rimGrad.Name = "SurfaceRimGradient"
        rimGrad.Rotation = 90
        rimGrad.Transparency = NumberSequence.new(0, 0.72)
        rimGrad.Parent = st
    end
    local meta = {
        tier = tier,
        roleOverride = opts.role,
        stroke = st,
        rimGradient = rimGrad,
        backdropGradient = opts.backdropGradient,
        hiddenWhenIdle = opts.hiddenWhenIdle == true,
    }
    SurfaceRegistry[obj] = meta
    applySurfaceInstance(obj, meta)
    return st
end

function ThemeEngine.refreshAllSurfaces()
    for obj, meta in pairs(SurfaceRegistry) do
        if obj and obj.Parent then
            applySurfaceInstance(obj, meta)
        end
    end
end

--============================================================
--// GAMEPAD SELECTION RING
--============================================================
local selectionTemplate
local function getSelectionObject()
    if selectionTemplate and selectionTemplate.Parent then return selectionTemplate end
    local box = Instance.new("Frame")
    box.Name = "ThemeFocusRing"
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, RADIUS.md)
    c.Parent = box
    local s = Instance.new("UIStroke")
    s.Color = Theme.Accent
    s.Thickness = 2
    s.Transparency = 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = box
    registerRole(s, "Color", "Accent")
    selectionTemplate = box
    return box
end

function ThemeEngine.makeSelectable(guiObj, selectable)
    if not guiObj or not guiObj:IsA("GuiObject") then return end
    guiObj.Selectable = selectable ~= false
    if guiObj.Selectable then
        pcall(function() guiObj.SelectionImageObject = getSelectionObject() end)
    end
end

--============================================================
--// SHARP VECTOR GEOMETRIC ICON SYSTEM (NO ASSET IDS)
--============================================================
local Icons = {}
ThemeEngine.Icons = Icons

local function makeBar(parent, size, pos, rot, colorRole, zIndex, radius)
    return create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = pos or UDim2.fromScale(0.5, 0.5),
        Size = size,
        Rotation = rot or 0,
        BackgroundColor3 = Theme[colorRole or "MutedText"] or Theme.MutedText,
        BorderSizePixel = 0,
        ZIndex = zIndex or 8,
    }, parent)
end

local function makeRing(parent, size, pos, thickness, colorRole, zIndex, cornerPx)
    local ring = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = pos or UDim2.fromScale(0.5, 0.5),
        Size = size,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = zIndex or 8,
    }, parent)
    corner(ring, cornerPx or 99)
    stroke(ring, Theme[colorRole or "MutedText"] or Theme.MutedText, thickness or 1.6, 0)
    return ring
end

function Icons.build(name, parent, opts)
    opts = opts or {}
    local sz = opts.size or 16
    local role = opts.colorRole or "MutedText"
    local z = opts.zIndex or 8
    local strokeW = math.max(1.5, math.floor(sz * 0.11 * 10 + 0.5) / 10)

    local host = create("Frame", {
        Name = "Icon_" .. tostring(name),
        AnchorPoint = opts.centered ~= false and Vector2.new(0.5, 0.5) or Vector2.new(0, 0),
        Position = opts.position or (opts.centered ~= false and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 0, 0, 0)),
        Size = UDim2.fromOffset(sz, sz),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = z,
    }, parent)

    if name == "hub" then
        local d = math.max(7, math.floor(sz * 0.52))
        local diamond = create("Frame", {
            Name = "GlyphDiamond", AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(d, d),
            BackgroundTransparency = 1, BorderSizePixel = 0, Rotation = 45, ZIndex = z + 1,
        }, host)
        corner(diamond, math.max(1, math.floor(sz * 0.1)))
        stroke(diamond, Theme[role], math.max(1.3, sz * 0.085), 0)
        local slash = makeBar(host, UDim2.fromOffset(sz * 0.68, math.max(1.6, sz * 0.1)), UDim2.fromScale(0.5, 0.5), -45, role, z + 2)
        corner(slash, 2)
    elseif name == "menu" then
        local w = math.floor(sz * 0.72)
        local h = math.max(1.6, strokeW)
        corner(makeBar(host, UDim2.fromOffset(w, h), UDim2.new(0.5, 0, 0.28, 0), 0, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(math.floor(w * 0.78), h), UDim2.new(0.5, -math.floor(w * 0.11), 0.5, 0), 0, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(w, h), UDim2.new(0.5, 0, 0.72, 0), 0, role, z + 1), 2)
    elseif name == "search" then
        local d = math.floor(sz * 0.52)
        makeRing(host, UDim2.fromOffset(d, d), UDim2.new(0.42, 0, 0.42, 0), strokeW, role, z + 1, 99)
        local stem = makeBar(host, UDim2.fromOffset(math.floor(sz * 0.34), strokeW), UDim2.new(0.71, 0, 0.71, 0), 45, role, z + 1)
        corner(stem, 2)
    elseif name == "folder" then
        local tab = makeBar(host, UDim2.fromOffset(math.floor(sz * 0.38), math.max(2, math.floor(sz * 0.16))), UDim2.new(0.32, 0, 0.25, 0), 0, role, z + 1)
        corner(tab, 2)
        makeRing(host, UDim2.fromOffset(math.floor(sz * 0.78), math.floor(sz * 0.56)), UDim2.new(0.5, 0, 0.56, 0), strokeW, role, z + 1, 3)
    elseif name == "plus" then
        local len = math.floor(sz * 0.68)
        corner(makeBar(host, UDim2.fromOffset(len, strokeW), UDim2.fromScale(0.5, 0.5), 0, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(strokeW, len), UDim2.fromScale(0.5, 0.5), 0, role, z + 1), 2)
    elseif name == "close" then
        local len = math.floor(sz * 0.72)
        corner(makeBar(host, UDim2.fromOffset(len, strokeW), UDim2.fromScale(0.5, 0.5), 45, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(len, strokeW), UDim2.fromScale(0.5, 0.5), -45, role, z + 1), 2)
    elseif name == "minimize" then
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.62), strokeW), UDim2.new(0.5, 0, 0.54, 0), 0, role, z + 1), 2)
    elseif name == "maximize" then
        makeRing(host, UDim2.fromOffset(math.floor(sz * 0.58), math.floor(sz * 0.58)), UDim2.fromScale(0.5, 0.5), strokeW, role, z + 1, 3)
    elseif name == "chevronLeft" or name == "chevronRight" or name == "chevronDown" or name == "chevronUp" then
        local arm = math.floor(sz * 0.40)
        if name == "chevronLeft" then
            corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.46, 0, 0.37, 0), -45, role, z + 1), 2)
            corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.46, 0, 0.63, 0), 45, role, z + 1), 2)
        elseif name == "chevronRight" then
            corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.54, 0, 0.37, 0), 45, role, z + 1), 2)
            corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.54, 0, 0.63, 0), -45, role, z + 1), 2)
        elseif name == "chevronDown" then
            corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.37, 0, 0.52, 0), 45, role, z + 1), 2)
            corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.63, 0, 0.52, 0), -45, role, z + 1), 2)
        else
            corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.37, 0, 0.48, 0), -45, role, z + 1), 2)
            corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.63, 0, 0.48, 0), 45, role, z + 1), 2)
        end
    elseif name == "send" then
        local stem = makeBar(host, UDim2.fromOffset(strokeW, math.floor(sz * 0.62)), UDim2.new(0.5, 0, 0.54, 0), 0, role, z + 1)
        corner(stem, 2)
        local wing = math.floor(sz * 0.38)
        corner(makeBar(host, UDim2.fromOffset(wing, strokeW), UDim2.new(0.37, 0, 0.34, 0), -45, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(wing, strokeW), UDim2.new(0.63, 0, 0.34, 0), 45, role, z + 1), 2)
    elseif name == "stop" then
        local sq = makeBar(host, UDim2.fromOffset(math.floor(sz * 0.52), math.floor(sz * 0.52)), UDim2.fromScale(0.5, 0.5), 0, role, z + 1)
        corner(sq, 3)
    elseif name == "more" then
        local dot = math.max(2, math.floor(sz * 0.16))
        corner(makeBar(host, UDim2.fromOffset(dot, dot), UDim2.new(0.24, 0, 0.5, 0), 0, role, z + 1), 99)
        corner(makeBar(host, UDim2.fromOffset(dot, dot), UDim2.new(0.50, 0, 0.5, 0), 0, role, z + 1), 99)
        corner(makeBar(host, UDim2.fromOffset(dot, dot), UDim2.new(0.76, 0, 0.5, 0), 0, role, z + 1), 99)
    elseif name == "effort" then
        local d = math.floor(sz * 0.54)
        local outer = makeRing(host, UDim2.fromOffset(d, d), UDim2.fromScale(0.5, 0.5), strokeW, role, z + 1, 2)
        outer.Rotation = 45
        local core = makeBar(host, UDim2.fromOffset(math.max(3, math.floor(sz * 0.24)), math.max(3, math.floor(sz * 0.24))), UDim2.fromScale(0.5, 0.5), 45, role, z + 2)
        corner(core, 1)
    elseif name == "scripts" then
        local w = math.floor(sz * 0.68)
        makeRing(host, UDim2.fromOffset(w, math.floor(sz * 0.58)), UDim2.new(0.5, 0, 0.46, 0), strokeW, role, z + 1, 3)
        corner(makeBar(host, UDim2.fromOffset(math.floor(w * 0.55), strokeW), UDim2.new(0.5, 0, 0.46, 0), 0, role, z + 2), 2)
        corner(makeBar(host, UDim2.fromOffset(math.floor(w * 0.72), strokeW), UDim2.new(0.5, 0, 0.84, 0), 0, role, z + 1), 2)
    elseif name == "chat" then
        makeRing(host, UDim2.fromOffset(math.floor(sz * 0.76), math.floor(sz * 0.58)), UDim2.new(0.5, 0, 0.45, 0), strokeW, role, z + 1, 4)
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.42), strokeW), UDim2.new(0.48, 0, 0.45, 0), 0, role, z + 2), 2)
        local tail = makeBar(host, UDim2.fromOffset(math.floor(sz * 0.24), strokeW), UDim2.new(0.32, 0, 0.78, 0), -45, role, z + 1)
        corner(tail, 2)
    elseif name == "code" then
        local arm = math.floor(sz * 0.34)
        corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.32, 0, 0.38, 0), 45, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.32, 0, 0.58, 0), -45, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.34), strokeW), UDim2.new(0.68, 0, 0.68, 0), 0, role, z + 1), 2)
    elseif name == "settings" then
        makeRing(host, UDim2.fromOffset(math.floor(sz * 0.64), math.floor(sz * 0.64)), UDim2.fromScale(0.5, 0.5), strokeW, role, z + 1, 99)
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.24), math.floor(sz * 0.24)), UDim2.fromScale(0.5, 0.5), 0, role, z + 2), 99)
    elseif name == "copy" then
        local box = math.floor(sz * 0.52)
        makeRing(host, UDim2.fromOffset(box, box), UDim2.new(0.60, 0, 0.40, 0), strokeW, role, z + 1, 2)
        makeRing(host, UDim2.fromOffset(box, box), UDim2.new(0.40, 0, 0.60, 0), strokeW, role, z + 2, 2)
    elseif name == "play" then
        local arm = math.floor(sz * 0.44)
        corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.56, 0, 0.36, 0), 40, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.56, 0, 0.64, 0), -40, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(strokeW, math.floor(sz * 0.56)), UDim2.new(0.32, 0, 0.5, 0), 0, role, z + 1), 2)
    elseif name == "check" then
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.30), strokeW), UDim2.new(0.33, 0, 0.58, 0), 45, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.56), strokeW), UDim2.new(0.60, 0, 0.46, 0), -45, role, z + 1), 2)
    elseif name == "filter" then
        local h = math.max(1.5, strokeW)
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.76), h), UDim2.new(0.5, 0, 0.28, 0), 0, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.52), h), UDim2.new(0.5, 0, 0.50, 0), 0, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.28), h), UDim2.new(0.5, 0, 0.72, 0), 0, role, z + 1), 2)
    elseif name == "mute" or name == "bell" then
        makeRing(host, UDim2.fromOffset(math.floor(sz * 0.54), math.floor(sz * 0.56)), UDim2.new(0.5, 0, 0.46, 0), strokeW, role, z + 1, 5)
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.68), strokeW), UDim2.new(0.5, 0, 0.74, 0), 0, role, z + 1), 2)
        if name == "mute" then
            corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.84), strokeW), UDim2.fromScale(0.5, 0.5), -45, "Danger", z + 3), 2)
        end
    elseif name == "jumpDown" then
        corner(makeBar(host, UDim2.fromOffset(strokeW, math.floor(sz * 0.58)), UDim2.new(0.5, 0, 0.44, 0), 0, role, z + 1), 2)
        local arm = math.floor(sz * 0.36)
        corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.38, 0, 0.64, 0), 45, role, z + 1), 2)
        corner(makeBar(host, UDim2.fromOffset(arm, strokeW), UDim2.new(0.62, 0, 0.64, 0), -45, role, z + 1), 2)
    elseif name == "warning" then
        local d = math.floor(sz * 0.62)
        local diamond = makeRing(host, UDim2.fromOffset(d, d), UDim2.fromScale(0.5, 0.5), strokeW, role, z + 1, 3)
        diamond.Rotation = 45
        corner(makeBar(host, UDim2.fromOffset(strokeW, math.floor(sz * 0.28)), UDim2.new(0.5, 0, 0.42, 0), 0, role, z + 2), 2)
        corner(makeBar(host, UDim2.fromOffset(strokeW, strokeW), UDim2.new(0.5, 0, 0.66, 0), 0, role, z + 2), 99)
    elseif name == "trash" then
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.72), strokeW), UDim2.new(0.5, 0, 0.28, 0), 0, role, z + 1), 2)
        makeRing(host, UDim2.fromOffset(math.floor(sz * 0.52), math.floor(sz * 0.48)), UDim2.new(0.5, 0, 0.58, 0), strokeW, role, z + 1, 2)
    elseif name == "accessibility" then
        makeRing(host, UDim2.fromOffset(math.floor(sz * 0.72), math.floor(sz * 0.72)), UDim2.fromScale(0.5, 0.5), strokeW, role, z + 1, 99)
        corner(makeBar(host, UDim2.fromOffset(math.floor(sz * 0.38), strokeW), UDim2.new(0.5, 0, 0.44, 0), 0, role, z + 2), 2)
        corner(makeBar(host, UDim2.fromOffset(strokeW, math.floor(sz * 0.34)), UDim2.new(0.5, 0, 0.54, 0), 0, role, z + 2), 2)
    end

    return host
end

function Icons.recolor(host, role)
    if not host then return end
    local target = Theme[role] or Theme.MutedText
    for _, desc in ipairs(host:GetDescendants()) do
        if desc:IsA("Frame") and desc.BackgroundTransparency < 1 then
            desc.BackgroundColor3 = target
            registerRole(desc, "BackgroundColor3", role)
        elseif desc:IsA("UIStroke") then
            desc.Color = target
            registerRole(desc, "Color", role)
        end
    end
end

--============================================================
--// INTERACTIVE BUTTON HELPERS
--============================================================
local function bindSoftButton(button, hoverProps, hoverScale)
    hoverScale = hoverScale or 1.03
    local scale = create("UIScale", { Scale = 1 }, button)
    local resting, hoveringProps = {}, {}
    for propName in pairs(hoverProps or {}) do
        local current = button[propName]
        local themeKey = themeKeyForColor(current, propName, Theme)
        resting[propName] = { value = current, themeKey = themeKey }
        if themeKey then registerRole(button, propName, themeKey) end
        local hoverValue = hoverProps[propName]
        hoveringProps[propName] = { value = hoverValue, themeKey = themeKeyForColor(hoverValue, propName, Theme) }
    end
    local function computeGoals(source)
        local goals = {}
        for propName, data in pairs(source) do
            goals[propName] = (data.themeKey and Theme[data.themeKey]) or data.value
        end
        return goals
    end
    local hovering = false
    button.MouseEnter:Connect(function()
        hovering = true
        tween(scale, { Scale = hoverScale }, 0.14, Enum.EasingStyle.Quart)
        tween(button, computeGoals(hoveringProps), 0.14)
    end)
    button.MouseLeave:Connect(function()
        hovering = false
        tween(scale, { Scale = 1 }, 0.14)
        tween(button, computeGoals(resting), 0.14)
    end)
    button.MouseButton1Down:Connect(function()
        tween(scale, { Scale = 0.95 }, 0.06, Enum.EasingStyle.Quad)
    end)
    button.MouseButton1Up:Connect(function()
        tween(scale, { Scale = hovering and hoverScale or 1 }, 0.12, Enum.EasingStyle.Quart)
    end)
    button.SelectionGained:Connect(function()
        tween(scale, { Scale = hoverScale }, 0.12, Enum.EasingStyle.Quart)
    end)
    button.SelectionLost:Connect(function()
        tween(scale, { Scale = 1 }, 0.12)
    end)
    ThemeEngine.makeSelectable(button, true)
    return scale
end
ThemeEngine.bindSoftButton = bindSoftButton

function ThemeEngine.createIconButton(parent, opts)
    opts = opts or {}
    local sz = opts.size or 30
    local btn = create("TextButton", {
        Name = opts.name or "IconButton",
        Size = UDim2.fromOffset(sz, sz),
        BackgroundColor3 = Theme[opts.bgRole or "PanelRaised"],
        BackgroundTransparency = opts.idleTransparency or 0.45,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = opts.order or 1,
        ZIndex = opts.zIndex or 8,
    }, parent)
    corner(btn, opts.radius or RADIUS.sm)
    ThemeEngine.registerSurface(btn, "pill", {
        role = opts.bgRole or "PanelRaised",
        hiddenWhenIdle = true,
        withRimGradient = false,
    })
    local iconHost = Icons.build(opts.icon, btn, {
        size = opts.iconSize or math.floor(sz * 0.52),
        colorRole = opts.iconRole or "MutedText",
        zIndex = (opts.zIndex or 8) + 1,
    })
    local scale = bindSoftButton(btn, {
        BackgroundColor3 = Theme[opts.hoverRole or "Hover"],
        BackgroundTransparency = 0.12,
    }, 1.05)
    btn.MouseEnter:Connect(function()
        Icons.recolor(iconHost, opts.hoverIconRole or "PrimaryText")
    end)
    btn.MouseLeave:Connect(function()
        Icons.recolor(iconHost, opts.iconRole or "MutedText")
    end)
    return btn, iconHost, scale
end

Theme.createHubGlyph = function(parent, size, zIndex, color, centered)
    local role = (color and themeKeyForColor(color, "BackgroundColor3", Theme)) or "Accent"
    return Icons.build("hub", parent, {
        size = size,
        zIndex = zIndex,
        colorRole = role,
        centered = centered ~= false,
    })
end
ThemeEngine.createHubGlyph = Theme.createHubGlyph

local function styleScrollBar(scroller)
    scroller.ScrollBarThickness = 4
    scroller.ScrollBarImageColor3 = Theme.Border
    scroller.ScrollBarImageTransparency = 0.45
    scroller.MouseEnter:Connect(function() tween(scroller, { ScrollBarImageTransparency = 0.1 }, 0.16) end)
    scroller.MouseLeave:Connect(function() tween(scroller, { ScrollBarImageTransparency = 0.45 }, 0.16) end)
end
ThemeEngine.styleScrollBar = styleScrollBar

--============================================================
--// UNIFIED TOAST NOTIFICATIONS
--============================================================
function ThemeEngine.Notify(text, kind, duration)
    if kind ~= "error" and kind ~= "warning" and type(AI) == "table" and AI.ChatMuteNotifications == true then
        return
    end
    local rootGui = UIRefs and UIRefs.ScreenGui
    if not rootGui or not rootGui.Parent then return end
    local toasts = UIRefs.ToastContainer
    if not toasts or not toasts.Parent then return end

    local accentRole = (kind == "error" and "Danger")
        or (kind == "warning" and "Warning")
        or (kind == "success" and "Success")
        or "Accent"

    local toast = create("CanvasGroup", {
        Name = "HubToast",
        GroupTransparency = 1,
        BackgroundColor3 = Theme.PanelRaised,
        BackgroundTransparency = isGlassTransparent() and 0.10 or 0,
        BorderSizePixel = 0,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 160,
    }, toasts)
    corner(toast, RADIUS.md)
    ThemeEngine.registerSurface(toast, "popup", { withRimGradient = true })

    local bar = create("Frame", {
        Position = UDim2.new(0, 0, 0, 8),
        Size = UDim2.new(0, 3, 1, -16),
        BackgroundColor3 = Theme[accentRole],
        BorderSizePixel = 0,
        ZIndex = 162,
    }, toast)
    corner(bar, 2)

    padding(toast, 14, 14, 10, 10)
    create("TextLabel", {
        Position = UDim2.new(0, 6, 0, 0),
        Size = UDim2.new(1, -6, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Font = Theme.FontMedium,
        Text = tostring(text),
        TextColor3 = Theme.PrimaryText,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 162,
    }, toast)

    tween(toast, { GroupTransparency = 0 }, 0.20, Enum.EasingStyle.Quart)
    task.delay(duration or 2.8, function()
        if not toast.Parent then return end
        local tw = tween(toast, { GroupTransparency = 1 }, 0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
        if tw then tw.Completed:Wait() end
        if toast.Parent then toast:Destroy() end
    end)
end

--============================================================
--// THEME RESOLUTION & TRANSITIONS
--============================================================
local THEME_PRESET_NAMES = {}
for presetName in pairs(Themes) do
    THEME_PRESET_NAMES[#THEME_PRESET_NAMES + 1] = presetName
end
table.sort(THEME_PRESET_NAMES)

local function themeKeyForPaletteColor(color, propName, preferredRole)
    if typeof(color) ~= "Color3" then return nil end
    if preferredRole then
        for _, presetName in ipairs(THEME_PRESET_NAMES) do
            if Themes[presetName][preferredRole] == color then return preferredRole end
        end
    end
    for _, presetName in ipairs(THEME_PRESET_NAMES) do
        local role = themeKeyForColor(color, propName, Themes[presetName])
        if role then return role end
    end
    return nil
end

local function collectThemeChanges(root, oldTheme, newTheme, preserveInFlightRoles)
    local changes, misses = {}, {}
    local stats = {
        descendants = 0, colorPropertiesRead = 0, nonColorProperties = 0,
        unsupportedPropertyReads = 0, gradientsScanned = 0, gradientUpdates = 0,
        resolvedColorRoles = 0, recoveredRoles = 0, preservedRoles = 0, droppedRoles = 0,
        recoveryExamples = {}, droppedExamples = {},
    }
    if not root then return changes, misses, stats end

    local function collectProperty(obj, property)
        if property == "BackgroundColor3" and obj.Name == "MainWindow" and isGlassTransparent() then
            return
        end
        stats.colorPropertiesRead += 1
        local ok, current = pcall(function() return obj[property] end)
        if not ok then stats.unsupportedPropertyReads += 1; return end
        if typeof(current) ~= "Color3" then stats.nonColorProperties += 1; return end

        local roles = ThemeRoleRegistry[obj]
        local role = roles and roles[property]
        local currentRole = themeKeyForColor(current, property, oldTheme)
        if role and oldTheme[role] ~= current then
            if currentRole then
                role = currentRole
            elseif not preserveInFlightRoles then
                local recovered = themeKeyForPaletteColor(current, property, role)
                if recovered then
                    role = recovered
                    stats.recoveredRoles += 1
                else
                    stats.preservedRoles += 1
                end
            end
        end
        if not role then
            role = currentRole or themeKeyForPaletteColor(current, property)
            if role then stats.recoveredRoles += 1 end
        end

        if role and newTheme[role] then
            stats.resolvedColorRoles += 1
            if not roles then roles = {}; ThemeRoleRegistry[obj] = roles end
            roles[property] = role
            local target = newTheme[role]
            if target ~= current then
                changes[#changes + 1] = { object = obj, property = property, from = current, to = target }
            end
        elseif role and #misses < 40 then
            misses[#misses + 1] = { path = pathOf(obj), prop = property, role = role }
        end
    end

    local function collectGradient(obj)
        stats.gradientsScanned += 1
        local current = obj.Color
        if typeof(current) ~= "ColorSequence" then return end
        local keypoints = current.Keypoints
        local registered = ThemeGradientRoleRegistry[obj]
        local registeredRoles = registered and registered.roles
        local nextRoles, targets, changed = {}, {}, false
        for index, kp in ipairs(keypoints) do
            local role = (registeredRoles and registeredRoles[index])
                or themeKeyForColor(kp.Value, "Color", oldTheme)
                or themeKeyForPaletteColor(kp.Value, "Color")
            local targetColor = kp.Value
            if role and newTheme[role] then
                nextRoles[index] = role
                targetColor = newTheme[role]
                if targetColor ~= kp.Value then changed = true end
            end
            targets[index] = ColorSequenceKeypoint.new(kp.Time, targetColor)
        end
        if next(nextRoles) then
            ThemeGradientRoleRegistry[obj] = { roles = nextRoles, keypointCount = #keypoints }
            if changed then
                stats.gradientUpdates += 1
                changes[#changes + 1] = { object = obj, property = "Color", from = current, to = ColorSequence.new(targets) }
            end
        end
    end

    for _, obj in ipairs(root:GetDescendants()) do
        stats.descendants += 1
        if obj:IsA("GuiObject") then
            collectProperty(obj, "BackgroundColor3")
            collectProperty(obj, "BorderColor3")
            if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                collectProperty(obj, "TextColor3")
            end
            if obj:IsA("TextBox") then
                collectProperty(obj, "PlaceholderColor3")
            end
            if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
                collectProperty(obj, "ImageColor3")
            end
            if obj:IsA("ScrollingFrame") then
                collectProperty(obj, "ScrollBarImageColor3")
            end
        elseif obj:IsA("UIStroke") then
            collectProperty(obj, "Color")
        elseif obj:IsA("UIGradient") then
            collectGradient(obj)
        end
    end
    return changes, misses, stats
end

local function interpolateThemeValue(from, to, alpha)
    if typeof(from) == "Color3" and typeof(to) == "Color3" then
        return from:Lerp(to, alpha)
    end
    if typeof(from) == "ColorSequence" and typeof(to) == "ColorSequence" then
        local fp, tp = from.Keypoints, to.Keypoints
        if #fp ~= #tp then return alpha >= 1 and to or from end
        local kps = table.create(#fp)
        for i, a in ipairs(fp) do
            local b = tp[i]
            kps[i] = ColorSequenceKeypoint.new(a.Time + (b.Time - a.Time) * alpha, a.Value:Lerp(b.Value, alpha))
        end
        return ColorSequence.new(kps)
    end
    return alpha >= 1 and to or from
end

local function setTheme(name, forceRefresh)
    local resolved = resolveThemeName(name)
    local basePreset = Themes[resolved]
    if not basePreset then return false end
    local highContrast = type(AI) == "table" and AI.HighContrast == true
    local targetPreset = highContrast and deriveHighContrastPalette(basePreset) or basePreset

    local oldTheme = {}
    for k, v in pairs(Theme) do oldTheme[k] = v end

    local newThemeSnapshot = {}
    for k, v in pairs(Theme) do newThemeSnapshot[k] = v end
    for k, v in pairs(targetPreset) do newThemeSnapshot[k] = v end

    local root = playerGui:FindFirstChild("DeepSeekUI")
    if not root then return false end

    local preserveInFlight = RuntimeDiagnostics.ActiveThemeTween ~= nil
    local collected, changes, misses, scanStats = pcall(collectThemeChanges, root, oldTheme, newThemeSnapshot, preserveInFlight)
    if not collected then
        debugTrace("ERROR", "Theme scan failed: " .. tostring(changes))
        return false
    end
    ThemeDebug.LastScan = scanStats

    RuntimeDiagnostics.ThemeTransitionToken += 1
    local generation = RuntimeDiagnostics.ThemeTransitionToken
    if RuntimeDiagnostics.ActiveThemeTween then
        pcall(function() RuntimeDiagnostics.ActiveThemeTween:Cancel() end)
        RuntimeDiagnostics.ActiveThemeTween = nil
    end
    if RuntimeDiagnostics.ActiveThemeConnection then
        pcall(function() RuntimeDiagnostics.ActiveThemeConnection:Disconnect() end)
        RuntimeDiagnostics.ActiveThemeConnection = nil
    end
    if RuntimeDiagnostics.ActiveThemeProgress then
        pcall(function() RuntimeDiagnostics.ActiveThemeProgress:Destroy() end)
        RuntimeDiagnostics.ActiveThemeProgress = nil
    end

    for k, v in pairs(targetPreset) do Theme[k] = v end
    ThemeEngine.CurrentThemeName = resolved
    RuntimeDiagnostics.ThemeSaveToken += 1
    local saveToken = RuntimeDiagnostics.ThemeSaveToken
    task.delay(0.15, function()
        if RuntimeDiagnostics.ThemeSaveToken == saveToken and saveSettings then saveSettings() end
    end)

    for _, cb in ipairs(ThemeEngine.OnThemeChangedCallbacks) do
        task.spawn(cb, resolved)
    end

    local function finish()
        if generation ~= RuntimeDiagnostics.ThemeTransitionToken then return end
        ThemeEngine.AppliedThemeName = resolved
        ThemeEngine.refreshAllSurfaces()
        if RuntimeDiagnostics.ThemeTransitionOverlay and RuntimeDiagnostics.ThemeTransitionOverlay.Parent then
            RuntimeDiagnostics.ThemeTransitionOverlay.Visible = false
        end
        ThemeDebug.TotalUpdates += #changes
        ThemeDebug.TotalMisses += #misses
        ThemeDebug.LastMisses = misses
        RuntimeDiagnostics.ThemeSwitchCount += 1
        RuntimeDiagnostics.LastThemeColorUpdates = #changes
        RuntimeDiagnostics.LastThemeSwitch = ("%s → %s · %d updated · %d missed"):format(
            tostring(oldTheme.IsLight and "Light" or "Dark"), resolved, #changes, #misses
        )
        if RuntimeDiagnostics.ThemeDebugLabel and RuntimeDiagnostics.ThemeDebugLabel.Parent then
            RuntimeDiagnostics.ThemeDebugLabel.Text = "Theme engine: " .. RuntimeDiagnostics.LastThemeSwitch
            RuntimeDiagnostics.ThemeDebugLabel.TextColor3 = #misses > 0 and Theme.Danger or Theme.MutedText
        end
    end

    if #changes == 0 or isReducedMotion() then
        for _, ch in ipairs(changes) do
            if ch.object and ch.object.Parent then
                ch.object[ch.property] = ch.to
            end
        end
        finish()
        return true
    end

    local progress = Instance.new("NumberValue")
    progress.Value = 0
    RuntimeDiagnostics.ActiveThemeProgress = progress
    RuntimeDiagnostics.ActiveThemeConnection = progress:GetPropertyChangedSignal("Value"):Connect(function()
        if generation ~= RuntimeDiagnostics.ThemeTransitionToken then return end
        local alpha = progress.Value
        for _, ch in ipairs(changes) do
            if ch.object and ch.object.Parent then
                ch.object[ch.property] = interpolateThemeValue(ch.from, ch.to, alpha)
            end
        end
    end)
    RuntimeDiagnostics.ActiveThemeTween = TweenService:Create(
        progress,
        TweenInfo.new(0.28, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
        { Value = 1 }
    )
    RuntimeDiagnostics.ActiveThemeTween.Completed:Connect(function(st)
        if st == Enum.PlaybackState.Completed then
            if RuntimeDiagnostics.ActiveThemeConnection then RuntimeDiagnostics.ActiveThemeConnection:Disconnect() end
            if RuntimeDiagnostics.ActiveThemeProgress then RuntimeDiagnostics.ActiveThemeProgress:Destroy() end
            RuntimeDiagnostics.ActiveThemeTween = nil
            finish()
        end
    end)
    RuntimeDiagnostics.ActiveThemeTween:Play()
    return true
end
ThemeEngine.setTheme = setTheme
