--[[
    Dr4gonik Hub — Flat, accessible UI
    LocalScript / Executor Bundle
]]

--// Services & Shared Registry
local UIRefs = {}
UIRefs.Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
UIRefs.UserInputService = game:GetService("UserInputService")
UIRefs.RunService = game:GetService("RunService")
UIRefs.HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")

local player = UIRefs.Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Every global connection the shell creates is recorded here so the X button can release them all.
UIRefs.ShellConnections = {}

--[[GITHUB_MODULE:Themes.lua]]

local saveSettings
local AI
--[[GITHUB_MODULE:ThemeEngine.lua]]

--============================================================
--// AI STATE & SETTINGS PERSISTENCE
--============================================================
AI = {
    Provider             = "DeepSeek",
    Model                = "deepseek-flash",
    ApiKey               = "",
    Endpoint             = "https://api.deepseek.com/chat/completions",
    CustomEndpoint       = "",
    Effort               = "Medium",
    Temperature          = 0.7,
    MaxTokens            = 1024,
    ContextMessages      = 30,
    RequestTimeout       = 45,
    SystemPrompt         = "",
    DisableSummarization = false,
    SaveHistory          = true,
    EnterToSend          = true,
    AutoScroll           = true,
    AutoExecute          = true,
    SandboxMode          = true,
    CaptureOutput        = true,
    MaxToolIterations    = 4,
    IncludeWorkspace     = false,
    StreamingEnabled     = true,
    -- Accessibility & Chat QoL
    -- GlassTransparency is inert (glass was removed). The key stays so older settings files still load.
    GlassTransparency    = false,
    TextScaleMode        = "Auto",
    HighContrast         = false,
    ReducedMotion        = false,
    ChatShowTimestamps   = true,
    ChatShowTools        = true,
    ChatFilterMode       = "All",
    ChatMuteNotifications = false,
    -- Runtime
    RequestActive        = false,
    CancelRequest        = false,
}

UIRefs.ProviderPresets = {
    DeepSeek         = { endpoint = "https://api.deepseek.com/chat/completions", models = { "deepseek-flash", "deepseek-v4-pro" }, summaryModel = "deepseek-flash" },
    Gemini           = { endpoint = "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions", models = { "gemini-3.8-flash" }, summaryModel = "gemini-3.8-flash" },
    Groq             = { endpoint = "https://api.groq.com/openai/v1/chat/completions", models = { "openai/gpt-oss-20b", "openai/gpt-oss-120b" }, summaryModel = "openai/gpt-oss-20b" },
    OpenRouter       = { endpoint = "https://openrouter.ai/api/v1/chat/completions", models = { "openrouter/free" }, summaryModel = "openrouter/free" },
    ["Token Harbor"] = { endpoint = "https://tokenharbor.ai/v1/chat/completions", models = { "deepseek-v4.1-flash:free" }, summaryModel = "deepseek-v4.1-flash:free" },
    OpenAI           = { endpoint = "https://api.openai.com/v1/chat/completions", models = { "gpt-6-luna", "gpt-6.1-sol", "gpt-6-astra" } },
    Custom           = { endpoint = "", models = { "" } },
}

UIRefs.SETTINGS_FILE = "DeepSeekSettings.json"
UIRefs.CONVOS_FILE = "DeepSeekConversations.json"

local function loadSettings()
    pcall(function()
        if type(readfile) ~= "function" then return end
        local data = readfile(UIRefs.SETTINGS_FILE)
        if type(data) ~= "string" or data == "" then return end
        local d = UIRefs.HttpService:JSONDecode(data)
        if type(d) ~= "table" then return end

        if d.Provider and UIRefs.ProviderPresets[d.Provider] then AI.Provider = d.Provider end
        if type(d.Model) == "string" then AI.Model = d.Model end
        if type(d.ApiKey) == "string" then AI.ApiKey = d.ApiKey end
        if type(d.CustomEndpoint) == "string" then AI.CustomEndpoint = d.CustomEndpoint end
        if d.Effort and ({ Minimal = true, Low = true, Medium = true, High = true, Maximum = true })[d.Effort] then AI.Effort = d.Effort end
        if type(d.Temperature) == "number" then AI.Temperature = math.clamp(d.Temperature, 0, 2) end
        if type(d.MaxTokens) == "number" then AI.MaxTokens = math.clamp(math.floor(d.MaxTokens), 128, 16384) end
        if type(d.ContextMessages) == "number" then AI.ContextMessages = math.clamp(math.floor(d.ContextMessages), 2, 100) end
        if type(d.RequestTimeout) == "number" then AI.RequestTimeout = math.clamp(math.floor(d.RequestTimeout), 5, 120) end
        if type(d.SystemPrompt) == "string" then AI.SystemPrompt = d.SystemPrompt end
        if type(d.DisableSummarization) == "boolean" then AI.DisableSummarization = d.DisableSummarization end
        if type(d.SaveHistory) == "boolean" then AI.SaveHistory = d.SaveHistory end
        if type(d.EnterToSend) == "boolean" then AI.EnterToSend = d.EnterToSend end
        if type(d.AutoScroll) == "boolean" then AI.AutoScroll = d.AutoScroll end
        if type(d.AutoExecute) == "boolean" then AI.AutoExecute = d.AutoExecute end
        if type(d.SandboxMode) == "boolean" then AI.SandboxMode = d.SandboxMode end
        if type(d.CaptureOutput) == "boolean" then AI.CaptureOutput = d.CaptureOutput end
        if type(d.MaxToolIterations) == "number" then AI.MaxToolIterations = math.clamp(math.floor(d.MaxToolIterations), 1, 10) end
        if type(d.IncludeWorkspace) == "boolean" then AI.IncludeWorkspace = d.IncludeWorkspace end

        if type(d.GlassTransparency) == "boolean" then
            AI.GlassTransparency = d.GlassTransparency
        end
        if type(d.TextScaleMode) == "string" and ({ Auto = true, ["0.85"] = true, ["1.0"] = true, ["1.15"] = true, ["1.3"] = true })[d.TextScaleMode] then
            AI.TextScaleMode = d.TextScaleMode
        end
        if type(d.HighContrast) == "boolean" then AI.HighContrast = d.HighContrast end
        if type(d.ReducedMotion) == "boolean" then AI.ReducedMotion = d.ReducedMotion end
        if type(d.ChatShowTimestamps) == "boolean" then AI.ChatShowTimestamps = d.ChatShowTimestamps end
        if type(d.ChatShowTools) == "boolean" then AI.ChatShowTools = d.ChatShowTools end
        if type(d.ChatFilterMode) == "string" and ({ All = true, Chat = true, Tools = true, Errors = true })[d.ChatFilterMode] then
            AI.ChatFilterMode = d.ChatFilterMode
        end
        if type(d.ChatMuteNotifications) == "boolean" then AI.ChatMuteNotifications = d.ChatMuteNotifications end

        local targetTheme = d.Theme
        if type(targetTheme) == "string" then
            ThemeEngine.applyThemePreset(targetTheme, AI.HighContrast)
        elseif AI.HighContrast then
            ThemeEngine.applyThemePreset(ThemeEngine.CurrentThemeName, true)
        end
    end)
    AI.Endpoint = AI.Provider == "Custom" and AI.CustomEndpoint or UIRefs.ProviderPresets[AI.Provider].endpoint
end
loadSettings()

saveSettings = function()
    pcall(function()
        if type(writefile) ~= "function" then return end
        writefile(UIRefs.SETTINGS_FILE, UIRefs.HttpService:JSONEncode({
            Provider              = AI.Provider,
            Model                 = AI.Model,
            ApiKey                = AI.ApiKey,
            CustomEndpoint        = AI.CustomEndpoint,
            Theme                 = ThemeEngine.CurrentThemeName,
            Effort                = AI.Effort,
            Temperature           = AI.Temperature,
            MaxTokens             = AI.MaxTokens,
            ContextMessages       = AI.ContextMessages,
            RequestTimeout        = AI.RequestTimeout,
            SystemPrompt          = AI.SystemPrompt,
            SaveHistory           = AI.SaveHistory,
            DisableSummarization  = AI.DisableSummarization,
            EnterToSend           = AI.EnterToSend,
            AutoScroll            = AI.AutoScroll,
            AutoExecute           = AI.AutoExecute,
            SandboxMode           = AI.SandboxMode,
            CaptureOutput         = AI.CaptureOutput,
            MaxToolIterations     = AI.MaxToolIterations,
            IncludeWorkspace      = AI.IncludeWorkspace,
            GlassTransparency     = AI.GlassTransparency,
            TextScaleMode         = AI.TextScaleMode,
            HighContrast          = AI.HighContrast,
            ReducedMotion         = AI.ReducedMotion,
            ChatShowTimestamps    = AI.ChatShowTimestamps,
            ChatShowTools         = AI.ChatShowTools,
            ChatFilterMode        = AI.ChatFilterMode,
            ChatMuteNotifications = AI.ChatMuteNotifications,
        }))
    end)
end

--============================================================
--// LAYOUT TOKENS & RESPONSIVE CONSTANTS
--============================================================
UIRefs.WINDOW_WIDTH = 790
UIRefs.WINDOW_HEIGHT = 520
UIRefs.WINDOW_SIZE = UDim2.fromOffset(UIRefs.WINDOW_WIDTH, UIRefs.WINDOW_HEIGHT)
UIRefs.WINDOW_POSITION = UDim2.new(0.5, -UIRefs.WINDOW_WIDTH / 2, 0.5, -UIRefs.WINDOW_HEIGHT / 2)
UIRefs.MINIMIZED_HEIGHT = 62
UIRefs.SIDEBAR_START = 248
UIRefs.SIDEBAR_MIN = 208
UIRefs.SIDEBAR_MAX = 320
UIRefs.DIVIDER_WIDTH = 10
UIRefs.SHELL_INSET = 8
UIRefs.TITLE_BAR_HEIGHT = 44
UIRefs.BODY_TOP = UIRefs.TITLE_BAR_HEIGHT
UIRefs.FOOTER_HEIGHT = 64
UIRefs.SETTINGS_ROW_HEIGHT = 36
UIRefs.SIDEBAR_BOTTOM_RESERVE = UIRefs.FOOTER_HEIGHT + UIRefs.SETTINGS_ROW_HEIGHT + 8
UIRefs.RIGHT_CONTENT_INSET_X = 18
UIRefs.RIGHT_CONTENT_INSET_Y = 14
UIRefs.RIGHT_HEADER_HEIGHT = 44
UIRefs.CHAT_FILTER_HEIGHT = 34
UIRefs.INPUT_HEIGHT = 58
UIRefs.CHAT_TOP = UIRefs.RIGHT_HEADER_HEIGHT + 8
UIRefs.CHAT_BOTTOM_GAP = UIRefs.INPUT_HEIGHT + 12

--[[GITHUB_MODULE:SystemPrompt.lua]]
--[[GITHUB_MODULE:Sandbox.lua]]

--============================================================
--// ROOT SCREEN GUI & UNIFIED SHELL
--============================================================
local oldGui = playerGui:FindFirstChild("DeepSeekUI")
if oldGui then oldGui:Destroy() end

UIRefs.ScreenGui = create("ScreenGui", {
    Name = "DeepSeekUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 20,
}, playerGui)
pcall(function() UIRefs.ScreenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets end)

UIRefs.MainFrame = create("Frame", {
    Name = "MainWindow",
    Size = UIRefs.WINDOW_SIZE,
    Position = UIRefs.WINDOW_POSITION,
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = true,
    ZIndex = 1,
}, UIRefs.ScreenGui)
corner(UIRefs.MainFrame, ThemeEngine.RADIUS.xl)

-- Flat shell: one solid hairline around the window. No gradients, no shadow glow.
UIRefs.EdgeStroke = create("UIStroke", {
    Name = "ShellEdgeStroke",
    Color = Theme.Border,
    Thickness = 1,
    Transparency = 0.15,
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, UIRefs.MainFrame)

ThemeEngine.registerSurface(UIRefs.MainFrame, "root", {
    stroke = UIRefs.EdgeStroke,
})

UIRefs.RootScale = create("UIScale", { Name = "ShellRootScale", Scale = 1 }, UIRefs.MainFrame)

UIRefs.ToastContainer = create("Frame", {
    Name = "ToastContainer",
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -16, 1, -16),
    Size = UDim2.new(0, 290, 1, -32),
    Active = false,
    ZIndex = 160,
}, UIRefs.ScreenGui)
pcall(function() UIRefs.ToastContainer.Interactable = false end)
create("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
}, UIRefs.ToastContainer)

UIRefs.ThemeTransitionOverlay = create("Frame", {
    Name = "ThemeTransitionOverlay",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Theme.Background,
    BackgroundTransparency = 1,
    Visible = false,
    BorderSizePixel = 0,
    Active = false,
    Selectable = false,
    ZIndex = 200,
}, UIRefs.MainFrame)
corner(UIRefs.ThemeTransitionOverlay, ThemeEngine.RADIUS.xl)
RuntimeDiagnostics.ThemeTransitionOverlay = UIRefs.ThemeTransitionOverlay

--============================================================
--// TITLE BAR (APP MARK & TITLE LEFT, SEARCH CENTER, WINDOW CONTROLS RIGHT)
--============================================================
UIRefs.TitleBar = create("Frame", {
    Name = "TitleBar",
    Size = UDim2.new(1, 0, 0, UIRefs.TITLE_BAR_HEIGHT),
    BackgroundTransparency = 1,
    Active = true,
    ZIndex = 24,
}, UIRefs.MainFrame)

create("Frame", {
    Name = "TitleBarHairline",
    Position = UDim2.new(0, 0, 0, UIRefs.TITLE_BAR_HEIGHT - 1),
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Theme.Border,
    BackgroundTransparency = 0.72,
    BorderSizePixel = 0,
    ZIndex = 24,
}, UIRefs.TitleBar)

UIRefs.BrandMark = create("Frame", {
    Name = "BrandMark",
    Position = UDim2.new(0, 14, 0.5, -12),
    Size = UDim2.fromOffset(24, 24),
    BackgroundColor3 = Theme.Accent,
    BorderSizePixel = 0,
    ZIndex = 25,
}, UIRefs.TitleBar)
corner(UIRefs.BrandMark, ThemeEngine.RADIUS.sm)
ThemeEngine.registerRole(UIRefs.BrandMark, "BackgroundColor3", "Accent")
ThemeEngine.Icons.build("hub", UIRefs.BrandMark, { size = 14, colorRole = "OnAccent", zIndex = 26 })

UIRefs.BrandTitle = create("TextLabel", {
    Name = "BrandTitle",
    Position = UDim2.new(0, 46, 0, 0),
    Size = UDim2.new(0, 160, 1, 0),
    BackgroundTransparency = 1,
    Text = "Dr4gonik Hub",
    TextColor3 = Theme.PrimaryText,
    Font = Theme.FontBold,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 25,
}, UIRefs.TitleBar)

-- Centered search. It opens the chat message filter, which already exists.
UIRefs.SearchButton = create("TextButton", {
    Name = "SearchButton",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(0.36, 0, 0, 28),
    BackgroundColor3 = Theme.SegmentedBg,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 25,
}, UIRefs.TitleBar)
corner(UIRefs.SearchButton, 8)
ThemeEngine.registerSurface(UIRefs.SearchButton, "segmented", { withRimGradient = false })
ThemeEngine.bindSoftButton(UIRefs.SearchButton, { BackgroundColor3 = Theme.Hover }, 1.01)
ThemeEngine.makeSelectable(UIRefs.SearchButton, true)
create("UISizeConstraint", { MinSize = Vector2.new(120, 28), MaxSize = Vector2.new(300, 28) }, UIRefs.SearchButton)
do
    local searchRow = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 26 }, UIRefs.SearchButton)
    padding(searchRow, 10, 10, 0, 0)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, searchRow)
    local searchIc = ThemeEngine.Icons.build("search", searchRow, { size = 13, colorRole = "MutedText", zIndex = 27, centered = false })
    searchIc.LayoutOrder = 1
    create("TextLabel", {
        Size = UDim2.new(1, -22, 1, 0),
        BackgroundTransparency = 1,
        Text = "Search messages",
        TextColor3 = Theme.QuietText,
        Font = Theme.Font,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        LayoutOrder = 2,
        ZIndex = 26,
    }, searchRow)
end

--============================================================
--// SHELL MOTION, RESPONSIVE SCALING & AMBIENT ENGINE
--============================================================
do
    local shellState = {
        baseScale = 1,
        openScale = 1,
        dragLift = 0,
        dragActive = false,
        dragConn = nil,
        curX = 0,
        curY = 0,
        vx = 0,
        vy = 0,
        compact = false,
        drawerOpen = false,
    }
    UIRefs.ShellMotion = shellState

    local function applyRootScale()
        if not UIRefs.RootScale or not UIRefs.RootScale.Parent then return end
        UIRefs.RootScale.Scale = shellState.baseScale * shellState.openScale * (1 + 0.014 * shellState.dragLift)
    end
    UIRefs.ApplyRootScale = applyRootScale

    -- The name stays because SettingsView and the loader signature check use it.
    -- It re-applies the theme, surfaces and text scale after an accessibility setting changes.
    function UIRefs.RefreshGlassAndAccessibility()
        ThemeEngine.setTheme(ThemeEngine.CurrentThemeName, true)
        ThemeEngine.refreshAllSurfaces()
        ThemeEngine.refreshTextScaling()
    end
end

--============================================================
--// PANES (RESIZABLE RAIL + ADAPTIVE MOBILE DRAWER)
--============================================================
UIRefs.LeftPane = create("Frame", {
    Name = "LeftPane",
    Position = UDim2.fromOffset(UIRefs.SHELL_INSET, UIRefs.BODY_TOP),
    Size = UDim2.new(0, UIRefs.SIDEBAR_START, 1, -(UIRefs.BODY_TOP + UIRefs.SHELL_INSET)),
    BackgroundColor3 = Theme.Sidebar,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 20,
}, UIRefs.MainFrame)
corner(UIRefs.LeftPane, ThemeEngine.RADIUS.md)
ThemeEngine.registerSurface(UIRefs.LeftPane, "rail", { withRimGradient = true })

UIRefs.DrawerBackdrop = create("TextButton", {
    Name = "DrawerBackdrop",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 0.55,
    Text = "",
    AutoButtonColor = false,
    Visible = false,
    ZIndex = 18,
}, UIRefs.MainFrame)

UIRefs.RightPane = create("Frame", {
    Name = "RightPane",
    Position = UDim2.new(0, UIRefs.SHELL_INSET + UIRefs.SIDEBAR_START + 1, 0, UIRefs.BODY_TOP),
    Size = UDim2.new(1, -(UIRefs.SHELL_INSET + UIRefs.SIDEBAR_START + 1), 1, -UIRefs.BODY_TOP),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 2,
}, UIRefs.MainFrame)

UIRefs.DividerHitbox = create("Frame", {
    Name = "DividerHitbox",
    Position = UDim2.new(0, UIRefs.SHELL_INSET + UIRefs.SIDEBAR_START - UIRefs.DIVIDER_WIDTH / 2, 0, UIRefs.BODY_TOP),
    Size = UDim2.new(0, UIRefs.DIVIDER_WIDTH, 1, -(UIRefs.BODY_TOP + UIRefs.SHELL_INSET)),
    BackgroundTransparency = 1,
    Active = true,
    ZIndex = 22,
}, UIRefs.MainFrame)
UIRefs.DividerLine = create("Frame", {
    Name = "DividerLine",
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 12),
    Size = UDim2.new(0, 1, 1, -24),
    BackgroundColor3 = Theme.Border,
    BackgroundTransparency = 0.65,
    BorderSizePixel = 0,
    ZIndex = 22,
}, UIRefs.DividerHitbox)

local sidebarWidth = UIRefs.SIDEBAR_START
local function setDrawerOpen(open)
    if not UIRefs.ShellMotion.compact then return end
    UIRefs.ShellMotion.drawerOpen = open == true
    UIRefs.LeftPane.Visible = true
    UIRefs.DrawerBackdrop.Visible = UIRefs.ShellMotion.drawerOpen
    local targetX = UIRefs.ShellMotion.drawerOpen and UIRefs.SHELL_INSET or -(sidebarWidth + 16)
    tween(UIRefs.LeftPane, { Position = UDim2.fromOffset(targetX, UIRefs.BODY_TOP) }, 0.20, Enum.EasingStyle.Quart)
    if not UIRefs.ShellMotion.drawerOpen then
        task.delay(0.21, function()
            if UIRefs.ShellMotion.compact and not UIRefs.ShellMotion.drawerOpen and UIRefs.LeftPane then
                UIRefs.LeftPane.Visible = false
            end
        end)
    else
        if UIRefs.NewConvoBtn then
            pcall(function() GuiService.SelectedObject = UIRefs.NewConvoBtn end)
        end
    end
end
UIRefs.SetDrawerOpen = setDrawerOpen

UIRefs.DrawerBackdrop.Activated:Connect(function() setDrawerOpen(false) end)

local function setSidebarWidth(width)
    sidebarWidth = math.clamp(width, UIRefs.SIDEBAR_MIN, UIRefs.SIDEBAR_MAX)
    if UIRefs.ShellMotion.compact then return end
    UIRefs.LeftPane.Visible = true
    UIRefs.DrawerBackdrop.Visible = false
    UIRefs.LeftPane.Position = UDim2.fromOffset(UIRefs.SHELL_INSET, UIRefs.BODY_TOP)
    UIRefs.LeftPane.Size = UDim2.new(0, sidebarWidth, 1, -(UIRefs.BODY_TOP + UIRefs.SHELL_INSET))
    UIRefs.DividerHitbox.Visible = true
    UIRefs.DividerHitbox.Position = UDim2.new(0, UIRefs.SHELL_INSET + sidebarWidth - UIRefs.DIVIDER_WIDTH / 2, 0, UIRefs.BODY_TOP)
    UIRefs.RightPane.Position = UDim2.new(0, UIRefs.SHELL_INSET + sidebarWidth + 6, 0, UIRefs.BODY_TOP)
    UIRefs.RightPane.Size = UDim2.new(1, -(UIRefs.SHELL_INSET + sidebarWidth + 6), 1, -UIRefs.BODY_TOP)
end
UIRefs.SetSidebarWidth = setSidebarWidth
UIRefs.GetSidebarWidth = function() return sidebarWidth end

--============================================================
--// SIDEBAR SCROLL & NAVIGATION (brand, search and files moved to the title bar and nav list)
--============================================================
UIRefs.SidebarScroll = create("ScrollingFrame", {
    Name = "SidebarScroll",
    Position = UDim2.new(0, 0, 0, 0),
    Size = UDim2.new(1, 0, 1, -UIRefs.SIDEBAR_BOTTOM_RESERVE),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    ZIndex = 22,
}, UIRefs.LeftPane)
ThemeEngine.styleScrollBar(UIRefs.SidebarScroll)
create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, UIRefs.SidebarScroll)
padding(UIRefs.SidebarScroll, 12, 12, 6, 12)

-- Rail navigation rows: icon + label. The selected row gets a solid fill and a short accent bar.
local tabButtons = {}
local activeTab = "Home"
local function styleNavEntry(entry, selected)
    entry.button.BackgroundTransparency = selected and 0 or 1
    entry.bar.Visible = selected
    entry.label.Font = selected and Theme.FontBold or Theme.FontMedium
    entry.label.TextColor3 = selected and Theme.PrimaryText or Theme.MutedText
    ThemeEngine.Icons.recolor(entry.icon, selected and "PrimaryText" or "MutedText")
end
local function createNavItem(name, iconName, order)
    local button = create("TextButton", {
        Name = name:gsub("%s", "") .. "Tab",
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = Theme.Selected,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = order,
        ZIndex = 23,
    }, UIRefs.SidebarScroll)
    corner(button, 8)
    ThemeEngine.registerRole(button, "BackgroundColor3", "Selected")
    ThemeEngine.makeSelectable(button, true)

    local bar = create("Frame", {
        Name = "ActiveBar",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(3, 16),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 25,
    }, button)
    corner(bar, 2)
    ThemeEngine.registerRole(bar, "BackgroundColor3", "Accent")

    local row = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 24 }, button)
    padding(row, 12, 8, 0, 0)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 10),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, row)
    local ic = ThemeEngine.Icons.build(iconName, row, { size = 14, colorRole = "MutedText", zIndex = 25, centered = false })
    ic.LayoutOrder = 1
    local lbl = create("TextLabel", {
        Size = UDim2.new(1, -24, 1, 0),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Theme.MutedText,
        Font = Theme.FontMedium,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        LayoutOrder = 2,
        ZIndex = 25,
    }, row)

    local entry = { button = button, bar = bar, label = lbl, icon = ic }
    tabButtons[name] = entry
    styleNavEntry(entry, name == activeTab)
    button.MouseEnter:Connect(function()
        if activeTab ~= name then
            tween(lbl, { TextColor3 = Theme.PrimaryText }, 0.12)
            ThemeEngine.Icons.recolor(ic, "PrimaryText")
        end
    end)
    button.MouseLeave:Connect(function()
        if activeTab ~= name then
            tween(lbl, { TextColor3 = Theme.MutedText }, 0.12)
            ThemeEngine.Icons.recolor(ic, "MutedText")
        end
    end)
    return button
end
UIRefs.HomeTab = createNavItem("Home", "home", 2)
UIRefs.ChatTab = createNavItem("Chat", "chat", 3)
UIRefs.CoworkTab = createNavItem("Scripts", "scripts", 4)
UIRefs.CodeTab = createNavItem("Code", "code", 5)

UIRefs.NewConvoBtn = create("TextButton", {
    Name = "NewConversationButton",
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundColor3 = Theme.AccentSoft,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    LayoutOrder = 1,
    ZIndex = 23,
}, UIRefs.SidebarScroll)
corner(UIRefs.NewConvoBtn, 8)
ThemeEngine.registerSurface(UIRefs.NewConvoBtn, "card", { role = "AccentSoft", withRimGradient = false })
ThemeEngine.bindSoftButton(UIRefs.NewConvoBtn, { BackgroundColor3 = Theme.Hover }, 1.015)
do
    local inner = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 24 }, UIRefs.NewConvoBtn)
    padding(inner, 10, 10, 0, 0)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, inner)
    local plusIc = ThemeEngine.Icons.build("plus", inner, { size = 14, colorRole = "Accent", zIndex = 25, centered = false })
    plusIc.LayoutOrder = 1
    create("TextLabel", {
        Size = UDim2.new(1, -24, 1, 0), BackgroundTransparency = 1,
        Text = "New conversation", TextColor3 = Theme.PrimaryText,
        Font = Theme.FontBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 2, ZIndex = 25,
    }, inner)
end

local function createSidebarNavLink(name, iconName, order, parent)
    local button = create("TextButton", {
        Name = name:gsub("%s", "") .. "Button",
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = Theme.Selected,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = order,
        ZIndex = 23,
    }, parent or UIRefs.SidebarScroll)
    corner(button, 8)
    ThemeEngine.registerRole(button, "BackgroundColor3", "Selected")
    local row = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 24 }, button)
    padding(row, 10, 8, 0, 0)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, row)
    local ic = ThemeEngine.Icons.build(iconName, row, { size = 14, colorRole = "MutedText", zIndex = 25, centered = false })
    ic.LayoutOrder = 1
    local lbl = create("TextLabel", {
        Size = UDim2.new(1, -22, 1, 0), BackgroundTransparency = 1,
        Text = name, TextColor3 = Theme.MutedText,
        Font = Theme.FontMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 2, ZIndex = 25,
    }, row)
    ThemeEngine.bindSoftButton(button, { BackgroundTransparency = 0.25 }, 1.01)
    button.MouseEnter:Connect(function()
        tween(lbl, { TextColor3 = Theme.PrimaryText }, 0.12)
        ThemeEngine.Icons.recolor(ic, "PrimaryText")
    end)
    button.MouseLeave:Connect(function()
        tween(lbl, { TextColor3 = Theme.MutedText }, 0.12)
        ThemeEngine.Icons.recolor(ic, "MutedText")
    end)
    return button
end

-- Settings is pinned just above the profile footer, outside the scrolling list.
UIRefs.SettingsButton = createSidebarNavLink("Settings", "settings", 1, UIRefs.LeftPane)
UIRefs.SettingsButton.Position = UDim2.new(0, 8, 1, -(UIRefs.FOOTER_HEIGHT + 8 + UIRefs.SETTINGS_ROW_HEIGHT))
UIRefs.SettingsButton.Size = UDim2.new(1, -16, 0, UIRefs.SETTINGS_ROW_HEIGHT)
UIRefs.FoldersButton = createSidebarNavLink("Folders & Notes", "folder", 6)

create("Frame", {
    Name = "SidebarHairline",
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Theme.Border,
    BackgroundTransparency = 0.68,
    BorderSizePixel = 0,
    LayoutOrder = 7,
    ZIndex = 23,
}, UIRefs.SidebarScroll)

create("TextLabel", {
    Name = "RecentLabel",
    Size = UDim2.new(1, 0, 0, 16),
    BackgroundTransparency = 1,
    Text = "RECENT CHATS",
    TextColor3 = Theme.QuietText,
    Font = Theme.FontBold,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
    LayoutOrder = 8,
    ZIndex = 23,
}, UIRefs.SidebarScroll)

--============================================================
--// SIDEBAR FOOTER (DE-BOXED WITH HAIRLINE)
--============================================================
UIRefs.Footer = create("Frame", {
    Name = "ProfileFooter",
    Position = UDim2.new(0, 0, 1, -UIRefs.FOOTER_HEIGHT),
    Size = UDim2.new(1, 0, 0, UIRefs.FOOTER_HEIGHT),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 24,
}, UIRefs.LeftPane)

create("Frame", {
    Size = UDim2.new(1, -24, 0, 1),
    Position = UDim2.new(0, 12, 0, 0),
    BackgroundColor3 = Theme.Border,
    BackgroundTransparency = 0.68,
    BorderSizePixel = 0,
    ZIndex = 25,
}, UIRefs.Footer)

UIRefs.Avatar = create("ImageLabel", {
    Position = UDim2.new(0, 12, 0.5, -17),
    Size = UDim2.fromOffset(34, 34),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", player.UserId),
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 25,
}, UIRefs.Footer)
corner(UIRefs.Avatar, 99)
stroke(UIRefs.Avatar, Theme.Border, 1, 0.35)

create("TextLabel", {
    Position = UDim2.new(0, 54, 0.5, -16),
    Size = UDim2.new(1, -96, 0, 16),
    BackgroundTransparency = 1,
    Text = player.DisplayName ~= "" and player.DisplayName or player.Name,
    TextColor3 = Theme.PrimaryText,
    Font = Theme.FontBold,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 25,
}, UIRefs.Footer)

create("TextLabel", {
    Position = UDim2.new(0, 54, 0.5, 2),
    Size = UDim2.new(1, -96, 0, 14),
    BackgroundTransparency = 1,
    Text = "Dr4gonik Workspace",
    TextColor3 = Theme.QuietText,
    Font = Theme.Font,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 25,
}, UIRefs.Footer)

UIRefs.ProfileOptionsBtn = ThemeEngine.createIconButton(UIRefs.Footer, {
    name = "ProfileOptionsButton", icon = "more", size = 30, iconSize = 14, zIndex = 26,
})
UIRefs.ProfileOptionsBtn.AnchorPoint = Vector2.new(1, 0.5)
UIRefs.ProfileOptionsBtn.Position = UDim2.new(1, -10, 0.5, 0)

--============================================================
--// RIGHT STAGE & HEADER
--============================================================
UIRefs.Content = create("Frame", {
    Name = "Content",
    Position = UDim2.new(0, UIRefs.RIGHT_CONTENT_INSET_X, 0, UIRefs.RIGHT_CONTENT_INSET_Y),
    Size = UDim2.new(1, -UIRefs.RIGHT_CONTENT_INSET_X * 2, 1, -UIRefs.RIGHT_CONTENT_INSET_Y * 2),
    BackgroundTransparency = 1,
    ZIndex = 2,
}, UIRefs.RightPane)

UIRefs.RightHeader = create("Frame", {
    Name = "RightHeader",
    Size = UDim2.new(1, 0, 0, UIRefs.RIGHT_HEADER_HEIGHT),
    BackgroundTransparency = 1,
    ZIndex = 8,
}, UIRefs.Content)

create("Frame", {
    Name = "HeaderHairline",
    Position = UDim2.new(0, 0, 0, UIRefs.RIGHT_HEADER_HEIGHT - 1),
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Theme.Border,
    BackgroundTransparency = 0.72,
    BorderSizePixel = 0,
    ZIndex = 8,
}, UIRefs.Content)

UIRefs.HeaderLayout = create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, UIRefs.RightHeader)

UIRefs.MobileDrawerBtn = ThemeEngine.createIconButton(UIRefs.RightHeader, {
    name = "MenuButton", icon = "menu", size = 32, iconSize = 15, order = 1, zIndex = 10,
})
UIRefs.MobileDrawerBtn.Visible = false
UIRefs.MobileDrawerBtn.Activated:Connect(function()
    setDrawerOpen(not UIRefs.ShellMotion.drawerOpen)
end)

UIRefs.NavButtons = create("Frame", {
    Name = "BackForwardButtons",
    Size = UDim2.fromOffset(66, 30),
    BackgroundTransparency = 1,
    LayoutOrder = 2,
    ZIndex = 9,
}, UIRefs.RightHeader)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, UIRefs.NavButtons)

UIRefs.BackButton = ThemeEngine.createIconButton(UIRefs.NavButtons, {
    name = "BackButton", icon = "chevronLeft", size = 30, iconSize = 14, order = 1, zIndex = 10,
})
UIRefs.ForwardButton = ThemeEngine.createIconButton(UIRefs.NavButtons, {
    name = "ForwardButton", icon = "chevronRight", size = 30, iconSize = 14, order = 2, zIndex = 10,
})

UIRefs.TitleGroup = create("Frame", {
    Name = "TitleDragRegion",
    Size = UDim2.new(0, 100, 1, 0),
    BackgroundTransparency = 1,
    Active = true,
    LayoutOrder = 3,
    ZIndex = 8,
}, UIRefs.RightHeader)
create("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, UIRefs.TitleGroup)

UIRefs.ChatTitle = create("TextLabel", {
    Name = "ChatTitle",
    Position = UDim2.new(0, 2, 0, 2),
    Size = UDim2.new(1, -4, 0, 20),
    BackgroundTransparency = 1,
    Text = "Dr4gonik Hub",
    TextColor3 = Theme.PrimaryText,
    Font = Theme.FontBold,
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 9,
}, UIRefs.TitleGroup)

UIRefs.ChatSub = create("TextLabel", {
    Name = "ChatSubtitle",
    Position = UDim2.new(0, 2, 0, 22),
    Size = UDim2.new(1, -4, 0, 15),
    BackgroundTransparency = 1,
    Text = "Script library",
    TextColor3 = Theme.MutedText,
    Font = Theme.Font,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 9,
}, UIRefs.TitleGroup)

-- Live status pill: link state (API key present?) + local clock. Hidden in the compact layout.
UIRefs.StatusCluster = create("Frame", {
    Name = "StatusCluster",
    Size = UDim2.fromOffset(0, 24),
    AutomaticSize = Enum.AutomaticSize.X,
    BackgroundColor3 = Theme.PanelRaised,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    LayoutOrder = 4,
    ZIndex = 9,
}, UIRefs.RightHeader)
corner(UIRefs.StatusCluster, 12)
ThemeEngine.registerSurface(UIRefs.StatusCluster, "pill", { withRimGradient = false })
padding(UIRefs.StatusCluster, 10, 11, 0, 0)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, UIRefs.StatusCluster)
UIRefs.StatusDot = create("Frame", {
    Name = "StatusDot",
    Size = UDim2.fromOffset(7, 7),
    BackgroundColor3 = Theme.Success,
    BorderSizePixel = 0,
    LayoutOrder = 1,
    ZIndex = 10,
}, UIRefs.StatusCluster)
corner(UIRefs.StatusDot, 4)
UIRefs.StatusLabel = create("TextLabel", {
    Name = "StatusLabel",
    Size = UDim2.fromOffset(0, 24),
    AutomaticSize = Enum.AutomaticSize.X,
    BackgroundTransparency = 1,
    Text = "LINKED · --:--",
    TextColor3 = Theme.MutedText,
    Font = Theme.FontCode,
    TextSize = 10,
    LayoutOrder = 2,
    ZIndex = 10,
}, UIRefs.StatusCluster)

function UIRefs.RefreshStatusCluster()
    if not UIRefs.StatusLabel or not UIRefs.StatusLabel.Parent then return end
    local linked = type(AI.ApiKey) == "string" and AI.ApiKey ~= ""
    local okTime, clock = pcall(os.date, "%H:%M")
    UIRefs.StatusLabel.Text = (linked and "LINKED" or "NO KEY") .. " · " .. ((okTime and type(clock) == "string") and clock or "--:--")
    UIRefs.StatusDot.BackgroundColor3 = linked and Theme.Success or Theme.Warning
end
UIRefs.RefreshStatusCluster()
task.spawn(function()
    while UIRefs.StatusLabel and UIRefs.StatusLabel.Parent do
        task.wait(5)
        UIRefs.RefreshStatusCluster()
    end
end)

UIRefs.CompactTabs = create("Frame", {
    Name = "CompactTabs",
    Size = UDim2.fromOffset(128, 30),
    BackgroundColor3 = Theme.SegmentedBg,
    BorderSizePixel = 0,
    Visible = false,
    LayoutOrder = 5,
    ZIndex = 9,
}, UIRefs.RightHeader)
corner(UIRefs.CompactTabs, 8)
ThemeEngine.registerSurface(UIRefs.CompactTabs, "segmented", { withRimGradient = false })
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 3),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, UIRefs.CompactTabs)

-- Window controls sit at the right end of the title bar.
UIRefs.WindowControls = create("Frame", {
    Name = "WindowControls",
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -10, 0.5, 0),
    Size = UDim2.fromOffset(102, 30),
    BackgroundTransparency = 1,
    ZIndex = 26,
}, UIRefs.TitleBar)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, UIRefs.WindowControls)

UIRefs.MinBtn = ThemeEngine.createIconButton(UIRefs.WindowControls, {
    name = "MinimizeButton", icon = "minimize", size = 30, iconSize = 14, order = 1, zIndex = 10,
})
UIRefs.MaxBtn = ThemeEngine.createIconButton(UIRefs.WindowControls, {
    name = "MaximizeButton", icon = "maximize", size = 30, iconSize = 13, order = 2, zIndex = 10,
})
UIRefs.CloseBtn = ThemeEngine.createIconButton(UIRefs.WindowControls, {
    name = "CloseButton", icon = "close", size = 30, iconSize = 13, order = 3, zIndex = 10,
    hoverRole = "Danger", hoverIconRole = "White",
})

--============================================================
--// CHAT STATE, FILTER BAR & CHAT DISPLAY
--============================================================
local conversations = {}
local selectedConversationId = nil
local conversationRows = {}
local conversationButtons = {}
local conversationOptions = {}
local messageOrder = 0
local chatHasContent = false
local activeView = "chat"
local setActiveTab

UIRefs.ChatStage = create("Frame", {
    Name = "ChatStage",
    Position = UDim2.new(0, 0, 0, UIRefs.CHAT_TOP),
    Size = UDim2.new(1, 0, 1, -(UIRefs.CHAT_TOP + UIRefs.CHAT_BOTTOM_GAP)),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 2,
}, UIRefs.Content)

UIRefs.ChatFilterBar = create("Frame", {
    Name = "ChatFilterBar",
    Size = UDim2.new(1, 0, 0, UIRefs.CHAT_FILTER_HEIGHT),
    BackgroundTransparency = 1,
    ZIndex = 6,
}, UIRefs.ChatStage)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, UIRefs.ChatFilterBar)

UIRefs.ChatFilterPills = create("Frame", {
    Name = "FilterPills",
    Size = UDim2.fromOffset(200, 28),
    BackgroundColor3 = Theme.SegmentedBg,
    BorderSizePixel = 0,
    LayoutOrder = 1,
    ZIndex = 7,
}, UIRefs.ChatFilterBar)
corner(UIRefs.ChatFilterPills, 8)
ThemeEngine.registerSurface(UIRefs.ChatFilterPills, "segmented", { withRimGradient = false })
padding(UIRefs.ChatFilterPills, 3, 3, 3, 3)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 3),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, UIRefs.ChatFilterPills)

UIRefs.ChatFilterButtons = {}
for idx, mode in ipairs({ "All", "Chat", "Tools", "Errors" }) do
    local pill = create("TextButton", {
        Name = "Filter_" .. mode,
        Size = UDim2.fromOffset(46, 22),
        BackgroundColor3 = Theme.Hover,
        BackgroundTransparency = AI.ChatFilterMode == mode and 0 or 1,
        BorderSizePixel = 0,
        Text = mode,
        TextColor3 = AI.ChatFilterMode == mode and Theme.PrimaryText or Theme.MutedText,
        Font = AI.ChatFilterMode == mode and Theme.FontBold or Theme.FontMedium,
        TextSize = 10,
        AutoButtonColor = false,
        LayoutOrder = idx,
        ZIndex = 8,
    }, UIRefs.ChatFilterPills)
    corner(pill, 5)
    ThemeEngine.makeSelectable(pill, true)
    UIRefs.ChatFilterButtons[mode] = pill
end

UIRefs.ChatSearchBox = create("TextBox", {
    Name = "ChatSearchBox",
    Size = UDim2.new(0, 90, 0, 28),
    BackgroundColor3 = Theme.Panel,
    BackgroundTransparency = 0.28,
    BorderSizePixel = 0,
    Text = "",
    PlaceholderText = "Filter messages…",
    PlaceholderColor3 = Theme.QuietText,
    TextColor3 = Theme.PrimaryText,
    Font = Theme.Font,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    ClearTextOnFocus = false,
    LayoutOrder = 2,
    ZIndex = 7,
}, UIRefs.ChatFilterBar)
corner(UIRefs.ChatSearchBox, 8)
padding(UIRefs.ChatSearchBox, 8, 8, 0, 0)
ThemeEngine.registerSurface(UIRefs.ChatSearchBox, "card", { withRimGradient = false })
create("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, UIRefs.ChatSearchBox)

UIRefs.ChatCountPill = create("TextLabel", {
    Name = "ChatCountPill",
    Size = UDim2.fromOffset(0, 24),
    AutomaticSize = Enum.AutomaticSize.X,
    BackgroundColor3 = Theme.SegmentedBg,
    BorderSizePixel = 0,
    Text = "0 msgs",
    TextColor3 = Theme.MutedText,
    Font = Theme.FontCode,
    TextSize = 10,
    LayoutOrder = 3,
    ZIndex = 7,
}, UIRefs.ChatFilterBar)
corner(UIRefs.ChatCountPill, 12)
padding(UIRefs.ChatCountPill, 10, 10, 0, 0)
ThemeEngine.registerSurface(UIRefs.ChatCountPill, "segmented", { withRimGradient = false })

UIRefs.ChatMuteBtn = ThemeEngine.createIconButton(UIRefs.ChatFilterBar, {
    name = "ChatMuteButton",
    icon = AI.ChatMuteNotifications and "mute" or "bell",
    size = 28, iconSize = 14, order = 4, zIndex = 8,
    iconRole = AI.ChatMuteNotifications and "Danger" or "MutedText",
})

UIRefs.ChatDisplay = create("ScrollingFrame", {
    Name = "ChatDisplay",
    Position = UDim2.new(0, 0, 0, UIRefs.CHAT_FILTER_HEIGHT + 6),
    Size = UDim2.new(1, 0, 1, -(UIRefs.CHAT_FILTER_HEIGHT + 6)),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    ZIndex = 3,
}, UIRefs.ChatStage)
ThemeEngine.styleScrollBar(UIRefs.ChatDisplay)
create("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, UIRefs.ChatDisplay)
padding(UIRefs.ChatDisplay, 2, 8, 6, 12)

do
    local recountQueued = false
    local function recount()
        recountQueued = false
        if not UIRefs.ChatCountPill or not UIRefs.ChatCountPill.Parent then return end
        local n = 0
        for _, child in ipairs(UIRefs.ChatDisplay:GetChildren()) do
            if child.Name == "MessageRow" and child:GetAttribute("SearchText") ~= nil then n = n + 1 end
        end
        UIRefs.ChatCountPill.Text = tostring(n) .. (n == 1 and " msg" or " msgs")
    end
    local function queueRecount()
        if recountQueued then return end
        recountQueued = true
        task.defer(recount)
    end
    UIRefs.ChatDisplay.ChildAdded:Connect(queueRecount)
    UIRefs.ChatDisplay.ChildRemoved:Connect(queueRecount)
end

UIRefs.EmptyChatLabel = create("TextLabel", {
    Name = "EmptyState",
    Position = UDim2.new(0, 0, 0, UIRefs.CHAT_FILTER_HEIGHT + 6),
    Size = UDim2.new(1, 0, 1, -(UIRefs.CHAT_FILTER_HEIGHT + 6)),
    BackgroundTransparency = 1,
    Text = "A calmer workspace for Roblox scripting.\n\nSelect a conversation or type a prompt below.",
    TextColor3 = Theme.MutedText,
    Font = Theme.Font,
    TextSize = 14,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Center,
    TextYAlignment = Enum.TextYAlignment.Center,
    ZIndex = 4,
}, UIRefs.ChatStage)

UIRefs.JumpToLatestBtn = create("TextButton", {
    Name = "JumpToLatestButton",
    AnchorPoint = Vector2.new(0.5, 1),
    Position = UDim2.new(0.5, 0, 1, -8),
    Size = UDim2.fromOffset(132, 30),
    BackgroundColor3 = Theme.PanelRaised,
    BorderSizePixel = 0,
    Text = "",
    Visible = false,
    AutoButtonColor = false,
    ZIndex = 12,
}, UIRefs.ChatStage)
corner(UIRefs.JumpToLatestBtn, 99)
ThemeEngine.registerSurface(UIRefs.JumpToLatestBtn, "popup", { withRimGradient = true })
ThemeEngine.bindSoftButton(UIRefs.JumpToLatestBtn, { BackgroundColor3 = Theme.Hover }, 1.04)
do
    local row = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 13 }, UIRefs.JumpToLatestBtn)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, row)
    local ic = ThemeEngine.Icons.build("jumpDown", row, { size = 12, colorRole = "Accent", zIndex = 14, centered = false })
    ic.LayoutOrder = 1
    create("TextLabel", {
        Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1, Text = "Jump to latest",
        TextColor3 = Theme.PrimaryText, Font = Theme.FontBold, TextSize = 11,
        LayoutOrder = 2, ZIndex = 14,
    }, row)
end

--============================================================
--// CODE EDITOR TAB
--============================================================
UIRefs.ScriptUI = {}
UIRefs.CodeEditorFrame = create("Frame", {
    Name = "CodeEditorFrame",
    Position = UDim2.new(0, 0, 0, UIRefs.CHAT_TOP),
    Size = UDim2.new(1, 0, 1, -(UIRefs.CHAT_TOP + 6)),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 4,
}, UIRefs.Content)

UIRefs.CodePanel = create("Frame", {
    Name = "CodePanel",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, UIRefs.CodeEditorFrame)
corner(UIRefs.CodePanel, 14)
ThemeEngine.registerSurface(UIRefs.CodePanel, "card", { withRimGradient = true })

UIRefs.CodeHeader = create("Frame", {
    Name = "CodeHeader",
    Size = UDim2.new(1, 0, 0, 36),
    BackgroundColor3 = Theme.PanelRaised,
    BorderSizePixel = 0,
    ZIndex = 5,
}, UIRefs.CodePanel)
ThemeEngine.registerSurface(UIRefs.CodeHeader, "well", { withRimGradient = false, withRim = false })
UIRefs.CodeHeaderTitle = create("TextLabel", {
    Position = UDim2.new(0, 14, 0, 0),
    Size = UDim2.new(1, -28, 1, 0),
    BackgroundTransparency = 1,
    Text = "script.lua",
    TextColor3 = Theme.MutedText,
    Font = Theme.FontCode,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 6,
}, UIRefs.CodeHeader)

UIRefs.CodeToolbar = create("Frame", {
    Name = "CodeToolbar",
    Position = UDim2.new(0, 0, 0, 36),
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 5,
}, UIRefs.CodePanel)
padding(UIRefs.CodeToolbar, 10, 10, 8, 8)
create("Frame", {
    Name = "CodeToolbarHairline",
    Position = UDim2.new(0, 0, 0, 83),
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Theme.Border,
    BackgroundTransparency = 0.72,
    BorderSizePixel = 0,
    ZIndex = 5,
}, UIRefs.CodePanel)

create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, UIRefs.CodeToolbar)

local function makeToolbarInput(name, placeholder, flexWeight, order)
    local clip = create("Frame", {
        Name = name .. "Clip",
        Size = UDim2.new(0, 80, 1, 0),
        BackgroundColor3 = Theme.SegmentedBg,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        LayoutOrder = order,
        ZIndex = 6,
    }, UIRefs.CodeToolbar)
    corner(clip, 7)
    ThemeEngine.registerSurface(clip, "segmented", { withRimGradient = false })
    create("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, clip)
    local box = create("TextBox", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        PlaceholderText = placeholder,
        TextColor3 = Theme.PrimaryText,
        PlaceholderColor3 = Theme.QuietText,
        Font = Theme.Font,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = false,
        ClearTextOnFocus = false,
        ZIndex = 7,
    }, clip)
    padding(box, 9, 9, 0, 0)
    ThemeEngine.makeSelectable(box, true)
    return clip, box
end

UIRefs.ScriptUI.NameBoxClip, UIRefs.ScriptUI.NameBox = makeToolbarInput("NameBox", "Script name", 1, 1)
UIRefs.ScriptUI.DescriptionBoxClip, UIRefs.ScriptUI.DescriptionBox = makeToolbarInput("DescriptionBox", "Description", 1, 2)

UIRefs.SaveAsBtn = create("TextButton", {
    Name = "SaveAsButton",
    Size = UDim2.fromOffset(72, 32),
    BackgroundColor3 = Theme.Accent,
    BorderSizePixel = 0,
    Text = "Save As",
    TextColor3 = Theme.OnAccent,
    Font = Theme.FontBold,
    TextSize = 11,
    AutoButtonColor = false,
    LayoutOrder = 3,
    ZIndex = 6,
}, UIRefs.CodeToolbar)
corner(UIRefs.SaveAsBtn, 7)
ThemeEngine.bindSoftButton(UIRefs.SaveAsBtn, { BackgroundColor3 = Theme.AccentHover }, 1.03)

UIRefs.SaveScriptBtn = create("TextButton", {
    Name = "SaveScriptButton",
    Size = UDim2.fromOffset(76, 32),
    BackgroundColor3 = Theme.PanelRaised,
    BorderSizePixel = 0,
    Text = "Save",
    TextColor3 = Theme.PrimaryText,
    Font = Theme.FontBold,
    TextSize = 11,
    AutoButtonColor = false,
    LayoutOrder = 4,
    ZIndex = 6,
}, UIRefs.CodeToolbar)
corner(UIRefs.SaveScriptBtn, 7)
ThemeEngine.registerSurface(UIRefs.SaveScriptBtn, "well", { withRimGradient = false })
ThemeEngine.bindSoftButton(UIRefs.SaveScriptBtn, { BackgroundColor3 = Theme.Hover }, 1.03)

UIRefs.ScriptUI.NameBox:GetPropertyChangedSignal("Text"):Connect(function()
    UIRefs.CodeHeaderTitle.Text = (UIRefs.ScriptUI.NameBox.Text ~= "" and UIRefs.ScriptUI.NameBox.Text or "script") .. ".lua"
end)

UIRefs.CodeFooter = create("Frame", {
    Name = "CodeFooter",
    Position = UDim2.new(0, 0, 1, -48),
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = Theme.PanelRaised,
    BorderSizePixel = 0,
    ZIndex = 5,
}, UIRefs.CodePanel)
ThemeEngine.registerSurface(UIRefs.CodeFooter, "well", { withRimGradient = false, withRim = false })
create("Frame", {
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Theme.Border,
    BackgroundTransparency = 0.72,
    BorderSizePixel = 0,
    ZIndex = 6,
}, UIRefs.CodeFooter)

UIRefs.CodeScroll = create("ScrollingFrame", {
    Position = UDim2.new(0, 10, 0, 90),
    Size = UDim2.new(1, -20, 1, -144),
    BackgroundTransparency = 1,
    ScrollingDirection = Enum.ScrollingDirection.XY,
    CanvasSize = UDim2.new(0, 0, 0, 200),
    ZIndex = 5,
}, UIRefs.CodePanel)
ThemeEngine.styleScrollBar(UIRefs.CodeScroll)

UIRefs.CodeTextBox = create("TextBox", {
    Size = UDim2.new(1, -12, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1,
    Text = "-- Write your code here\n\nlocal function hello(name)\n    print(\"Hello, \" .. name .. \"!\")\nend\n\nhello(\"Dr4gonik Hub\")",
    TextColor3 = Theme.PrimaryText,
    Font = Theme.FontCode,
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    ClearTextOnFocus = false,
    MultiLine = true,
    TextWrapped = false,
    ZIndex = 6,
}, UIRefs.CodeScroll)
padding(UIRefs.CodeTextBox, 4, 4, 4, 4)

UIRefs.RunBtn = create("TextButton", {
    Name = "RunButton",
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -12, 0.5, 0),
    Size = UDim2.fromOffset(86, 32),
    BackgroundColor3 = Theme.Accent,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 6,
}, UIRefs.CodeFooter)
corner(UIRefs.RunBtn, 8)
ThemeEngine.bindSoftButton(UIRefs.RunBtn, { BackgroundColor3 = Theme.AccentHover }, 1.04)
do
    local row = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7 }, UIRefs.RunBtn)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, row)
    local ic = ThemeEngine.Icons.build("play", row, { size = 12, colorRole = "OnAccent", zIndex = 8, centered = false })
    ic.LayoutOrder = 1
    create("TextLabel", {
        Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1, Text = "Run", TextColor3 = Theme.OnAccent,
        Font = Theme.FontBold, TextSize = 12, LayoutOrder = 2, ZIndex = 8,
    }, row)
end

UIRefs.CodeStatusLabel = create("TextLabel", {
    Position = UDim2.new(0, 14, 0, 0),
    Size = UDim2.new(1, -114, 1, 0),
    BackgroundTransparency = 1,
    Text = "Ready · sandbox executor",
    TextColor3 = Theme.MutedText,
    Font = Theme.FontCode,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 6,
}, UIRefs.CodeFooter)

UIRefs.RunBtn.Activated:Connect(function()
    local entry = runInSandbox(UIRefs.CodeTextBox.Text)
    if entry.ok then
        local out = entry.output ~= "" and entry.output or (entry.result or "(no output)")
        UIRefs.CodeStatusLabel.Text = "OK · " .. tostring(out):sub(1, 120)
        UIRefs.CodeStatusLabel.TextColor3 = Theme.Success
    else
        UIRefs.CodeStatusLabel.Text = "ERR · " .. tostring(entry.error):sub(1, 120)
        UIRefs.CodeStatusLabel.TextColor3 = Theme.Danger
    end
end)

--============================================================
--// SCRIPTS LIBRARY VIEW
--============================================================
UIRefs.ScriptUI.View = create("Frame", {
    Name = "ScriptsView",
    Position = UDim2.new(0, 0, 0, UIRefs.CHAT_TOP),
    Size = UDim2.new(1, 0, 1, -(UIRefs.CHAT_TOP + 6)),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 4,
}, UIRefs.Content)

local scriptTopBar = create("Frame", {
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundTransparency = 1,
    ZIndex = 6,
}, UIRefs.ScriptUI.View)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, scriptTopBar)

UIRefs.ScriptSearchBox = create("TextBox", {
    Name = "ScriptSearchBox",
    Size = UDim2.new(0, 120, 0, 36),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    Text = "",
    PlaceholderText = "Search scripts…",
    PlaceholderColor3 = Theme.QuietText,
    TextColor3 = Theme.PrimaryText,
    Font = Theme.Font,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    ClearTextOnFocus = false,
    LayoutOrder = 1,
    ZIndex = 6,
}, scriptTopBar)
corner(UIRefs.ScriptSearchBox, 9)
padding(UIRefs.ScriptSearchBox, 12, 12, 0, 0)
ThemeEngine.registerSurface(UIRefs.ScriptSearchBox, "card", { withRimGradient = false })
ThemeEngine.makeSelectable(UIRefs.ScriptSearchBox, true)
create("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, UIRefs.ScriptSearchBox)

UIRefs.NewScriptBtn = create("TextButton", {
    Name = "NewScriptButton",
    Size = UDim2.fromOffset(118, 36),
    BackgroundColor3 = Theme.Accent,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    LayoutOrder = 2,
    ZIndex = 6,
}, scriptTopBar)
corner(UIRefs.NewScriptBtn, 9)
ThemeEngine.bindSoftButton(UIRefs.NewScriptBtn, { BackgroundColor3 = Theme.AccentHover }, 1.03)
do
    local row = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7 }, UIRefs.NewScriptBtn)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, row)
    local ic = ThemeEngine.Icons.build("plus", row, { size = 13, colorRole = "OnAccent", zIndex = 8, centered = false })
    ic.LayoutOrder = 1
    create("TextLabel", {
        Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1, Text = "New Script", TextColor3 = Theme.OnAccent,
        Font = Theme.FontBold, TextSize = 12, LayoutOrder = 2, ZIndex = 8,
    }, row)
end

UIRefs.NewScriptBtn.Activated:Connect(function()
    UIRefs.CodeTextBox.Text = "-- New script"
    UIRefs.ScriptUI.NameBox.Text = "NewScript"
    UIRefs.ScriptUI.DescriptionBox.Text = "A saved Lua script"
    UIRefs.ScriptUI.LoadedName = nil
    setActiveTab("Code")
end)

UIRefs.ScriptUI.Hint = create("TextLabel", {
    Position = UDim2.new(0, 2, 0, 44),
    Size = UDim2.new(1, -4, 0, 20),
    BackgroundTransparency = 1,
    Text = "Saved scripts · Edit opens workspace · Execute runs in sandbox",
    TextColor3 = Theme.QuietText,
    Font = Theme.Font,
    TextSize = 11,
    TextTruncate = Enum.TextTruncate.AtEnd,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 5,
}, UIRefs.ScriptUI.View)

UIRefs.ScriptUI.List = create("ScrollingFrame", {
    Position = UDim2.new(0, 0, 0, 68),
    Size = UDim2.new(1, 0, 1, -68),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    ZIndex = 4,
}, UIRefs.ScriptUI.View)
ThemeEngine.styleScrollBar(UIRefs.ScriptUI.List)
create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, UIRefs.ScriptUI.List)
padding(UIRefs.ScriptUI.List, 2, 8, 2, 10)

function UIRefs.ScriptUI.refreshCards()
    for _, child in ipairs(UIRefs.ScriptUI.List:GetChildren()) do
        if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then child:Destroy() end
    end
    local items = _G.listHubScripts()
    local q = (UIRefs.ScriptSearchBox.Text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local filtered = {}
    for _, item in ipairs(items) do
        if q == "" or item.name:lower():find(q, 1, true) or tostring(item.description or ""):lower():find(q, 1, true) then
            filtered[#filtered + 1] = item
        end
    end

    if #filtered == 0 then
        local emptyCard = create("Frame", {
            Name = "EmptyScriptsCard",
            Size = UDim2.new(1, 0, 0, 112),
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            ZIndex = 5,
        }, UIRefs.ScriptUI.List)
        corner(emptyCard, 12)
        ThemeEngine.registerSurface(emptyCard, "card", { withRimGradient = true })

        local emblem = create("Frame", {
            Position = UDim2.new(0, 16, 0.5, -18),
            Size = UDim2.fromOffset(36, 36),
            BackgroundColor3 = Theme.AccentSoft,
            BorderSizePixel = 0,
            ZIndex = 6,
        }, emptyCard)
        corner(emblem, 9)
        ThemeEngine.Icons.build("code", emblem, { size = 18, colorRole = "Accent", zIndex = 7 })

        create("TextLabel", {
            Position = UDim2.new(0, 64, 0, 24),
            Size = UDim2.new(1, -172, 0, 20),
            BackgroundTransparency = 1,
            Text = #items == 0 and "No saved scripts yet" or "No scripts match \"" .. q .. "\"",
            TextColor3 = Theme.PrimaryText,
            Font = Theme.FontBold,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 6,
        }, emptyCard)
        create("TextLabel", {
            Position = UDim2.new(0, 64, 0, 46),
            Size = UDim2.new(1, -172, 0, 42),
            BackgroundTransparency = 1,
            Text = #items == 0 and "Create a script in the Code workspace and save it for one-tap execution." or "Clear your search filter to see all saved scripts.",
            TextColor3 = Theme.MutedText,
            Font = Theme.Font,
            TextSize = 11,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            ZIndex = 6,
        }, emptyCard)

        local openCodeButton = create("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -14, 0.5, 0),
            Size = UDim2.fromOffset(92, 32),
            BackgroundColor3 = Theme.Accent,
            BorderSizePixel = 0,
            Text = #items == 0 and "Open Code" or "Clear",
            TextColor3 = Theme.OnAccent,
            Font = Theme.FontBold,
            TextSize = 11,
            AutoButtonColor = false,
            ZIndex = 7,
        }, emptyCard)
        corner(openCodeButton, 8)
        ThemeEngine.bindSoftButton(openCodeButton, { BackgroundColor3 = Theme.AccentHover }, 1.03)
        openCodeButton.Activated:Connect(function()
            if #items == 0 then setActiveTab("Code") else UIRefs.ScriptSearchBox.Text = "" end
        end)
        return
    end

    for i, item in ipairs(filtered) do
        local card = create("Frame", {
            Name = "ScriptCard_" .. item.name,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            LayoutOrder = i,
            ZIndex = 5,
        }, UIRefs.ScriptUI.List)
        corner(card, 12)
        ThemeEngine.registerSurface(card, "card", { withRimGradient = false })
        padding(card, 14, 14, 12, 12)
        create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, card)

        create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 20),
            BackgroundTransparency = 1,
            Text = item.name,
            TextColor3 = Theme.PrimaryText,
            Font = Theme.FontBold,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            LayoutOrder = 1,
            ZIndex = 6,
        }, card)

        create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = tostring(item.description or "Saved Lua script"),
            TextColor3 = Theme.MutedText,
            Font = Theme.Font,
            TextSize = 11,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 2,
            ZIndex = 6,
        }, card)

        local actions = create("Frame", {
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundTransparency = 1,
            LayoutOrder = 3,
            ZIndex = 6,
        }, card)
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, actions)

        local del = ThemeEngine.createIconButton(actions, {
            name = "DeleteScriptBtn", icon = "trash", size = 30, iconSize = 13, order = 1, zIndex = 7,
            hoverRole = "Danger", hoverIconRole = "White",
        })
        local edit = create("TextButton", {
            Size = UDim2.fromOffset(66, 30),
            BackgroundColor3 = Theme.PanelRaised,
            BorderSizePixel = 0,
            Text = "Edit",
            TextColor3 = Theme.PrimaryText,
            Font = Theme.FontBold,
            TextSize = 11,
            AutoButtonColor = false,
            LayoutOrder = 2,
            ZIndex = 7,
        }, actions)
        corner(edit, 7)
        ThemeEngine.registerSurface(edit, "well", { withRimGradient = false })
        ThemeEngine.bindSoftButton(edit, { BackgroundColor3 = Theme.Hover }, 1.03)

        local exec = create("TextButton", {
            Size = UDim2.fromOffset(82, 30),
            BackgroundColor3 = Theme.Accent,
            BorderSizePixel = 0,
            Text = "Execute",
            TextColor3 = Theme.OnAccent,
            Font = Theme.FontBold,
            TextSize = 11,
            AutoButtonColor = false,
            LayoutOrder = 3,
            ZIndex = 7,
        }, actions)
        corner(exec, 7)
        ThemeEngine.bindSoftButton(exec, { BackgroundColor3 = Theme.AccentHover }, 1.03)

        del.Activated:Connect(function()
            local deleted, message = false, "Delete handler unavailable."
            if _G.deleteHubScript then deleted, message = _G.deleteHubScript(item.name) end
            if deleted then
                UIRefs.ScriptUI.Hint.Text = message or ("Deleted " .. item.name)
                UIRefs.ScriptUI.Hint.TextColor3 = Theme.QuietText
                UIRefs.ScriptUI.refreshCards()
                ThemeEngine.Notify("Deleted " .. item.name, "info", 2.0)
            else
                UIRefs.ScriptUI.Hint.Text = "Delete failed: " .. tostring(message)
                UIRefs.ScriptUI.Hint.TextColor3 = Theme.Danger
            end
        end)

        edit.Activated:Connect(function()
            UIRefs.CodeTextBox.Text = item.source or (_G.readHubScript(item.name) or "")
            UIRefs.ScriptUI.NameBox.Text = item.name
            UIRefs.ScriptUI.LoadedName = item.name
            UIRefs.ScriptUI.DescriptionBox.Text = item.description or "Edited Lua script"
            UIRefs.CodeHeaderTitle.Text = item.name .. ".lua"
            setActiveTab("Code")
        end)

        exec.Activated:Connect(function()
            local result = _G.runHubScript(item.name)
            UIRefs.ScriptUI.Hint.Text = result.ok
                and ("Executed " .. item.name .. " · " .. tostring(result.output or result.result or "OK"):sub(1, 120))
                or ("Failed: " .. tostring(result.error):sub(1, 120))
            UIRefs.ScriptUI.Hint.TextColor3 = result.ok and Theme.Success or Theme.Danger
            ThemeEngine.Notify(result.ok and ("Ran " .. item.name) or ("Error in " .. item.name), result.ok and "success" or "error", 2.2)
        end)
    end
end
UIRefs.ScriptSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    if UIRefs.ScriptUI.View.Visible then UIRefs.ScriptUI.refreshCards() end
end)

--============================================================
--// SAVE AS POPUP
--============================================================
UIRefs.SaveAsBackdrop = create("TextButton", {
    Name = "SaveAsBackdrop",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 0.45,
    Text = "",
    AutoButtonColor = false,
    Visible = false,
    ZIndex = 99,
}, UIRefs.MainFrame)

UIRefs.SaveAsPopup = create("Frame", {
    Name = "SaveAsPopup",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(300, 360),
    BackgroundColor3 = Theme.PanelRaised,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 100,
}, UIRefs.MainFrame)
corner(UIRefs.SaveAsPopup, 14)
ThemeEngine.registerSurface(UIRefs.SaveAsPopup, "popup", { withRimGradient = true })

create("TextLabel", {
    Position = UDim2.new(0, 16, 0, 12),
    Size = UDim2.new(1, -60, 0, 22),
    BackgroundTransparency = 1,
    Text = "Overwrite Script",
    TextColor3 = Theme.PrimaryText,
    Font = Theme.FontBold,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 101,
}, UIRefs.SaveAsPopup)

local saveAsClose = ThemeEngine.createIconButton(UIRefs.SaveAsPopup, {
    name = "SaveAsClose", icon = "close", size = 26, iconSize = 12, zIndex = 102,
})
saveAsClose.AnchorPoint = Vector2.new(1, 0)
saveAsClose.Position = UDim2.new(1, -10, 0, 10)

UIRefs.SaveAsList = create("ScrollingFrame", {
    Position = UDim2.new(0, 12, 0, 44),
    Size = UDim2.new(1, -24, 1, -56),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    ZIndex = 101,
}, UIRefs.SaveAsPopup)
ThemeEngine.styleScrollBar(UIRefs.SaveAsList)
create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, UIRefs.SaveAsList)
padding(UIRefs.SaveAsList, 2, 4, 2, 4)

local function closeSaveAsPopup()
    UIRefs.SaveAsPopup.Visible = false
    UIRefs.SaveAsBackdrop.Visible = false
    if UIRefs.PreviousSelection and UIRefs.PreviousSelection.Parent then
        pcall(function() GuiService.SelectedObject = UIRefs.PreviousSelection end)
        UIRefs.PreviousSelection = nil
    end
end
UIRefs.SaveAsBackdrop.Activated:Connect(closeSaveAsPopup)
saveAsClose.Activated:Connect(closeSaveAsPopup)

UIRefs.SaveAsBtn.Activated:Connect(function()
    for _, child in ipairs(UIRefs.SaveAsList:GetChildren()) do
        if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then child:Destroy() end
    end
    local items = _G.listHubScripts()
    local firstBtn
    if #items == 0 then
        create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1,
            Text = "No existing scripts found.", TextColor3 = Theme.MutedText,
            Font = Theme.Font, TextSize = 12, ZIndex = 101,
        }, UIRefs.SaveAsList)
    else
        for i, item in ipairs(items) do
            local btn = create("TextButton", {
                Size = UDim2.new(1, 0, 0, 36),
                BackgroundColor3 = Theme.Panel,
                BorderSizePixel = 0,
                Text = item.name,
                TextColor3 = Theme.PrimaryText,
                Font = Theme.FontBold,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                AutoButtonColor = false,
                LayoutOrder = i,
                ZIndex = 102,
            }, UIRefs.SaveAsList)
            corner(btn, 8)
            padding(btn, 12, 12, 0, 0)
            ThemeEngine.registerSurface(btn, "card", { withRimGradient = false })
            ThemeEngine.bindSoftButton(btn, { BackgroundColor3 = Theme.Hover }, 1.015)
            if not firstBtn then firstBtn = btn end
            btn.Activated:Connect(function()
                local desc = UIRefs.ScriptUI.DescriptionBox.Text
                if desc == "" or desc == "A saved Lua script" then desc = item.description or "Overwritten script" end
                _G.saveHubScript(item.name, UIRefs.CodeTextBox.Text, desc)
                UIRefs.ScriptUI.LoadedName = item.name
                UIRefs.ScriptUI.NameBox.Text = item.name
                UIRefs.ScriptUI.DescriptionBox.Text = desc
                closeSaveAsPopup()
                UIRefs.ScriptUI.refreshCards()
                UIRefs.CodeStatusLabel.Text = "Overwrote " .. item.name
                UIRefs.CodeStatusLabel.TextColor3 = Theme.Success
            end)
        end
    end
    UIRefs.PreviousSelection = GuiService.SelectedObject
    UIRefs.SaveAsBackdrop.Visible = true
    UIRefs.SaveAsPopup.Visible = true
    pcall(function() GuiService.SelectedObject = firstBtn or saveAsClose end)
end)

UIRefs.SaveScriptBtn.Activated:Connect(function()
    local requestedName = tostring(UIRefs.ScriptUI.NameBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if requestedName == "" then
        UIRefs.CodeStatusLabel.Text = "Enter a script name first."
        UIRefs.CodeStatusLabel.TextColor3 = Theme.Danger
        UIRefs.ScriptUI.NameBox:CaptureFocus()
        return
    end
    if UIRefs.ScriptUI.LoadedName and requestedName ~= UIRefs.ScriptUI.LoadedName then
        for _, item in ipairs(_G.listHubScripts()) do
            if item.name:lower() == requestedName:lower() then
                UIRefs.CodeStatusLabel.Text = "Name exists · use Save As to overwrite."
                UIRefs.CodeStatusLabel.TextColor3 = Theme.Danger
                return
            end
        end
    end
    local desc = UIRefs.ScriptUI.DescriptionBox.Text
    if desc == "" then desc = "A saved Lua script" end
    local ok, msg = _G.saveHubScript(requestedName, UIRefs.CodeTextBox.Text, desc)
    if ok then
        UIRefs.ScriptUI.LoadedName = requestedName
        UIRefs.CodeStatusLabel.Text = "Saved · " .. requestedName
        UIRefs.CodeStatusLabel.TextColor3 = Theme.Success
        UIRefs.ScriptUI.refreshCards()
        ThemeEngine.Notify("Saved script " .. requestedName, "success", 2.0)
    else
        UIRefs.CodeStatusLabel.Text = "Save failed: " .. tostring(msg)
        UIRefs.CodeStatusLabel.TextColor3 = Theme.Danger
    end
end)

--[[GITHUB_MODULE:SettingsView.lua]]

--============================================================
--// CONVERSATION HELPERS
--============================================================
local function getConversation(id)
    for _, c in ipairs(conversations) do if c.id == id then return c end end
    return nil
end
local function currentConversation() return getConversation(selectedConversationId) end

local function refreshConversationStyles()
    for id, row in pairs(conversationRows) do
        local selected = id == selectedConversationId
        row.BackgroundColor3 = selected and Theme.Selected or Theme.Hover
        row.BackgroundTransparency = selected and 0 or 1
        local sb = row:FindFirstChild("SelectConversationButton")
        local titleLabel = sb and sb:FindFirstChild("ConversationTitle")
        if titleLabel then
            titleLabel.TextColor3 = selected and Theme.PrimaryText or Theme.MutedText
            titleLabel.Font = selected and Theme.FontBold or Theme.Font
        end
        local dot = sb and sb:FindFirstChild("ConvoDot")
        if dot then
            dot.BackgroundColor3 = selected and Theme.Accent or Theme.QuietText
        end
        local moreBtn = conversationOptions[id]
        if moreBtn then
            moreBtn.Visible = selected or row:GetAttribute("Hovered") == true
        end
    end
end

UIRefs.IsUserScrolledUp = false
local function scrollChatToBottom(force)
    if not force and (not AI.AutoScroll or UIRefs.IsUserScrolledUp) then return end
    task.defer(function()
        task.wait()
        if not UIRefs.ChatDisplay or not UIRefs.ChatDisplay.Parent then return end
        local maxY = math.max(0, UIRefs.ChatDisplay.AbsoluteCanvasSize.Y - UIRefs.ChatDisplay.AbsoluteWindowSize.Y)
        UIRefs.ChatDisplay.CanvasPosition = Vector2.new(0, maxY)
        UIRefs.IsUserScrolledUp = false
        if UIRefs.JumpToLatestBtn then UIRefs.JumpToLatestBtn.Visible = false end
    end)
end

UIRefs.ChatDisplay:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
    local maxY = math.max(0, UIRefs.ChatDisplay.AbsoluteCanvasSize.Y - UIRefs.ChatDisplay.AbsoluteWindowSize.Y)
    local scrolledUp = maxY > 24 and UIRefs.ChatDisplay.CanvasPosition.Y < (maxY - 28)
    UIRefs.IsUserScrolledUp = scrolledUp
    if UIRefs.JumpToLatestBtn then
        UIRefs.JumpToLatestBtn.Visible = scrolledUp and chatHasContent
    end
end)
UIRefs.JumpToLatestBtn.Activated:Connect(function()
    UIRefs.IsUserScrolledUp = false
    scrollChatToBottom(true)
end)

local function clearRenderedMessages()
    for _, child in ipairs(UIRefs.ChatDisplay:GetChildren()) do
        if child:IsA("GuiObject") and (child.Name == "MessageRow" or child.Name == "NoticeRow") then
            child:Destroy()
        end
    end
    messageOrder = 0
end

--[[GITHUB_MODULE:Markdown.lua]]
--[[GITHUB_MODULE:Messages.lua]]

--============================================================
--// COMPOSER DOCK
--============================================================
UIRefs.InputBar = create("Frame", {
    Name = "InputBar",
    Position = UDim2.new(0, 0, 1, -UIRefs.INPUT_HEIGHT),
    Size = UDim2.new(1, 0, 0, UIRefs.INPUT_HEIGHT),
    BackgroundColor3 = Theme.PanelRaised,
    BorderSizePixel = 0,
    Active = true,
    ZIndex = 8,
}, UIRefs.Content)
corner(UIRefs.InputBar, 14)
UIRefs.InputStroke = ThemeEngine.registerSurface(UIRefs.InputBar, "well", { withRimGradient = true })

UIRefs.PlusButton = ThemeEngine.createIconButton(UIRefs.InputBar, {
    name = "AddButton", icon = "plus", size = 34, iconSize = 15, zIndex = 10,
})
UIRefs.PlusButton.Position = UDim2.new(0, 10, 0.5, -17)

UIRefs.EffortButton = ThemeEngine.createIconButton(UIRefs.InputBar, {
    name = "EffortButton", icon = "effort", size = 34, iconSize = 15, zIndex = 10, iconRole = "Accent",
})
UIRefs.EffortButton.Position = UDim2.new(0, 48, 0.5, -17)

UIRefs.InputClip = create("ScrollingFrame", {
    Name = "MessageInputClip",
    Position = UDim2.new(0, 88, 0, 4),
    Size = UDim2.new(1, -180, 1, -8),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = true,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Theme.Border,
    ScrollBarImageTransparency = 0.45,
    CanvasSize = UDim2.new(1, 0, 0, 0),
    ZIndex = 10,
}, UIRefs.InputBar)

UIRefs.InputBox = create("TextBox", {
    Name = "MessageInput",
    Position = UDim2.new(0, 0, 0, 0),
    Size = UDim2.new(1, -6, 0, UIRefs.INPUT_HEIGHT - 8),
    BackgroundTransparency = 1,
    Text = "",
    PlaceholderText = "Message Aero…",
    PlaceholderColor3 = Theme.QuietText,
    TextColor3 = Theme.PrimaryText,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
    Font = Theme.Font,
    TextSize = 13,
    ClearTextOnFocus = false,
    MultiLine = true,
    TextWrapped = true,
    ZIndex = 10,
}, UIRefs.InputClip)
ThemeEngine.makeSelectable(UIRefs.InputBox, true)

do
    local inputLayoutQueued = false
    local textService = game:GetService("TextService")
    local function syncInputTextCanvas()
        if inputLayoutQueued then return end
        inputLayoutQueued = true
        task.defer(function()
            task.wait()
            inputLayoutQueued = false
            if not UIRefs.InputBox or not UIRefs.InputClip then return end
            local viewportHeight = UIRefs.InputClip.AbsoluteWindowSize.Y
            local textWidth = math.max(1, UIRefs.InputClip.AbsoluteSize.X - 6)
            local textToMeasure = UIRefs.InputBox.Text ~= "" and UIRefs.InputBox.Text or UIRefs.InputBox.PlaceholderText
            local measured = textService:GetTextSize(
                textToMeasure, UIRefs.InputBox.TextSize, UIRefs.InputBox.Font,
                Vector2.new(textWidth, 100000)
            )
            local textHeight = math.max(UIRefs.InputBox.TextSize + 8, math.ceil(measured.Y) + 8)
            UIRefs.InputBox.Size = UDim2.new(1, -6, 0, textHeight)
            UIRefs.InputBox.Position = UDim2.new(0, 0, 0, math.max(0, (viewportHeight - textHeight) * 0.5))
            UIRefs.InputClip.CanvasSize = UDim2.new(1, 0, 0, math.max(viewportHeight, textHeight))
            if UIRefs.InputBox:IsFocused() then
                task.defer(function()
                    task.wait()
                    if not UIRefs.InputBox or not UIRefs.InputClip or not UIRefs.InputBox:IsFocused() then return end
                    local maxY = math.max(0, UIRefs.InputClip.AbsoluteCanvasSize.Y - UIRefs.InputClip.AbsoluteWindowSize.Y)
                    UIRefs.InputClip.CanvasPosition = Vector2.new(0, maxY)
                end)
            elseif textHeight <= viewportHeight then
                UIRefs.InputClip.CanvasPosition = Vector2.new(0, 0)
            end
        end)
    end
    UIRefs.InputBox:GetPropertyChangedSignal("Text"):Connect(syncInputTextCanvas)
    UIRefs.InputBox:GetPropertyChangedSignal("TextBounds"):Connect(syncInputTextCanvas)
    task.defer(syncInputTextCanvas)
end

UIRefs.ComposerMoreBtn = ThemeEngine.createIconButton(UIRefs.InputBar, {
    name = "ComposerMoreButton", icon = "more", size = 32, iconSize = 14, zIndex = 10,
})
UIRefs.ComposerMoreBtn.AnchorPoint = Vector2.new(1, 0.5)
UIRefs.ComposerMoreBtn.Position = UDim2.new(1, -52, 0.5, 0)

UIRefs.SendBtn = create("TextButton", {
    Name = "SendButton",
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -10, 0.5, 0),
    Size = UDim2.fromOffset(38, 38),
    BackgroundColor3 = Theme.Border,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 11,
}, UIRefs.InputBar)
corner(UIRefs.SendBtn, 10)
UIRefs.SendStroke = stroke(UIRefs.SendBtn, Theme.Accent, 1, 1)
UIRefs.SendScale = create("UIScale", { Scale = 1 }, UIRefs.SendBtn)
ThemeEngine.makeSelectable(UIRefs.SendBtn, true)

UIRefs.SendIcon = ThemeEngine.Icons.build("send", UIRefs.SendBtn, { size = 16, colorRole = "OnAccent", zIndex = 12 })
AI.StopGlyph = ThemeEngine.Icons.build("stop", UIRefs.SendBtn, { size = 15, colorRole = "White", zIndex = 13 })
AI.StopGlyph.Visible = false

--============================================================
--// EFFORT SLIDER POPUP
--============================================================
UIRefs.EffortPopup = create("Frame", {
    Name = "EffortPopup",
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 12, 1, -(UIRefs.INPUT_HEIGHT + 10)),
    Size = UDim2.fromOffset(278, 104),
    BackgroundColor3 = Theme.PanelRaised,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 31,
}, UIRefs.Content)
corner(UIRefs.EffortPopup, 12)
ThemeEngine.registerSurface(UIRefs.EffortPopup, "popup", { withRimGradient = true })
local effortPopupScale = create("UIScale", { Scale = 1 }, UIRefs.EffortPopup)

create("TextLabel", {
    Position = UDim2.new(0, 14, 0, 10),
    Size = UDim2.new(1, -28, 0, 18),
    BackgroundTransparency = 1,
    Text = "Reasoning Effort",
    TextColor3 = Theme.PrimaryText,
    Font = Theme.FontBold,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 32,
}, UIRefs.EffortPopup)

local effortLevelNames = { "Minimal", "Low", "Medium", "High", "Maximum" }
local effortIndex = 3
for i, name in ipairs(effortLevelNames) do if name == AI.Effort then effortIndex = i end end

do
    local sliderInset = 18
    local trackBg = create("Frame", {
        Position = UDim2.new(0, sliderInset, 0, 44),
        Size = UDim2.new(1, -sliderInset * 2, 0, 6),
        BackgroundColor3 = Theme.Border,
        BorderSizePixel = 0,
        Active = true,
        ZIndex = 32,
    }, UIRefs.EffortPopup)
    corner(trackBg, 3)
    local fill = create("Frame", {
        Size = UDim2.new((effortIndex - 1) / (#effortLevelNames - 1), 0, 1, 0),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 33,
    }, trackBg)
    corner(fill, 3)
    local knob = create("Frame", {
        Name = "Knob",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new((effortIndex - 1) / (#effortLevelNames - 1), 0, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Theme.PrimaryText,
        BorderSizePixel = 0,
        Active = true,
        ZIndex = 34,
    }, trackBg)
    corner(knob, 99)
    stroke(knob, Theme.Accent, 2, 0)

    local tickLabels = {}
    local sliderDragging = false
    local labelRow = create("Frame", {
        Position = UDim2.new(0, sliderInset, 0, 62),
        Size = UDim2.new(1, -sliderInset * 2, 0, 16),
        BackgroundTransparency = 1,
        ZIndex = 32,
    }, UIRefs.EffortPopup)
    for i, name in ipairs(effortLevelNames) do
        local xPos = (i - 1) / (#effortLevelNames - 1)
        local anchorX = (i == 1 and 0) or (i == #effortLevelNames and 1) or 0.5
        tickLabels[i] = create("TextLabel", {
            AnchorPoint = Vector2.new(anchorX, 0),
            Position = UDim2.new(xPos, 0, 0, 0),
            Size = UDim2.fromOffset(56, 16),
            BackgroundTransparency = 1,
            Text = name,
            TextColor3 = i == effortIndex and Theme.PrimaryText or Theme.MutedText,
            Font = i == effortIndex and Theme.FontBold or Theme.Font,
            TextSize = 9,
            TextXAlignment = (i == 1 and Enum.TextXAlignment.Left) or (i == #effortLevelNames and Enum.TextXAlignment.Right) or Enum.TextXAlignment.Center,
            ZIndex = 33,
        }, labelRow)
    end

    setEffortIndex = function(i)
        local req = math.clamp(math.floor(tonumber(i) or effortIndex), 1, #effortLevelNames)
        effortIndex = req
        local alpha = (effortIndex - 1) / (#effortLevelNames - 1)
        tween(fill, { Size = UDim2.new(alpha, 0, 1, 0) }, 0.18, Enum.EasingStyle.Quint)
        tween(knob, { Position = UDim2.new(alpha, 0, 0.5, 0) }, 0.18, Enum.EasingStyle.Quint)
        for idx, lbl in ipairs(tickLabels) do
            local active = idx == effortIndex
            tween(lbl, { TextColor3 = active and Theme.PrimaryText or Theme.MutedText }, 0.14)
            lbl.Font = active and Theme.FontBold or Theme.Font
        end
        AI.Effort = effortLevelNames[effortIndex]
        if not sliderDragging then saveSettings() end
    end

    local function updateFromPointer(px)
        local trackX, trackW = trackBg.AbsolutePosition.X, trackBg.AbsoluteSize.X
        if trackW <= 0 then return end
        local rel = math.clamp((px - trackX) / trackW, 0, 1)
        local idx = math.floor(rel * (#effortLevelNames - 1) + 0.5) + 1
        if idx ~= effortIndex then setEffortIndex(idx) end
    end
    local function beginSlider(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        sliderDragging = true
        RuntimeDiagnostics.EffortSliderDragging = true
        RuntimeDiagnostics.Dragging = false
    end
    knob.InputBegan:Connect(beginSlider)
    trackBg.InputBegan:Connect(function(input)
        beginSlider(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local px = input.UserInputType == Enum.UserInputType.Touch and input.Position.X or UIRefs.UserInputService:GetMouseLocation().X
            updateFromPointer(px)
        end
    end)
    UIRefs.UserInputService.InputChanged:Connect(function(input)
        if sliderDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromPointer(input.Position.X)
        end
    end)
    UIRefs.ShellConnections.sliderEnded = UIRefs.UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local was = sliderDragging
            sliderDragging = false
            RuntimeDiagnostics.EffortSliderDragging = false
            if was then saveSettings() end
        end
    end)
end

local function toggleEffortPopup(show)
    if show == nil then show = not UIRefs.EffortPopup.Visible end
    UIRefs.EffortPopup.Visible = show
    if show then
        effortPopupScale.Scale = 0.92
        tween(effortPopupScale, { Scale = 1 }, 0.16, Enum.EasingStyle.Back)
    end
end
UIRefs.EffortButton.Activated:Connect(function() toggleEffortPopup() end)

--============================================================
--// CONTEXT MENUS
--============================================================
UIRefs.MenuBackdrop = create("TextButton", {
    Name = "MenuBackdrop",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text = "",
    AutoButtonColor = false,
    Visible = false,
    ZIndex = 30,
}, UIRefs.MainFrame)

UIRefs.OptionsMenu = create("Frame", {
    Name = "OptionsMenu",
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 16, 1, -(UIRefs.FOOTER_HEIGHT + 12)),
    Size = UDim2.fromOffset(204, 112),
    BackgroundColor3 = Theme.PanelRaised,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 31,
}, UIRefs.MainFrame)
corner(UIRefs.OptionsMenu, 12)
ThemeEngine.registerSurface(UIRefs.OptionsMenu, "popup", { withRimGradient = true })
local menuScale = create("UIScale", { Scale = 1 }, UIRefs.OptionsMenu)
create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, UIRefs.OptionsMenu)
padding(UIRefs.OptionsMenu, 6, 6, 6, 6)

local menuMode = nil
local activeConversationMenuId = nil
local menuItems = {}
local createNewConversation, clearCurrentConversation, clearConversationById, deleteConversationById

setMenuOpen = function(mode, conversationId)
    if mode == nil or (menuMode == mode and (mode ~= "conversation" or activeConversationMenuId == conversationId)) then
        menuMode = nil; activeConversationMenuId = nil
        UIRefs.MenuBackdrop.Visible = false; UIRefs.OptionsMenu.Visible = false
        if UIRefs.PreviousSelection and UIRefs.PreviousSelection.Parent then
            pcall(function() GuiService.SelectedObject = UIRefs.PreviousSelection end)
            UIRefs.PreviousSelection = nil
        end
        return
    end
    menuMode = mode
    activeConversationMenuId = mode == "conversation" and conversationId or nil

    local labels
    if mode == "conversation" then
        local row = conversationRows[conversationId]
        if not row then setMenuOpen(nil); return end
        local menuWidth = math.min(204, sidebarWidth - 16)
        local menuHeight = 114
        UIRefs.OptionsMenu.AnchorPoint = Vector2.new(0, 0)
        UIRefs.OptionsMenu.Size = UDim2.fromOffset(menuWidth, menuHeight)
        local mainTop = UIRefs.MainFrame.AbsolutePosition.Y
        local rowTop = row.AbsolutePosition.Y - mainTop
        local y = math.clamp(rowTop + row.AbsoluteSize.Y + 4, 8, math.max(8, UIRefs.MainFrame.AbsoluteSize.Y - menuHeight - 8))
        UIRefs.OptionsMenu.Position = UDim2.fromOffset(12, y)
        labels = { "Clear conversation", "New conversation", "Delete conversation" }
    elseif mode == "composer" or mode == "plus" then
        UIRefs.OptionsMenu.AnchorPoint = Vector2.new(1, 1)
        UIRefs.OptionsMenu.Position = UDim2.new(1, -18, 1, -(UIRefs.INPUT_HEIGHT + 24))
        UIRefs.OptionsMenu.Size = UDim2.fromOffset(204, mode == "plus" and 80 or 114)
        labels = mode == "plus"
            and { "Insert Lua block", "Clear draft" }
            or { "Clear conversation", "New conversation", "Insert Lua block" }
    else
        UIRefs.OptionsMenu.AnchorPoint = Vector2.new(0, 1)
        UIRefs.OptionsMenu.Position = UDim2.new(0, 16, 1, -(UIRefs.FOOTER_HEIGHT + 12))
        UIRefs.OptionsMenu.Size = UDim2.fromOffset(204, 114)
        labels = { "New conversation", "Settings", "Hide window" }
    end
    for index, item in ipairs(menuItems) do
        local itemVisible = labels[index] ~= nil
        item.Visible = itemVisible
        item.Size = UDim2.new(1, 0, 0, itemVisible and 32 or 0)
        item.Text = labels[index] or ""
        item.LayoutOrder = index
    end
    UIRefs.PreviousSelection = GuiService.SelectedObject
    UIRefs.MenuBackdrop.Visible = true
    UIRefs.OptionsMenu.Visible = true
    menuScale.Scale = 0.94
    tween(menuScale, { Scale = 1 }, 0.16, Enum.EasingStyle.Back)
    pcall(function() GuiService.SelectedObject = menuItems[1] end)
end

local function performMenuAction(index)
    local mode = menuMode
    local targetId = activeConversationMenuId
    setMenuOpen(nil)
    if mode == "conversation" then
        if index == 1 and clearConversationById then clearConversationById(targetId)
        elseif index == 2 and createNewConversation then createNewConversation()
        elseif index == 3 and deleteConversationById then deleteConversationById(targetId) end
    elseif mode == "profile" then
        if index == 1 and createNewConversation then createNewConversation()
        elseif index == 2 and AI.OpenSettingsView then AI.OpenSettingsView()
        elseif index == 3 then UIRefs.ScreenGui.Enabled = false end
    elseif mode == "plus" then
        if index == 1 then
            local draft = UIRefs.InputBox.Text
            UIRefs.InputBox.Text = draft == "" and "```lua\n\n```" or ("```lua\n" .. draft .. "\n```")
            UIRefs.InputBox:CaptureFocus()
        elseif index == 2 then UIRefs.InputBox.Text = "" end
    else
        if index == 1 and clearCurrentConversation then clearCurrentConversation()
        elseif index == 2 and createNewConversation then createNewConversation()
        elseif index == 3 then
            local draft = UIRefs.InputBox.Text
            UIRefs.InputBox.Text = draft == "" and "```lua\n\n```" or ("```lua\n" .. draft .. "\n```")
            UIRefs.InputBox:CaptureFocus()
        end
    end
end

for i = 1, 3 do
    local item = create("TextButton", {
        Name = "MenuItem" .. i,
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = Theme.Hover,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        TextColor3 = Theme.PrimaryText,
        Font = Theme.FontMedium,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
        LayoutOrder = i,
        Visible = false,
        ZIndex = 32,
    }, UIRefs.OptionsMenu)
    corner(item, 6)
    padding(item, 10, 8, 0, 0)
    ThemeEngine.bindSoftButton(item, { BackgroundTransparency = 0.1 }, 1.01)
    item.Activated:Connect(function() performMenuAction(i) end)
    menuItems[i] = item
end

UIRefs.MenuBackdrop.Activated:Connect(function() setMenuOpen(nil) end)
UIRefs.ProfileOptionsBtn.Activated:Connect(function() setMenuOpen("profile") end)
UIRefs.ComposerMoreBtn.Activated:Connect(function() setMenuOpen("composer") end)
UIRefs.PlusButton.Activated:Connect(function() setMenuOpen("plus") end)

--[[GITHUB_MODULE:AIRequest.lua]]

--============================================================
--// CONVERSATION ACTIONS
--============================================================
createNewConversation = function()
    local id = "conversation_" .. tostring(os.clock()):gsub("%.", "")
    local conv = { id = id, title = "New conversation", history = {} }
    table.insert(conversations, 1, conv)
    refreshConversationOrder()
    showConversation(id)
    if UIRefs.EmptyChatLabel then UIRefs.EmptyChatLabel.Text = "A fresh conversation.\n\nType a message below to begin." end
    pcall(function()
        if AI.SaveHistory and type(writefile) == "function" then
            writefile(UIRefs.CONVOS_FILE, UIRefs.HttpService:JSONEncode(conversations))
        end
    end)
    if activeView == "settings" or activeTab ~= "Chat" then
        setActiveTab("Chat")
    end
end

clearConversationById = function(id)
    local conv = getConversation(id)
    if not conv then return end
    conv.history = {}
    if id == selectedConversationId then
        clearRenderedMessages()
        chatHasContent = false
        if UIRefs.EmptyChatLabel then
            UIRefs.EmptyChatLabel.Visible = true
            UIRefs.EmptyChatLabel.Text = "Conversation cleared.\n\nType a message below to begin again."
        end
    end
    pcall(function()
        if AI.SaveHistory and type(writefile) == "function" then
            writefile(UIRefs.CONVOS_FILE, UIRefs.HttpService:JSONEncode(conversations))
        end
    end)
end

clearCurrentConversation = function() clearConversationById(selectedConversationId) end

deleteConversationById = function(id)
    if not id then return end
    local removedIndex
    for i, conv in ipairs(conversations) do
        if conv.id == id then removedIndex = i; table.remove(conversations, i); break end
    end
    if not removedIndex then return end
    local row = conversationRows[id]
    if row then row:Destroy() end
    conversationRows[id] = nil; conversationButtons[id] = nil; conversationOptions[id] = nil
    local removedSelected = selectedConversationId == id
    if removedSelected then
        selectedConversationId = nil
        clearRenderedMessages()
        chatHasContent = false
        if UIRefs.ChatTitle then UIRefs.ChatTitle.Text = "Dr4gonik Hub" end
        if UIRefs.EmptyChatLabel then
            UIRefs.EmptyChatLabel.Visible = true
            UIRefs.EmptyChatLabel.Text = "Conversation deleted."
        end
    end
    refreshConversationOrder()
    if removedSelected and #conversations > 0 then
        showConversation(conversations[math.clamp(removedIndex, 1, #conversations)].id)
    end
    pcall(function()
        if AI.SaveHistory and type(writefile) == "function" then
            writefile(UIRefs.CONVOS_FILE, UIRefs.HttpService:JSONEncode(conversations))
        end
    end)
end

UIRefs.NewConvoBtn.Activated:Connect(createNewConversation)

--============================================================
--// HOME (HERO, ACTION CARDS, RECENT / SAVED TILE GRID)
--============================================================
do
    local homeListMode = "Recent"
    local homeModeButtons = {}
    local homeTileGrid, homeCountLabel
    local refreshHome

    UIRefs.HomeUI = {}
    UIRefs.HomeUI.View = create("ScrollingFrame", {
        Name = "HomeView",
        Position = UDim2.new(0, 0, 0, UIRefs.CHAT_TOP),
        Size = UDim2.new(1, 0, 1, -(UIRefs.CHAT_TOP + 6)),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = false,
        ZIndex = 4,
    }, UIRefs.Content)
    ThemeEngine.styleScrollBar(UIRefs.HomeUI.View)
    create("UIListLayout", { Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder }, UIRefs.HomeUI.View)
    padding(UIRefs.HomeUI.View, 2, 8, 2, 12)

    -- Hero
    local hero = create("Frame", {
        Name = "HomeHero",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 1,
        ZIndex = 5,
    }, UIRefs.HomeUI.View)
    create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, hero)
    create("TextLabel", {
        Name = "HeroTitle",
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        Text = "Welcome back, " .. (player.DisplayName ~= "" and player.DisplayName or player.Name),
        TextColor3 = Theme.PrimaryText,
        Font = Theme.FontBold,
        TextSize = 20,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        LayoutOrder = 1,
        ZIndex = 5,
    }, hero)
    create("TextLabel", {
        Name = "HeroSubtitle",
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        Text = "Chat with AI, keep scripts ready to run, and pick up where you left off.",
        TextColor3 = Theme.MutedText,
        Font = Theme.Font,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        LayoutOrder = 2,
        ZIndex = 5,
    }, hero)

    -- Action cards: four across on wide layouts, two by two in the compact layout
    local actionGrid = create("Frame", {
        Name = "HomeActions",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        ZIndex = 5,
    }, UIRefs.HomeUI.View)
    UIRefs.HomeUI.actionLayout = create("UIGridLayout", {
        CellSize = UDim2.new(0.25, -8, 0, 102),
        CellPadding = UDim2.fromOffset(10, 10),
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, actionGrid)

    local function createActionCard(order, iconName, title, desc, onActivate)
        local card = create("TextButton", {
            Name = "Action_" .. title:gsub("%s", ""),
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = order,
            ZIndex = 5,
        }, actionGrid)
        corner(card, 12)
        ThemeEngine.registerSurface(card, "card", { withRimGradient = false })
        ThemeEngine.bindSoftButton(card, { BackgroundColor3 = Theme.Hover }, 1.02)
        ThemeEngine.makeSelectable(card, true)

        local emblem = create("Frame", {
            Position = UDim2.fromOffset(14, 14),
            Size = UDim2.fromOffset(30, 30),
            BackgroundColor3 = Theme.AccentSoft,
            BorderSizePixel = 0,
            ZIndex = 6,
        }, card)
        corner(emblem, 8)
        ThemeEngine.registerRole(emblem, "BackgroundColor3", "AccentSoft")
        ThemeEngine.Icons.build(iconName, emblem, { size = 15, colorRole = "Accent", zIndex = 7 })

        create("TextLabel", {
            Position = UDim2.fromOffset(14, 52),
            Size = UDim2.new(1, -28, 0, 16),
            BackgroundTransparency = 1,
            Text = title,
            TextColor3 = Theme.PrimaryText,
            Font = Theme.FontBold,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 6,
        }, card)
        create("TextLabel", {
            Position = UDim2.fromOffset(14, 70),
            Size = UDim2.new(1, -28, 0, 26),
            BackgroundTransparency = 1,
            Text = desc,
            TextColor3 = Theme.MutedText,
            Font = Theme.Font,
            TextSize = 10,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            ZIndex = 6,
        }, card)

        card.Activated:Connect(onActivate)
        return card
    end

    createActionCard(1, "chat", "New chat", "Start a fresh conversation with the AI.", createNewConversation)
    createActionCard(2, "scripts", "Scripts", "Your saved scripts, ready to run.", function() setActiveTab("Scripts") end)
    createActionCard(3, "code", "Code", "Write and test Lua in the sandbox.", function() setActiveTab("Code") end)
    createActionCard(4, "settings", "Settings", "Model, keys and appearance.", function() AI.OpenSettingsView() end)

    -- Recent / Saved toggle and a count
    local modeRow = create("Frame", {
        Name = "HomeListHeader",
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        LayoutOrder = 3,
        ZIndex = 5,
    }, UIRefs.HomeUI.View)
    local modePill = create("Frame", {
        Name = "RecentSavedPill",
        Size = UDim2.fromOffset(160, 28),
        BackgroundColor3 = Theme.SegmentedBg,
        BorderSizePixel = 0,
        ZIndex = 6,
    }, modeRow)
    corner(modePill, 8)
    ThemeEngine.registerSurface(modePill, "segmented", { withRimGradient = false })
    padding(modePill, 3, 3, 3, 3)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 3),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, modePill)
    for idx, mode in ipairs({ "Recent", "Saved" }) do
        local modeButton = create("TextButton", {
            Name = "Mode_" .. mode,
            Size = UDim2.fromOffset(77, 22),
            BackgroundColor3 = Theme.Hover,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = mode,
            TextColor3 = Theme.MutedText,
            Font = Theme.FontMedium,
            TextSize = 11,
            AutoButtonColor = false,
            LayoutOrder = idx,
            ZIndex = 7,
        }, modePill)
        corner(modeButton, 6)
        ThemeEngine.registerRole(modeButton, "BackgroundColor3", "Hover")
        ThemeEngine.makeSelectable(modeButton, true)
        modeButton.Activated:Connect(function()
            homeListMode = mode
            refreshHome()
        end)
        homeModeButtons[mode] = modeButton
    end
    homeCountLabel = create("TextLabel", {
        Name = "HomeCount",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(200, 18),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = Theme.MutedText,
        Font = Theme.FontCode,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 6,
    }, modeRow)

    -- Tile grid: two columns of recent chats or saved scripts
    homeTileGrid = create("Frame", {
        Name = "HomeTiles",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 4,
        ZIndex = 5,
    }, UIRefs.HomeUI.View)
    create("UIGridLayout", {
        CellSize = UDim2.new(0.5, -5, 0, 60),
        CellPadding = UDim2.fromOffset(10, 10),
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, homeTileGrid)

    local function createHomeTile(order, title, meta, metaFont, onActivate)
        local tile = create("TextButton", {
            Name = "HomeTile",
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = order,
            ZIndex = 5,
        }, homeTileGrid)
        corner(tile, 10)
        ThemeEngine.registerSurface(tile, "card", { withRimGradient = false })
        ThemeEngine.bindSoftButton(tile, { BackgroundColor3 = Theme.Hover }, 1.015)
        ThemeEngine.makeSelectable(tile, true)
        create("TextLabel", {
            Position = UDim2.fromOffset(14, 12),
            Size = UDim2.new(1, -28, 0, 18),
            BackgroundTransparency = 1,
            Text = title,
            TextColor3 = Theme.PrimaryText,
            Font = Theme.FontBold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 6,
        }, tile)
        create("TextLabel", {
            Position = UDim2.fromOffset(14, 34),
            Size = UDim2.new(1, -28, 0, 14),
            BackgroundTransparency = 1,
            Text = meta,
            TextColor3 = Theme.MutedText,
            Font = metaFont,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 6,
        }, tile)
        tile.Activated:Connect(onActivate)
        return tile
    end

    refreshHome = function()
        for _, child in ipairs(homeTileGrid:GetChildren()) do
            if child.Name == "HomeTile" or child.Name == "HomeEmpty" then child:Destroy() end
        end
        for mode, button in pairs(homeModeButtons) do
            local active = mode == homeListMode
            button.BackgroundTransparency = active and 0 or 1
            button.TextColor3 = active and Theme.PrimaryText or Theme.MutedText
            button.Font = active and Theme.FontBold or Theme.FontMedium
        end

        local items
        if homeListMode == "Recent" then
            items = conversations
        else
            items = _G.listHubScripts()
        end
        local isRecent = homeListMode == "Recent"
        homeCountLabel.Text = tostring(#items) .. (isRecent
            and (#items == 1 and " chat" or " chats")
            or (#items == 1 and " script" or " scripts"))

        if #items == 0 then
            local empty = create("Frame", {
                Name = "HomeEmpty",
                Size = UDim2.new(1, 0, 0, 60),
                BackgroundColor3 = Theme.Panel,
                BorderSizePixel = 0,
                LayoutOrder = 1,
                ZIndex = 5,
            }, homeTileGrid)
            corner(empty, 10)
            ThemeEngine.registerSurface(empty, "card", { withRimGradient = false })
            create("TextLabel", {
                Position = UDim2.fromOffset(14, 0),
                Size = UDim2.new(1, -28, 1, 0),
                BackgroundTransparency = 1,
                Text = isRecent
                    and "No conversations yet. Start a new chat to see it here."
                    or "No saved scripts yet. Save one from the Code workspace.",
                TextColor3 = Theme.MutedText,
                Font = Theme.Font,
                TextSize = 11,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 6,
            }, empty)
            return
        end

        for index, item in ipairs(items) do
            if isRecent then
                local messageCount = #(item.history or {})
                createHomeTile(index, item.title or "New conversation",
                    messageCount .. (messageCount == 1 and " message" or " messages"), Theme.FontCode, function()
                        showConversation(item.id)
                        setActiveTab("Chat")
                    end)
            else
                createHomeTile(index, item.name, tostring(item.description or "Saved Lua script"), Theme.Font, function()
                    UIRefs.CodeTextBox.Text = item.source or (_G.readHubScript(item.name) or "")
                    UIRefs.ScriptUI.NameBox.Text = item.name
                    UIRefs.ScriptUI.LoadedName = item.name
                    UIRefs.ScriptUI.DescriptionBox.Text = item.description or "Edited Lua script"
                    UIRefs.CodeHeaderTitle.Text = item.name .. ".lua"
                    setActiveTab("Code")
                end)
            end
        end
    end
    UIRefs.HomeUI.refresh = refreshHome
end

--============================================================
--// TABS & COMPACT HEADER SWITCHER
--============================================================
local compactTabBtns = {}
for idx, spec in ipairs({ { "Home", "home" }, { "Chat", "chat" }, { "Scripts", "scripts" }, { "Code", "code" } }) do
    local tName, icName = spec[1], spec[2]
    local btn, ic = ThemeEngine.createIconButton(UIRefs.CompactTabs, {
        name = "Compact_" .. tName, icon = icName, size = 28, iconSize = 13, order = idx, zIndex = 10,
        iconRole = tName == activeTab and "Accent" or "MutedText",
    })
    btn.Activated:Connect(function() setActiveTab(tName) end)
    compactTabBtns[tName] = { btn = btn, icon = ic }
end

AI.UpdateUIForTab = function(tab)
    if SettingsView then SettingsView.Visible = false end
    if UIRefs.HomeUI and UIRefs.HomeUI.View then UIRefs.HomeUI.View.Visible = false end
    if UIRefs.ScriptUI and UIRefs.ScriptUI.View then UIRefs.ScriptUI.View.Visible = false end
    if UIRefs.CodeEditorFrame then UIRefs.CodeEditorFrame.Visible = false end
    if UIRefs.ChatStage then UIRefs.ChatStage.Visible = false end
    if UIRefs.InputBar then UIRefs.InputBar.Visible = false end
    -- Settings in the footer shows the selected fill while its page is open.
    if UIRefs.SettingsButton then
        UIRefs.SettingsButton.BackgroundTransparency = activeView == "settings" and 0 or 1
    end

    if activeView == "settings" then
        if SettingsView then SettingsView.Visible = true end
        return
    end

    if tab == "Home" then
        if UIRefs.HomeUI and UIRefs.HomeUI.View then UIRefs.HomeUI.View.Visible = true end
        if UIRefs.HomeUI and UIRefs.HomeUI.refresh then UIRefs.HomeUI.refresh() end
    elseif tab == "Scripts" then
        if UIRefs.ScriptUI and UIRefs.ScriptUI.View then UIRefs.ScriptUI.View.Visible = true end
        if UIRefs.ScriptUI and UIRefs.ScriptUI.refreshCards then UIRefs.ScriptUI.refreshCards() end
    elseif tab == "Code" then
        if UIRefs.CodeEditorFrame then UIRefs.CodeEditorFrame.Visible = true end
    elseif tab == "Chat" then
        if UIRefs.ChatStage then UIRefs.ChatStage.Visible = true end
        if UIRefs.EmptyChatLabel then UIRefs.EmptyChatLabel.Visible = not chatHasContent end
        if UIRefs.InputBar then UIRefs.InputBar.Visible = true end
    end
end

AI.OpenSettingsView = function()
    activeView = "settings"
    setMenuOpen(nil)
    toggleEffortPopup(false)
    if UIRefs.ShellMotion.compact then setDrawerOpen(false) end
    -- The settings page replaces the tab content, so no rail tab stays selected.
    for _, entry in pairs(tabButtons) do styleNavEntry(entry, false) end
    AI.UpdateUIForTab(activeTab)
    if UIRefs.ChatTitle then UIRefs.ChatTitle.Text = "Settings" end
    if UIRefs.ChatSub then UIRefs.ChatSub.Text = "Appearance, AI & accessibility" end
end

setActiveTab = function(name)
    activeTab = name
    activeView = "chat"
    local conversation = currentConversation()
    if UIRefs.ChatTitle then
        UIRefs.ChatTitle.Text = (name == "Chat" and conversation and conversation.title)
            or (name == "Code" and "Code Workspace")
            or (name == "Scripts" and "Script Library")
            or (name == "Home" and "Home")
            or "Dr4gonik Hub"
    end
    for tabName, entry in pairs(tabButtons) do
        styleNavEntry(entry, tabName == name)
    end
    for tabName, cEntry in pairs(compactTabBtns) do
        local isActive = tabName == name
        ThemeEngine.Icons.recolor(cEntry.icon, isActive and "Accent" or "MutedText")
    end
    if UIRefs.ChatSub then
        UIRefs.ChatSub.Text = (name == "Home" and "Start here")
            or (name == "Scripts" and "Script library")
            or (name == "Chat" and (AI.Provider .. " · " .. AI.Model))
            or "Code workspace"
    end
    if UIRefs.RefreshStatusCluster then UIRefs.RefreshStatusCluster() end
    if UIRefs.ShellMotion.compact then setDrawerOpen(false) end
    AI.UpdateUIForTab(name)
end

UIRefs.HomeTab.Activated:Connect(function() setActiveTab("Home") end)
UIRefs.CoworkTab.Activated:Connect(function() setActiveTab("Scripts") end)
UIRefs.ChatTab.Activated:Connect(function()
    if selectedConversationId and RuntimeDiagnostics.ChatHistoryLoadedFor ~= selectedConversationId then
        showConversation(selectedConversationId)
    end
    setActiveTab("Chat")
end)
UIRefs.CodeTab.Activated:Connect(function() setActiveTab("Code") end)

--============================================================
--// SIDEBAR & HEADER ACTIONS
--============================================================
AI.SearchOpen = false
UIRefs.SearchButton.Activated:Connect(function()
    setActiveTab("Chat")
    UIRefs.ChatSearchBox:CaptureFocus()
end)
UIRefs.BackButton.Activated:Connect(function()
    local currentIndex = 1
    for i, conv in ipairs(conversations) do if conv.id == selectedConversationId then currentIndex = i break end end
    local prev = conversations[math.min(#conversations, currentIndex + 1)]
    if prev then showConversation(prev.id) end
end)
UIRefs.ForwardButton.Activated:Connect(function()
    local currentIndex = 1
    for i, conv in ipairs(conversations) do if conv.id == selectedConversationId then currentIndex = i break end end
    local nxt = conversations[math.max(1, currentIndex - 1)]
    if nxt then showConversation(nxt.id) end
end)
UIRefs.SettingsButton.Activated:Connect(function() AI.OpenSettingsView() end)
UIRefs.FoldersButton.Activated:Connect(function()
    setActiveTab("Chat")
    if UIRefs.EmptyChatLabel and not chatHasContent then
        UIRefs.EmptyChatLabel.Text = "Saved notes & folders live in Dr4gonikHub/notes.json.\nAsk Aero to remember(key, value) anytime."
    end
    ThemeEngine.Notify("Notes stored in Dr4gonikHub/notes.json", "info", 2.2)
end)

--============================================================
--// WINDOW STATE, RESPONSIVE REFLOW, DRAG & GAMEPAD
--============================================================
UIRefs.WindowState = { state = "normal", normalSize = UIRefs.WINDOW_SIZE, normalPosition = UIRefs.WINDOW_POSITION }

local function updateResponsiveLayout()
    if not UIRefs.MainFrame or not UIRefs.MainFrame.Parent then return end
    local vp = viewportSize()
    if vp.X <= 0 or vp.Y <= 0 then return end

    local isCompact = vp.X < 680
    local wasCompact = UIRefs.ShellMotion.compact
    UIRefs.ShellMotion.compact = isCompact

    if UIRefs.WindowState.state == "maximized" then
        UIRefs.ShellMotion.baseScale = 1
    else
        local targetW = isCompact and math.min(vp.X - 16, 460) or UIRefs.WINDOW_WIDTH
        local targetH = isCompact and math.min(vp.Y - 24, 620) or UIRefs.WINDOW_HEIGHT
        if UIRefs.WindowState.state == "normal" then
            UIRefs.MainFrame.Size = UDim2.fromOffset(targetW, UIRefs.WindowState.state == "minimized" and UIRefs.MINIMIZED_HEIGHT or targetH)
            UIRefs.WindowState.normalSize = UIRefs.MainFrame.Size
        end
        UIRefs.ShellMotion.baseScale = math.clamp(math.min((vp.X - 16) / targetW, (vp.Y - 16) / targetH, 1), 0.68, 1)
    end
    UIRefs.ApplyRootScale()

    if isCompact then
        UIRefs.MobileDrawerBtn.Visible = true
        UIRefs.CompactTabs.Visible = true
        UIRefs.StatusCluster.Visible = false
        UIRefs.NavButtons.Visible = false
        UIRefs.DividerHitbox.Visible = false
        UIRefs.BrandTitle.Visible = false
        UIRefs.RightPane.Position = UDim2.fromOffset(0, UIRefs.BODY_TOP)
        UIRefs.RightPane.Size = UDim2.new(1, 0, 1, -UIRefs.BODY_TOP)
        UIRefs.LeftPane.Size = UDim2.new(0, math.min(256, vp.X - 48), 1, -(UIRefs.BODY_TOP + UIRefs.SHELL_INSET))
        if UIRefs.HomeUI and UIRefs.HomeUI.actionLayout then
            UIRefs.HomeUI.actionLayout.CellSize = UDim2.new(0.5, -5, 0, 102)
        end
        if not wasCompact then
            UIRefs.ShellMotion.drawerOpen = false
            UIRefs.LeftPane.Visible = false
            UIRefs.LeftPane.Position = UDim2.fromOffset(-(sidebarWidth + 16), UIRefs.BODY_TOP)
            UIRefs.DrawerBackdrop.Visible = false
        end
    else
        UIRefs.MobileDrawerBtn.Visible = false
        UIRefs.CompactTabs.Visible = false
        UIRefs.StatusCluster.Visible = true
        UIRefs.NavButtons.Visible = true
        UIRefs.BrandTitle.Visible = true
        UIRefs.ShellMotion.drawerOpen = false
        setSidebarWidth(sidebarWidth)
        if UIRefs.HomeUI and UIRefs.HomeUI.actionLayout then
            UIRefs.HomeUI.actionLayout.CellSize = UDim2.new(0.25, -8, 0, 102)
        end
    end
end

UIRefs.ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateResponsiveLayout)

UIRefs.WindowState.setBodyVisible = function(visible)
    if UIRefs.Footer then UIRefs.Footer.Visible = visible end
    if UIRefs.SidebarScroll then UIRefs.SidebarScroll.Visible = visible end
    if UIRefs.SettingsButton then UIRefs.SettingsButton.Visible = visible end
    if visible then
        AI.UpdateUIForTab(activeTab)
    else
        if UIRefs.ChatStage then UIRefs.ChatStage.Visible = false end
        if UIRefs.InputBar then UIRefs.InputBar.Visible = false end
        if UIRefs.ScriptUI and UIRefs.ScriptUI.View then UIRefs.ScriptUI.View.Visible = false end
        if UIRefs.CodeEditorFrame then UIRefs.CodeEditorFrame.Visible = false end
        if UIRefs.HomeUI and UIRefs.HomeUI.View then UIRefs.HomeUI.View.Visible = false end
        if SettingsView then SettingsView.Visible = false end
    end
end

UIRefs.WindowState.setState = function(newState)
    local previousState = UIRefs.WindowState.state
    if previousState == "normal" and newState ~= "normal" then
        UIRefs.WindowState.normalSize = UIRefs.MainFrame.Size
        UIRefs.WindowState.normalPosition = UIRefs.MainFrame.Position
    end
    UIRefs.WindowState.state = newState
    setMenuOpen(nil)
    toggleEffortPopup(false)
    UIRefs.WindowState.setBodyVisible(newState ~= "minimized")
    if newState == "normal" then
        local goal = { Size = UIRefs.WindowState.normalSize }
        if previousState == "maximized" then goal.Position = UIRefs.WindowState.normalPosition end
        tween(UIRefs.MainFrame, goal, 0.22)
    elseif newState == "minimized" then
        tween(UIRefs.MainFrame, {
            Size = UDim2.fromOffset(UIRefs.WindowState.normalSize.X.Offset, UIRefs.MINIMIZED_HEIGHT),
            Position = previousState == "maximized" and UIRefs.WindowState.normalPosition or UIRefs.MainFrame.Position,
        }, 0.22)
    else
        local vp = viewportSize()
        tween(UIRefs.MainFrame, {
            Size = UDim2.fromOffset(math.max(420, vp.X - 32), math.max(300, vp.Y - 32)),
            Position = UDim2.fromOffset(16, 16),
        }, 0.22)
    end
    updateResponsiveLayout()
end

UIRefs.MinBtn.Activated:Connect(function()
    UIRefs.WindowState.setState(UIRefs.WindowState.state == "minimized" and "normal" or "minimized")
end)
UIRefs.MaxBtn.Activated:Connect(function()
    UIRefs.WindowState.setState(UIRefs.WindowState.state == "maximized" and "normal" or "maximized")
end)
UIRefs.CloseBtn.Activated:Connect(function()
    -- X exits the hub: release every global connection, then destroy the UI.
    for key, conn in pairs(UIRefs.ShellConnections) do
        conn:Disconnect()
        UIRefs.ShellConnections[key] = nil
    end
    if UIRefs.ScreenGui then UIRefs.ScreenGui:Destroy() end
end)

-- Divider resize
UIRefs.WindowState.resizing = false
UIRefs.WindowState.resizeStartX = 0
UIRefs.WindowState.resizeStartWidth = sidebarWidth
UIRefs.DividerHitbox.MouseEnter:Connect(function()
    tween(UIRefs.DividerLine, { BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0.1 }, 0.12)
end)
UIRefs.DividerHitbox.MouseLeave:Connect(function()
    if not UIRefs.WindowState.resizing then
        tween(UIRefs.DividerLine, { BackgroundColor3 = Theme.Border, BackgroundTransparency = 0.65 }, 0.12)
    end
end)
UIRefs.DividerHitbox.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        UIRefs.WindowState.resizing = true
        UIRefs.WindowState.resizeStartX = input.UserInputType == Enum.UserInputType.Touch and input.Position.X or UIRefs.UserInputService:GetMouseLocation().X
        UIRefs.WindowState.resizeStartWidth = sidebarWidth
        tween(UIRefs.DividerLine, { BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0 }, 0.1)
    end
end)

-- Drag with inertia & lift
do
    local sm = UIRefs.ShellMotion
    local function getPointer(input)
        if input.UserInputType == Enum.UserInputType.Touch then return Vector2.new(input.Position.X, input.Position.Y) end
        return UIRefs.UserInputService:GetMouseLocation()
    end

    local function stepDrag(dt)
        dt = math.min(dt, 1 / 20)
        local main = UIRefs.MainFrame
        if not main or not main.Parent or ThemeEngine.isReducedMotion() then
            if sm.dragConn then sm.dragConn:Disconnect(); sm.dragConn = nil end
            return
        end
        local target = RuntimeDiagnostics.DragTargetPos
        local follow = 1 - math.exp(-dt * (sm.dragActive and 26 or 14))
        local px, py = sm.curX, sm.curY
        sm.curX = sm.curX + (target.X.Offset - sm.curX) * follow
        sm.curY = sm.curY + (target.Y.Offset - sm.curY) * follow
        if sm.dragActive then
            local blend = 1 - math.exp(-dt * 18)
            sm.vx = sm.vx + ((sm.curX - px) / dt - sm.vx) * blend
            sm.vy = sm.vy + ((sm.curY - py) / dt - sm.vy) * blend
        end
        sm.dragLift = sm.dragLift + ((sm.dragActive and 1 or 0) - sm.dragLift) * (1 - math.exp(-dt * 16))
        main.Position = UDim2.new(target.X.Scale, math.floor(sm.curX + 0.5), target.Y.Scale, math.floor(sm.curY + 0.5))
        UIRefs.ApplyRootScale()

        if not sm.dragActive and math.abs(target.X.Offset - sm.curX) < 0.5 and math.abs(target.Y.Offset - sm.curY) < 0.5 and sm.dragLift < 0.01 then
            sm.curX, sm.curY, sm.dragLift = target.X.Offset, target.Y.Offset, 0
            main.Position = target
            UIRefs.ApplyRootScale()
            if sm.dragConn then sm.dragConn:Disconnect(); sm.dragConn = nil end
        end
    end

    local function beginDrag(input, fromTitle)
        if RuntimeDiagnostics.EffortSliderDragging or RuntimeDiagnostics.Dragging
            or not UIRefs.ScreenGui.Enabled or UIRefs.WindowState.state == "maximized"
            or UIRefs.WindowState.resizing then return end
        local it = input.UserInputType
        if it ~= Enum.UserInputType.MouseButton1 and it ~= Enum.UserInputType.Touch then return end
        local pointer = getPointer(input)
        local pos, sz = UIRefs.MainFrame.AbsolutePosition, UIRefs.MainFrame.AbsoluteSize
        if pointer.X < pos.X or pointer.Y < pos.Y or pointer.X > pos.X + sz.X or pointer.Y > pos.Y + sz.Y then return end

        if not fromTitle and UIRefs.EffortPopup and UIRefs.EffortPopup.Visible then
            local pp, ps = UIRefs.EffortPopup.AbsolutePosition, UIRefs.EffortPopup.AbsoluteSize
            if pointer.X >= pp.X and pointer.X <= pp.X + ps.X and pointer.Y >= pp.Y and pointer.Y <= pp.Y + ps.Y then return end
        end
        if not fromTitle then
            local ok, hits = pcall(function() return playerGui:GetGuiObjectsAtPosition(pointer.X, pointer.Y) end)
            if ok then
                for _, obj in ipairs(hits) do
                    if obj ~= UIRefs.MainFrame and obj:IsDescendantOf(UIRefs.MainFrame) then
                        if obj:IsA("TextBox") or obj == UIRefs.DividerHitbox or (obj.Active and not obj:IsA("ScrollingFrame") and not obj:IsA("GuiButton") and obj ~= UIRefs.TitleGroup and obj ~= UIRefs.TitleBar and obj ~= UIRefs.InputBar) then
                            return
                        end
                    end
                end
            end
        end

        RuntimeDiagnostics.DragStartPointer = pointer
        RuntimeDiagnostics.DragStartAbsolute = pos
        RuntimeDiagnostics.DragStartPosition = UIRefs.MainFrame.Position
        RuntimeDiagnostics.DragTargetPos = UIRefs.MainFrame.Position
        RuntimeDiagnostics.Dragging = true
        RuntimeDiagnostics.DragPointerType = it
        sm.dragActive = false
        sm.vx, sm.vy = 0, 0
    end

    UIRefs.TitleGroup.InputBegan:Connect(function(input) beginDrag(input, true) end)
    UIRefs.TitleBar.InputBegan:Connect(function(input) beginDrag(input, true) end)
    UIRefs.ShellConnections.inputBegan = UIRefs.UserInputService.InputBegan:Connect(function(input, gp)
        beginDrag(input, false)
        if gp then return end
        if UIRefs.UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode == Enum.KeyCode.RightShift then
            if not UIRefs.ScreenGui.Enabled then
                UIRefs.ScreenGui.Enabled = true
                UIRefs.WindowState.setState("normal")
            else
                UIRefs.WindowState.setState(UIRefs.WindowState.state == "minimized" and "normal" or "minimized")
            end
        elseif input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
            if UIRefs.SaveAsPopup.Visible then
                closeSaveAsPopup()
            elseif UIRefs.OptionsMenu.Visible then
                setMenuOpen(nil)
            elseif UIRefs.EffortPopup.Visible then
                toggleEffortPopup(false)
            elseif sm.compact and sm.drawerOpen then
                setDrawerOpen(false)
            elseif activeView == "settings" then
                setActiveTab(activeTab)
            end
        end
    end)

    UIRefs.UserInputService.InputChanged:Connect(function(input)
        if not UIRefs.ScreenGui.Enabled then return end
        local it = input.UserInputType
        local isMove = it == Enum.UserInputType.MouseMovement
        local isTouch = it == Enum.UserInputType.Touch
        if not isMove and not isTouch then return end
        local pointer = getPointer(input)
        if UIRefs.WindowState.resizing then
            setSidebarWidth(UIRefs.WindowState.resizeStartWidth + (pointer.X - UIRefs.WindowState.resizeStartX))
            return
        end
        if not RuntimeDiagnostics.Dragging then return end
        local matching = (RuntimeDiagnostics.DragPointerType == Enum.UserInputType.MouseButton1 and isMove)
            or (RuntimeDiagnostics.DragPointerType == Enum.UserInputType.Touch and isTouch)
        if not matching then return end
        local delta = pointer - RuntimeDiagnostics.DragStartPointer
        if delta.Magnitude < 6 then return end
        if not sm.dragActive then
            sm.dragActive = true
            sm.curX = UIRefs.MainFrame.Position.X.Offset
            sm.curY = UIRefs.MainFrame.Position.Y.Offset
            if not ThemeEngine.isReducedMotion() and not sm.dragConn then
                sm.dragConn = UIRefs.RunService.RenderStepped:Connect(stepDrag)
                UIRefs.ShellConnections.drag = sm.dragConn
            end
        end
        local vp = viewportSize()
        local frameSize = UIRefs.MainFrame.AbsoluteSize
        local startAbs = RuntimeDiagnostics.DragStartAbsolute
        local targetX = math.clamp(startAbs.X + delta.X, 0, math.max(0, vp.X - frameSize.X))
        local targetY = math.clamp(startAbs.Y + delta.Y, 0, math.max(0, vp.Y - frameSize.Y))
        local startPos = RuntimeDiagnostics.DragStartPosition
        RuntimeDiagnostics.DragTargetPos = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + targetX - startAbs.X,
            startPos.Y.Scale, startPos.Y.Offset + targetY - startAbs.Y
        )
        if ThemeEngine.isReducedMotion() then
            UIRefs.MainFrame.Position = RuntimeDiagnostics.DragTargetPos
        end
    end)

    UIRefs.ShellConnections.dragEnded = UIRefs.UserInputService.InputEnded:Connect(function(input)
        local it = input.UserInputType
        if it == Enum.UserInputType.MouseButton1 or it == Enum.UserInputType.Touch then
            if RuntimeDiagnostics.Dragging then
                RuntimeDiagnostics.Dragging = false
                RuntimeDiagnostics.DragPointerType = nil
                if sm.dragActive then
                    sm.dragActive = false
                    if not ThemeEngine.isReducedMotion() then
                        local vp = viewportSize()
                        local fs = UIRefs.MainFrame.AbsoluteSize
                        local cur = RuntimeDiagnostics.DragTargetPos
                        local sAbs = RuntimeDiagnostics.DragStartAbsolute
                        local sPos = RuntimeDiagnostics.DragStartPosition
                        local rawX = cur.X.Offset + sm.vx * 0.07
                        local rawY = cur.Y.Offset + sm.vy * 0.07
                        local cX = math.clamp(sAbs.X + (rawX - sPos.X.Offset), 0, math.max(0, vp.X - fs.X))
                        local cY = math.clamp(sAbs.Y + (rawY - sPos.Y.Offset), 0, math.max(0, vp.Y - fs.Y))
                        RuntimeDiagnostics.DragTargetPos = UDim2.new(sPos.X.Scale, sPos.X.Offset + (cX - sAbs.X), sPos.Y.Scale, sPos.Y.Offset + (cY - sAbs.Y))
                    else
                        UIRefs.MainFrame.Position = RuntimeDiagnostics.DragTargetPos
                        sm.dragLift = 0
                        UIRefs.ApplyRootScale()
                    end
                end
            end
            if UIRefs.WindowState.resizing then
                UIRefs.WindowState.resizing = false
                tween(UIRefs.DividerLine, { BackgroundColor3 = Theme.Border, BackgroundTransparency = 0.65 }, 0.14)
            end
        end
    end)
end

-- Live OS accessibility listeners
pcall(function()
    UIRefs.ShellConnections.textSize = GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(function()
        if AI.TextScaleMode == "Auto" then ThemeEngine.refreshTextScaling() end
    end)
    GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
        UIRefs.RefreshGlassAndAccessibility()
    end)
end)

--============================================================
--// INITIAL STATE & SMOOTH ENTRANCE
--============================================================
updateResponsiveLayout()
AI.RefreshSendButton()

if selectedConversationId and not getConversation(selectedConversationId) then selectedConversationId = nil end
if not selectedConversationId and #conversations > 0 then selectedConversationId = conversations[1].id end
refreshConversationStyles()

if selectedConversationId then
    if UIRefs.ChatTitle then UIRefs.ChatTitle.Text = getConversation(selectedConversationId).title end
    chatHasContent = #getConversation(selectedConversationId).history > 0
    if UIRefs.EmptyChatLabel then UIRefs.EmptyChatLabel.Visible = not chatHasContent end
else
    if UIRefs.ChatTitle then UIRefs.ChatTitle.Text = "Dr4gonik Hub" end
    if UIRefs.EmptyChatLabel then
        UIRefs.EmptyChatLabel.Text = "Welcome to Dr4gonik Hub.\n\nStart a conversation or open Scripts."
        UIRefs.EmptyChatLabel.Visible = true
    end
    chatHasContent = false
end

setActiveTab("Home")
UIRefs.ScriptUI.refreshCards()
UIRefs.RefreshGlassAndAccessibility()

if not ThemeEngine.isReducedMotion() then
    UIRefs.ShellMotion.openScale = 0.92
    UIRefs.ApplyRootScale()
    local opener = Instance.new("NumberValue")
    opener.Value = 0.92
    opener:GetPropertyChangedSignal("Value"):Connect(function()
        UIRefs.ShellMotion.openScale = opener.Value
        UIRefs.ApplyRootScale()
    end)
    local tw = TweenService:Create(opener, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = 1 })
    tw.Completed:Connect(function() opener:Destroy() end)
    tw:Play()
end

if UIRefs.UserInputService.GamepadEnabled then
    pcall(function() GuiService.SelectedObject = UIRefs.CoworkTab end)
end
