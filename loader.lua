local RAW_BASE = "https://raw.githubusercontent.com/alfredndoc/RoG4nik/main/src"
local CORE_PATH = "Core.lua"
local MODULE_DIRECTORY = "modules/"

local REQUIRED_SIGNATURES = {
    ["Core.lua"] = {
        "local UIRefs = {}",
        'UIRefs.InputBar = create("Frame", {',
        'UIRefs.InputBox = create("TextBox", {',
        'UIRefs.TitleBar = create("Frame", {',
        "UIRefs.HomeUI = {}",
        "UIRefs.RefreshGlassAndAccessibility",
    },
    ["modules/ThemeEngine.lua"] = {
        "ThemeEngine.registerSurface",
        "ThemeEngine.Icons",
    },
    ["modules/AIRequest.lua"] = {
        "local composerInputBox = UIRefs.InputBox",
        "AIRequest startup could not find the composer TextBox",
    },
    ["modules/SettingsView.lua"] = {
        "SettingsScroll",
        "PreferredTextSize",
    },
    ["modules/Messages.lua"] = {
        "UIRefs.CONVOS_FILE",
        "UIRefs.ApplyChatFilters",
    },
}

local FORBIDDEN_SIGNATURES = {
    ["Core.lua"] = {
        "ExperimentalGlassShell",
        "LeftPaneEdgeFill",
        "StartAmbientMotion",
        "BackdropGradient",
        "HeaderAccent",
        "SegmentedControl",
        "SidebarHeader",
    },
    ["modules/SettingsView.lua"] = {
        "APPEARANCE_MODES_WIP",
        "AI.GlassTransparency",
    },
}

local MODULES = {
    "Themes.lua",
    "SystemPrompt.lua",
    "ThemeEngine.lua",
    "Sandbox.lua",
    "SettingsView.lua",
    "Markdown.lua",
    "Messages.lua",
    "AIRequest.lua",
}

--============================================================
--// LOADER SCREEN (SOLID, GLASS-FREE)
--============================================================
local Loader = { Completed = 0, Total = 1 + #MODULES, DebugLoggingEnabled = false }
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local LoaderThemes = {
    Rose   = { Background = {32,32,32}, Sidebar = {28,28,28}, Panel = {42,42,42}, Border = {60,60,60}, Accent = {242,168,206}, Text = {255,255,255}, Muted = {200,200,200}, GradA = {38,38,38}, GradB = {32,32,32}, GradC = {34,34,34}, OnAccent = {43,18,33} },
    Azure  = { Background = {31,32,34}, Sidebar = {27,28,31}, Panel = {41,42,46}, Border = {58,61,68}, Accent = {96,205,255}, Text = {255,255,255}, Muted = {198,202,210}, GradA = {38,40,46}, GradB = {31,32,34}, GradC = {33,35,40}, OnAccent = {0,30,46} },
    Mint   = { Background = {31,33,32}, Sidebar = {27,29,28}, Panel = {41,43,42}, Border = {58,62,60}, Accent = {118,222,180}, Text = {255,255,255}, Muted = {198,205,201}, GradA = {36,40,38}, GradB = {31,33,32}, GradC = {33,36,34}, OnAccent = {4,38,26} },
    Amber  = { Background = {33,32,30}, Sidebar = {28,27,26}, Panel = {43,42,39}, Border = {62,60,56}, Accent = {252,196,74}, Text = {255,255,255}, Muted = {204,200,192}, GradA = {40,38,34}, GradB = {33,32,30}, GradC = {35,33,30}, OnAccent = {46,30,0} },
    Light  = { Background = {243,243,243}, Sidebar = {236,236,236}, Panel = {255,255,255}, Border = {219,219,219}, Accent = {0,103,192}, Text = {26,26,26}, Muted = {96,96,96}, GradA = {243,243,243}, GradB = {243,243,243}, GradC = {243,243,243}, OnAccent = {255,255,255} },
}
local LegacyMap = {
    Violet = "Rose", Crimson = "Rose", Obsidian = "Rose", Dark = "Rose", Purple = "Rose", Red = "Rose", CursorBlack = "Rose",
    Midnight = "Azure", Blue = "Azure", MidnightBlue = "Azure", Alabaster = "Light", White = "Light",
}

local function loaderColor(rgb) return Color3.fromRGB(rgb[1], rgb[2], rgb[3]) end
local function loaderFont(primary, fallback)
    local ok, f = pcall(function() return Enum.Font[primary] end)
    return (ok and f) or fallback
end
local FONT_REG  = loaderFont("BuilderSans", Enum.Font.Gotham)
local FONT_BOLD = loaderFont("BuilderSansBold", Enum.Font.GothamBold)
local FONT_MONO = loaderFont("RobotoMono", Enum.Font.Code)

local function loaderCreate(className, properties, parent)
    local instance = Instance.new(className)
    for property, value in pairs(properties or {}) do
        pcall(function() instance[property] = value end)
    end
    instance.Parent = parent
    return instance
end

local selectedTheme = "Rose"
local userReducedMotion = false
pcall(function()
    if type(readfile) == "function" then
        local raw = readfile("DeepSeekSettings.json")
        if type(raw) == "string" and raw ~= "" then
            local d = game:GetService("HttpService"):JSONDecode(raw)
            if type(d) == "table" then
                if type(d.Theme) == "string" then
                    local mapped = LoaderThemes[d.Theme] and d.Theme or LegacyMap[d.Theme]
                    if mapped then selectedTheme = mapped end
                end
                if type(d.ReducedMotion) == "boolean" then userReducedMotion = d.ReducedMotion end
            end
        end
    end
end)
local function reducedMotion()
    if userReducedMotion then return true end
    local ok, v = pcall(function() return GuiService.ReducedMotionEnabled end)
    return ok and v == true
end
local function loaderTween(instance, duration, goals, style, direction)
    if reducedMotion() then
        for k, v in pairs(goals) do pcall(function() instance[k] = v end) end
        return nil
    end
    local anim = TweenService:Create(instance,
        TweenInfo.new(duration, style or Enum.EasingStyle.Quart, direction or Enum.EasingDirection.Out), goals)
    anim:Play()
    return anim
end

Loader.Theme = LoaderThemes[selectedTheme] or LoaderThemes.Rose
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local oldLoader = playerGui:FindFirstChild("Dr4gonikLoader")
if oldLoader then oldLoader:Destroy() end

Loader.Gui = loaderCreate("ScreenGui", {
    Name = "Dr4gonikLoader", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
}, playerGui)

Loader.Window = loaderCreate("Frame", {
    Name = "LoadingWindow", AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.new(0.84, 0, 0, 260),
    BackgroundColor3 = loaderColor(Loader.Theme.Background),
    BackgroundTransparency = 0,
    BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 1,
}, Loader.Gui)
loaderCreate("UISizeConstraint", { MinSize = Vector2.new(300, 240), MaxSize = Vector2.new(500, 260) }, Loader.Window)
loaderCreate("UICorner", { CornerRadius = UDim.new(0, 12) }, Loader.Window)
loaderCreate("UIStroke", { Color = loaderColor(Loader.Theme.Border), Transparency = 0, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, Loader.Window)
Loader.Scale = loaderCreate("UIScale", { Scale = 0.96 }, Loader.Window)

Loader.Header = loaderCreate("Frame", {
    Name = "TopBar", Size = UDim2.new(1, 0, 0, 52),
    BackgroundColor3 = loaderColor(Loader.Theme.Sidebar),
    BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 2,
}, Loader.Window)
loaderCreate("Frame", {
    Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = loaderColor(Loader.Theme.Border), BackgroundTransparency = 0,
    BorderSizePixel = 0, ZIndex = 3,
}, Loader.Header)

Loader.LogoTile = loaderCreate("Frame", {
    Position = UDim2.new(0, 16, 0.5, -14), Size = UDim2.fromOffset(28, 28),
    BackgroundColor3 = loaderColor(Loader.Theme.Accent), BorderSizePixel = 0, ZIndex = 3,
}, Loader.Header)
loaderCreate("UICorner", { CornerRadius = UDim.new(0, 8) }, Loader.LogoTile)
local diamond = loaderCreate("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, Rotation = 45, ZIndex = 4,
}, Loader.LogoTile)
loaderCreate("UICorner", { CornerRadius = UDim.new(0, 2) }, diamond)
loaderCreate("UIStroke", { Color = loaderColor(Loader.Theme.OnAccent), Thickness = 1.6 }, diamond)
loaderCreate("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(0, 15, 0, 2), BackgroundColor3 = loaderColor(Loader.Theme.OnAccent),
    BorderSizePixel = 0, Rotation = -45, ZIndex = 5,
}, Loader.LogoTile)

loaderCreate("TextLabel", {
    Position = UDim2.new(0, 54, 0, 0), Size = UDim2.new(0, 180, 1, 0),
    BackgroundTransparency = 1, Text = "Dr4gonik Hub", TextColor3 = loaderColor(Loader.Theme.Text),
    Font = FONT_BOLD, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
}, Loader.Header)
Loader.Badge = loaderCreate("TextLabel", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0),
    Size = UDim2.fromOffset(72, 22), BackgroundColor3 = loaderColor(Loader.Theme.Panel),
    Text = "LOADER", TextColor3 = loaderColor(Loader.Theme.Muted), Font = FONT_MONO,
    TextSize = 9, BorderSizePixel = 0, ZIndex = 3,
}, Loader.Header)
loaderCreate("UICorner", { CornerRadius = UDim.new(0, 6) }, Loader.Badge)

Loader.Headline = loaderCreate("TextLabel", {
    Position = UDim2.new(0, 24, 0, 76), Size = UDim2.new(1, -48, 0, 24),
    BackgroundTransparency = 1, Text = "Loading RoG4nik", TextColor3 = loaderColor(Loader.Theme.Text),
    Font = FONT_BOLD, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
}, Loader.Window)
Loader.Detail = loaderCreate("TextLabel", {
    Position = UDim2.new(0, 24, 0, 104), Size = UDim2.new(1, -48, 0, 20),
    BackgroundTransparency = 1, Text = "Starting loader…", TextColor3 = loaderColor(Loader.Theme.Muted),
    Font = FONT_REG, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
}, Loader.Window)
Loader.Track = loaderCreate("Frame", {
    Position = UDim2.new(0, 24, 0, 154), Size = UDim2.new(1, -48, 0, 7),
    BackgroundColor3 = loaderColor(Loader.Theme.Panel), BorderSizePixel = 0, ZIndex = 2,
}, Loader.Window)
loaderCreate("UICorner", { CornerRadius = UDim.new(1, 0) }, Loader.Track)
Loader.Fill = loaderCreate("Frame", {
    Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = loaderColor(Loader.Theme.Accent), BorderSizePixel = 0, ZIndex = 3,
}, Loader.Track)
loaderCreate("UICorner", { CornerRadius = UDim.new(1, 0) }, Loader.Fill)
Loader.Status = loaderCreate("TextLabel", {
    Position = UDim2.new(0, 24, 0, 174), Size = UDim2.new(1, -104, 0, 20),
    BackgroundTransparency = 1, Text = "Fetching modules…", TextColor3 = loaderColor(Loader.Theme.Muted),
    Font = FONT_REG, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
}, Loader.Window)
Loader.Counter = loaderCreate("TextLabel", {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 174),
    Size = UDim2.fromOffset(72, 20), BackgroundTransparency = 1, Text = "0 / " .. tostring(Loader.Total),
    TextColor3 = loaderColor(Loader.Theme.Muted), Font = FONT_MONO, TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2,
}, Loader.Window)
Loader.ThemeLabel = loaderCreate("TextLabel", {
    Position = UDim2.new(0, 24, 1, -30), Size = UDim2.new(1, -48, 0, 16),
    BackgroundTransparency = 1, Text = selectedTheme,
    TextColor3 = loaderColor(Loader.Theme.Muted), Font = FONT_MONO, TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
}, Loader.Window)

local function setLoaderStatus(message, progress, detail)
    if not Loader.Gui or not Loader.Gui.Parent then return end
    Loader.Status.Text = tostring(message or "Loading…")
    Loader.Counter.Text = tostring(Loader.Completed) .. " / " .. tostring(Loader.Total)
    if detail then Loader.Detail.Text = tostring(detail):sub(1, 140) end
    if progress ~= nil then
        loaderTween(Loader.Fill, 0.2, { Size = UDim2.new(math.clamp(progress, 0, 1), 0, 1, 0) })
    end
end

local function dismissLoader()
    if not Loader.Gui or not Loader.Gui.Parent then return end
    if not reducedMotion() then
        for _, item in ipairs(Loader.Gui:GetDescendants()) do
            local goals = {}
            if item:IsA("GuiObject") then goals.BackgroundTransparency = 1 end
            if item:IsA("TextLabel") or item:IsA("TextButton") then goals.TextTransparency = 1 end
            if item:IsA("UIStroke") then goals.Transparency = 1 end
            if next(goals) then loaderTween(item, 0.18, goals, Enum.EasingStyle.Sine, Enum.EasingDirection.In) end
        end
        local curPos = Loader.Window.Position
        loaderTween(Loader.Window, 0.18, {
            Position = UDim2.new(curPos.X.Scale, curPos.X.Offset, curPos.Y.Scale, curPos.Y.Offset - 8),
        }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
        task.wait(0.2)
    end
    if Loader.Gui and Loader.Gui.Parent then Loader.Gui:Destroy() end
end

loaderTween(Loader.Window, 0.22, { Position = UDim2.fromScale(0.5, 0.5) })
loaderTween(Loader.Scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Quart)

local function fetchText(path)
    local displayName = tostring(path):gsub("^modules/", ""):gsub("%.lua$", "")
    setLoaderStatus("Fetching " .. displayName, Loader.Completed / Loader.Total, "Loading " .. displayName)
    local url = RAW_BASE .. "/" .. path
    local ok, result = pcall(game.HttpGet, game, url)
    if not ok or type(result) ~= "string" or result == "" or result:find("404: Not Found") then
        setLoaderStatus("Download failed", Loader.Completed / Loader.Total, "Could not fetch " .. tostring(path))
        error("Failed to fetch: " .. url, 0)
    end
    local required = REQUIRED_SIGNATURES[path]
    if required then
        for _, sig in ipairs(required) do
            if not result:find(sig, 1, true) then
                setLoaderStatus("Source check failed", Loader.Completed / Loader.Total, "Outdated " .. tostring(path))
                error("Outdated or mismatched remote source: " .. url, 0)
            end
        end
    end
    local forbidden = FORBIDDEN_SIGNATURES[path]
    if forbidden then
        for _, sig in ipairs(forbidden) do
            if result:find(sig, 1, true) then
                setLoaderStatus("Source check failed", Loader.Completed / Loader.Total, "Legacy signature in " .. tostring(path))
                error("Legacy remote source detected: " .. url, 0)
            end
        end
    end
    Loader.Completed = Loader.Completed + 1
    setLoaderStatus("Loaded " .. displayName, Loader.Completed / Loader.Total)
    return result
end

setLoaderStatus("Fetching Core", 0, "Loading Core")
local assembled = fetchText(CORE_PATH)

for _, moduleName in ipairs(MODULES) do
    local moduleSource = fetchText(MODULE_DIRECTORY .. moduleName)
    local marker = "--[[GITHUB_MODULE:" .. moduleName .. "]]"
    local startIdx, endIdx = string.find(assembled, marker, 1, true)
    if not startIdx then
        setLoaderStatus("Assembly failed", Loader.Completed / Loader.Total, "Missing marker for " .. moduleName)
        error("Missing marker: " .. marker, 0)
    end
    if string.find(assembled, marker, endIdx + 1, true) then
        setLoaderStatus("Assembly failed", Loader.Completed / Loader.Total, "Duplicate marker for " .. moduleName)
        error("Duplicate marker: " .. marker, 0)
    end
    assembled = assembled:sub(1, startIdx - 1) .. moduleSource .. assembled:sub(endIdx + 1)
end

if assembled:find("GITHUB_MODULE:", 1, true) then
    setLoaderStatus("Assembly failed", Loader.Completed / Loader.Total, "Unresolved module marker")
    error("Assembly failed: unresolved module marker remains.", 0)
end

setLoaderStatus("Starting Dr4gonik Hub", 1, "Workspace ready")
local fn, err = loadstring(assembled, "Dr4gonikHub")
if not fn then
    setLoaderStatus("Compile failed", 1, tostring(err))
    error("Compile error: " .. tostring(err), 0)
end

task.wait(0.35)
dismissLoader()
fn()
