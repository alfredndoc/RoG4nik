--============================================================
--// UNIFIED SETTINGS VIEW (AI · APPEARANCE · ACCESSIBILITY)
--============================================================
local SettingsView
local setEffortIndex

do
    local ProviderDropdownMenu, closeProviderDropdown

    SettingsView = create("Frame", {
        Name = "SettingsView",
        Position = UDim2.new(0, 0, 0, UIRefs.CHAT_TOP),
        Size = UDim2.new(1, 0, 1, -(UIRefs.CHAT_TOP + 6)),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Visible = false,
        ZIndex = 5,
    }, UIRefs.Content)

    local SettingsTabs = create("Frame", {
        Name = "SettingsTabs",
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = Theme.SegmentedBg,
        BorderSizePixel = 0,
        ZIndex = 6,
    }, SettingsView)
    corner(SettingsTabs, 10)
    ThemeEngine.registerSurface(SettingsTabs, "segmented", { withRimGradient = false })
    padding(SettingsTabs, 3, 3, 3, 3)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 3),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, SettingsTabs)

    local function makeTabButton(title, order)
        local btn = create("TextButton", {
            Name = title .. "SettingsTab",
            Size = UDim2.new(1 / 3, -2, 1, 0),
            BackgroundColor3 = Theme.Hover,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = title,
            TextColor3 = Theme.MutedText,
            Font = Theme.FontBold,
            TextSize = 11,
            AutoButtonColor = false,
            LayoutOrder = order,
            ZIndex = 7,
        }, SettingsTabs)
        corner(btn, 7)
        ThemeEngine.makeSelectable(btn, true)
        return btn
    end

    local AITabButton = makeTabButton("AI", 1)
    local AppearanceTabButton = makeTabButton("Appearance", 2)
    local AccessibilityTabButton = makeTabButton("Accessibility", 3)

    local function makeSettingsScroller(name)
        local scroll = create("ScrollingFrame", {
            Name = name,
            Position = UDim2.new(0, 0, 0, 48),
            Size = UDim2.new(1, 0, 1, -48),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            Visible = false,
            ZIndex = 5,
        }, SettingsView)
        ThemeEngine.styleScrollBar(scroll)
        create("UIListLayout", { Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
        padding(scroll, 2, 8, 4, 16)
        return scroll
    end

    local AISettingsScroll = makeSettingsScroller("AISettingsScroll")
    local AppearanceSettingsScroll = makeSettingsScroller("AppearanceSettingsScroll")
    local AccessibilitySettingsScroll = makeSettingsScroller("AccessibilitySettingsScroll")

    local tabMap = {
        AI = { btn = AITabButton, scroll = AISettingsScroll },
        Appearance = { btn = AppearanceTabButton, scroll = AppearanceSettingsScroll },
        Accessibility = { btn = AccessibilityTabButton, scroll = AccessibilitySettingsScroll },
    }

    local function setSettingsTab(tabName)
        for name, entry in pairs(tabMap) do
            local active = name == tabName
            entry.scroll.Visible = active
            entry.btn.BackgroundTransparency = active and 0 or 1
            entry.btn.TextColor3 = active and Theme.PrimaryText or Theme.MutedText
        end
        if closeProviderDropdown then closeProviderDropdown(false) end
    end
    AITabButton.Activated:Connect(function() setSettingsTab("AI") end)
    AppearanceTabButton.Activated:Connect(function() setSettingsTab("Appearance") end)
    AccessibilityTabButton.Activated:Connect(function() setSettingsTab("Accessibility") end)
    setSettingsTab("AI")

    local function makeSection(title, order, parentScroll)
        local section = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = order,
            ZIndex = 6,
        }, parentScroll)
        create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, section)
        create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            Text = title:upper(),
            TextColor3 = Theme.QuietText,
            Font = Theme.FontBold,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 1,
            ZIndex = 7,
        }, section)
        return section
    end

    local toggleButtons = {}
    local function addToggleRow(section, titleText, detailText, getVal, setVal, order, regKey)
        local row = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            LayoutOrder = order,
            ZIndex = 7,
        }, section)
        corner(row, 11)
        ThemeEngine.registerSurface(row, "card", { withRimGradient = false })
        padding(row, 14, 12, 10, 10)

        local textCol = create("Frame", {
            Size = UDim2.new(1, -78, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 8,
        }, row)
        create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, textCol)
        create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = titleText,
            TextColor3 = Theme.PrimaryText,
            Font = Theme.FontBold,
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 1,
            ZIndex = 8,
        }, textCol)
        create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = detailText,
            TextColor3 = Theme.MutedText,
            Font = Theme.Font,
            TextSize = 11,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 2,
            ZIndex = 8,
        }, textCol)

        local initialOn = getVal() == true
        local btn = create("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(64, 30),
            BackgroundColor3 = initialOn and Theme.Accent or Theme.SegmentedBg,
            BorderSizePixel = 0,
            Text = initialOn and "ON" or "OFF",
            TextColor3 = initialOn and Theme.OnAccent or Theme.MutedText,
            Font = Theme.FontBold,
            TextSize = 11,
            AutoButtonColor = false,
            ZIndex = 9,
        }, row)
        corner(btn, 7)
        ThemeEngine.makeSelectable(btn, true)
        if regKey then toggleButtons[regKey] = btn end

        local function syncBtn(on)
            btn.Text = on and "ON" or "OFF"
            tween(btn, {
                BackgroundColor3 = on and Theme.Accent or Theme.SegmentedBg,
                TextColor3 = on and Theme.OnAccent or Theme.MutedText,
            }, 0.14)
        end

        btn.Activated:Connect(function()
            local nextState = not (getVal() == true)
            setVal(nextState)
            syncBtn(nextState)
            saveSettings()
        end)
        return btn, syncBtn
    end

    --========================================================
    --// TAB 2: APPEARANCE & GLASS SHELL
    --========================================================
    local GlassSection = makeSection("Glass Shell & Surface", 1, AppearanceSettingsScroll)
    addToggleRow(
        GlassSection,
        "Glass Shell Transparency",
        "Frosted translucent panels with animated backdrop gradients and luminous rims. Turn off for crisp solid opaque surfaces.",
        function() return AI.GlassTransparency ~= false end,
        function(v)
            AI.GlassTransparency = v
            UIRefs.RefreshGlassAndAccessibility()
            ThemeEngine.Notify(v and "Glass transparency enabled" or "Solid opaque surface enabled", "info", 2.0)
        end,
        2
    )

    local PaletteSection = makeSection("Theme Palette", 2, AppearanceSettingsScroll)
    local paletteGrid = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        ZIndex = 7,
    }, PaletteSection)
    create("UIGridLayout", {
        CellSize = UDim2.new(0.5, -5, 0, 48),
        CellPadding = UDim2.fromOffset(8, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, paletteGrid)

    local themeCards = {}
    local function refreshThemeCards()
        for tName, entry in pairs(themeCards) do
            local active = ThemeEngine.CurrentThemeName == tName
            entry.btn.BackgroundColor3 = active and Theme.Selected or Theme.Panel
            local st = entry.btn:FindFirstChild("SurfaceStroke")
            if st then
                st.Color = active and Theme.Accent or Theme.Border
                st.Transparency = active and 0.1 or 0.45
            end
            entry.check.Visible = active
        end
    end

    for idx, tName in ipairs(themeOrder) do
        local preset = Themes[tName]
        local card = create("TextButton", {
            Name = "ThemeCard_" .. tName,
            BackgroundColor3 = ThemeEngine.CurrentThemeName == tName and Theme.Selected or Theme.Panel,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = idx,
            ZIndex = 8,
        }, paletteGrid)
        corner(card, 10)
        ThemeEngine.registerSurface(card, "card", { withRimGradient = false })
        ThemeEngine.bindSoftButton(card, { BackgroundColor3 = Theme.Hover }, 1.02)

        local swatch = create("Frame", {
            Position = UDim2.new(0, 10, 0.5, -11),
            Size = UDim2.fromOffset(22, 22),
            BackgroundColor3 = preset.Accent,
            BorderSizePixel = 0,
            ZIndex = 9,
        }, card)
        corner(swatch, 6)
        stroke(swatch, preset.Border, 1, 0.25)

        create("TextLabel", {
            Position = UDim2.new(0, 40, 0, 0),
            Size = UDim2.new(1, -68, 1, 0),
            BackgroundTransparency = 1,
            Text = themeDisplayNames[tName] or tName,
            TextColor3 = Theme.PrimaryText,
            Font = Theme.FontBold,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 9,
        }, card)

        local checkHost = create("Frame", {
            Name = "CheckHost",
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 1,
            Visible = ThemeEngine.CurrentThemeName == tName,
            ZIndex = 9,
        }, card)
        ThemeEngine.Icons.build("check", checkHost, { size = 13, colorRole = "Accent", zIndex = 10 })

        themeCards[tName] = { btn = card, check = checkHost }
        card.Activated:Connect(function()
            ThemeEngine.setTheme(tName)
            refreshThemeCards()
            ThemeEngine.Notify("Theme: " .. (themeDisplayNames[tName] or tName), "info", 1.8)
        end)
    end

    --========================================================
    --// TAB 3: ACCESSIBILITY & DIAGNOSTICS
    --========================================================
    local ScaleSection = makeSection("Text Scaling (PreferredTextSize)", 1, AccessibilitySettingsScroll)
    local scaleContainer = create("Frame", {
        Size = UDim2.new(1, 0, 0, 74),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        LayoutOrder = 2,
        ZIndex = 7,
    }, ScaleSection)
    corner(scaleContainer, 11)
    ThemeEngine.registerSurface(scaleContainer, "card", { withRimGradient = false })
    padding(scaleContainer, 12, 12, 10, 10)

    create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = "Interface Text Size · Auto follows Roblox PreferredTextSize",
        TextColor3 = Theme.PrimaryText,
        Font = Theme.FontBold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 8,
    }, scaleContainer)

    local scaleStrip = create("Frame", {
        Position = UDim2.new(0, 0, 0, 24),
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = Theme.SegmentedBg,
        BorderSizePixel = 0,
        ZIndex = 8,
    }, scaleContainer)
    corner(scaleStrip, 8)
    padding(scaleStrip, 3, 3, 3, 3)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 3),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, scaleStrip)

    local scaleModes = {
        { id = "Auto", label = "Auto" },
        { id = "0.85", label = "85%" },
        { id = "1.0",  label = "100%" },
        { id = "1.15", label = "115%" },
        { id = "1.3",  label = "130%" },
    }
    local scaleBtns = {}
    local function refreshScaleBtns()
        for id, btn in pairs(scaleBtns) do
            local active = (AI.TextScaleMode or "Auto") == id
            btn.BackgroundTransparency = active and 0 or 1
            btn.TextColor3 = active and Theme.OnAccent or Theme.MutedText
        end
    end
    for idx, spec in ipairs(scaleModes) do
        local btn = create("TextButton", {
            Size = UDim2.new(1 / #scaleModes, -2, 1, 0),
            BackgroundColor3 = Theme.Accent,
            BackgroundTransparency = (AI.TextScaleMode == spec.id) and 0 or 1,
            BorderSizePixel = 0,
            Text = spec.label,
            TextColor3 = (AI.TextScaleMode == spec.id) and Theme.OnAccent or Theme.MutedText,
            Font = Theme.FontBold,
            TextSize = 10,
            AutoButtonColor = false,
            LayoutOrder = idx,
            ZIndex = 9,
        }, scaleStrip)
        corner(btn, 6)
        ThemeEngine.makeSelectable(btn, true)
        scaleBtns[spec.id] = btn
        btn.Activated:Connect(function()
            AI.TextScaleMode = spec.id
            refreshScaleBtns()
            ThemeEngine.refreshTextScaling()
            saveSettings()
        end)
    end

    local ContrastSection = makeSection("Contrast & Motion", 2, AccessibilitySettingsScroll)
    addToggleRow(
        ContrastSection,
        "High-Contrast Mode",
        "Boosts text contrast, thickens panel borders, and sharpens selection rings.",
        function() return AI.HighContrast == true end,
        function(v)
            AI.HighContrast = v
            UIRefs.RefreshGlassAndAccessibility()
            refreshThemeCards()
            ThemeEngine.Notify(v and "High-contrast enabled" or "Standard contrast restored", "info", 2.0)
        end,
        2
    )
    addToggleRow(
        ContrastSection,
        "Reduced Motion",
        "Disables ambient gradient drift, rotating rims, drag inertia, and pop-in tweens (also honors OS ReducedMotionEnabled).",
        function() return AI.ReducedMotion == true end,
        function(v)
            AI.ReducedMotion = v
            UIRefs.RefreshGlassAndAccessibility()
            ThemeEngine.Notify(v and "Reduced motion enabled" or "Motion enabled", "info", 2.0)
        end,
        3
    )

    local NavSection = makeSection("Keyboard & Gamepad Navigation", 3, AccessibilitySettingsScroll)
    local navCard = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        LayoutOrder = 2,
        ZIndex = 7,
    }, NavSection)
    corner(navCard, 11)
    ThemeEngine.registerSurface(navCard, "card", { withRimGradient = false })
    padding(navCard, 14, 14, 10, 10)
    create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = "RightShift: Toggle minimize/restore  ·  D-Pad / Tab: Navigate focusable controls\nButtonB / Esc: Close active popup, drawer, or Settings  ·  Enter: Send message",
        TextColor3 = Theme.MutedText,
        Font = Theme.FontCode,
        TextSize = 10,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 8,
    }, navCard)

    local DiagSection = makeSection("Runtime Diagnostics", 4, AccessibilitySettingsScroll)
    local RuntimeDebugLabel = create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = "Tap Refresh diagnostics to inspect runtime state.",
        TextColor3 = Theme.MutedText,
        Font = Theme.FontCode,
        TextSize = 10,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 2,
        ZIndex = 7,
    }, DiagSection)
    RuntimeDiagnostics.ThemeDebugLabel = create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = "Theme engine: " .. RuntimeDiagnostics.LastThemeSwitch,
        TextColor3 = Theme.QuietText,
        Font = Theme.FontCode,
        TextSize = 10,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 3,
        ZIndex = 7,
    }, DiagSection)

    local RefreshDebugButton = create("TextButton", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        Text = "Refresh diagnostics",
        TextColor3 = Theme.PrimaryText,
        Font = Theme.FontBold,
        TextSize = 11,
        AutoButtonColor = false,
        LayoutOrder = 4,
        ZIndex = 7,
    }, DiagSection)
    corner(RefreshDebugButton, 9)
    ThemeEngine.registerSurface(RefreshDebugButton, "card", { withRimGradient = false })
    ThemeEngine.bindSoftButton(RefreshDebugButton, { BackgroundColor3 = Theme.Hover }, 1.02)
    RefreshDebugButton.Activated:Connect(function()
        local transport = (type(request) == "function") or (type(http_request) == "function")
            or (type(syn) == "table" and type(syn.request) == "function")
            or (type(http) == "table" and type(http.request) == "function")
        local lines = {
            "Context: " .. (UIRefs.RunService:IsClient() and "client" or "server"),
            "Theme: " .. ThemeEngine.CurrentThemeName .. " · Glass=" .. tostring(AI.GlassTransparency) .. " · HC=" .. tostring(AI.HighContrast),
            "HTTP=" .. tostring(transport) .. " · loadstring=" .. tostring(type(loadstring) == "function") .. " · fileIO=" .. tostring(type(readfile) == "function" and type(writefile) == "function"),
            "Sandbox runs: " .. tostring(#Sandbox.History) .. " · LastError: " .. tostring(RuntimeDiagnostics.LastError),
        }
        RuntimeDebugLabel.Text = table.concat(lines, "\n")
    end)

    --========================================================
    --// TAB 1: AI SETTINGS
    --========================================================
    local ProviderSection = makeSection("AI Provider", 1, AISettingsScroll)
    local ModelInput, EndpointInput
    local providerList = { "DeepSeek", "Gemini", "Groq", "OpenRouter", "Token Harbor", "OpenAI", "Custom" }

    local ProviderDropdownButton = create("TextButton", {
        Size = UDim2.new(1, 0, 0, 56),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = 2,
        ZIndex = 8,
    }, ProviderSection)
    corner(ProviderDropdownButton, 11)
    ThemeEngine.registerSurface(ProviderDropdownButton, "card", { withRimGradient = false })
    ThemeEngine.bindSoftButton(ProviderDropdownButton, { BackgroundColor3 = Theme.PanelRaised }, 1.01)

    local ProviderIcon = create("Frame", {
        Position = UDim2.new(0, 12, 0.5, -17),
        Size = UDim2.fromOffset(34, 34),
        BackgroundColor3 = Theme.AccentSoft,
        BorderSizePixel = 0,
        ZIndex = 9,
    }, ProviderDropdownButton)
    corner(ProviderIcon, 8)
    ThemeEngine.Icons.build("hub", ProviderIcon, { size = 18, colorRole = "Accent", zIndex = 10 })

    create("TextLabel", {
        Position = UDim2.new(0, 56, 0, 10),
        Size = UDim2.new(1, -104, 0, 14),
        BackgroundTransparency = 1,
        Text = "ACTIVE PROVIDER",
        TextColor3 = Theme.QuietText,
        Font = Theme.FontBold,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 9,
    }, ProviderDropdownButton)
    local SelectedProviderLabel = create("TextLabel", {
        Position = UDim2.new(0, 56, 0, 26),
        Size = UDim2.new(1, -104, 0, 20),
        BackgroundTransparency = 1,
        Text = AI.Provider,
        TextColor3 = Theme.PrimaryText,
        Font = Theme.FontBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 9,
    }, ProviderDropdownButton)

    local chevronWrap = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(26, 26),
        BackgroundColor3 = Theme.SegmentedBg,
        BorderSizePixel = 0,
        ZIndex = 9,
    }, ProviderDropdownButton)
    corner(chevronWrap, 7)
    local chevronIcon = ThemeEngine.Icons.build("chevronDown", chevronWrap, { size = 12, colorRole = "MutedText", zIndex = 10 })

    ProviderDropdownMenu = create("ScrollingFrame", {
        Name = "ProviderDropdownMenu",
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundColor3 = Theme.PanelRaised,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Visible = false,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        LayoutOrder = 3,
        ZIndex = 8,
    }, ProviderSection)
    corner(ProviderDropdownMenu, 11)
    ThemeEngine.registerSurface(ProviderDropdownMenu, "popup", { withRimGradient = true })
    padding(ProviderDropdownMenu, 6, 6, 6, 6)
    ThemeEngine.styleScrollBar(ProviderDropdownMenu)
    create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ProviderDropdownMenu)

    local providerOptions = {}
    closeProviderDropdown = function(animate)
        chevronIcon.Rotation = 0
        if animate and ProviderDropdownMenu.Visible then
            local closing = tween(ProviderDropdownMenu, { Size = UDim2.new(1, 0, 0, 0) }, 0.14, Enum.EasingStyle.Quint)
            if closing then
                closing.Completed:Connect(function(state)
                    if state == Enum.PlaybackState.Completed and ProviderDropdownMenu.Size.Y.Offset == 0 then
                        ProviderDropdownMenu.Visible = false
                    end
                end)
            else
                ProviderDropdownMenu.Visible = false
            end
        else
            ProviderDropdownMenu.Visible = false
            ProviderDropdownMenu.Size = UDim2.new(1, 0, 0, 0)
        end
    end

    local function chooseProvider(prov)
        AI.Provider = prov
        if prov ~= "Custom" then
            AI.Endpoint = UIRefs.ProviderPresets[prov].endpoint
            AI.Model = UIRefs.ProviderPresets[prov].models[1]
        else
            AI.Endpoint = AI.CustomEndpoint
        end
        SelectedProviderLabel.Text = prov
        for name, opt in pairs(providerOptions) do
            local active = name == prov
            opt.btn.BackgroundColor3 = active and Theme.Selected or Theme.PanelRaised
            opt.btn.TextColor3 = active and Theme.PrimaryText or Theme.MutedText
            opt.check.Visible = active
        end
        saveSettings()
        if ModelInput then ModelInput.Text = AI.Model end
        if EndpointInput then
            EndpointInput.Text = (AI.Provider == "Custom") and AI.CustomEndpoint or AI.Endpoint
            EndpointInput.TextEditable = AI.Provider == "Custom"
        end
        closeProviderDropdown(true)
    end

    for i, prov in ipairs(providerList) do
        local option = create("TextButton", {
            Name = "ProviderOption_" .. prov:gsub("%s", ""),
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundColor3 = prov == AI.Provider and Theme.Selected or Theme.PanelRaised,
            BorderSizePixel = 0,
            Text = prov,
            TextColor3 = prov == AI.Provider and Theme.PrimaryText or Theme.MutedText,
            Font = Theme.FontMedium,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            AutoButtonColor = false,
            LayoutOrder = i,
            ZIndex = 9,
        }, ProviderDropdownMenu)
        corner(option, 7)
        padding(option, 10, 32, 0, 0)
        ThemeEngine.makeSelectable(option, true)

        local checkHost = create("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(14, 14),
            BackgroundTransparency = 1,
            Visible = prov == AI.Provider,
            ZIndex = 10,
        }, option)
        ThemeEngine.Icons.build("check", checkHost, { size = 12, colorRole = "Accent", zIndex = 11 })

        providerOptions[prov] = { btn = option, check = checkHost }
        option.Activated:Connect(function() chooseProvider(prov) end)
    end

    ProviderDropdownButton.Activated:Connect(function()
        local open = not ProviderDropdownMenu.Visible
        if open then
            ProviderDropdownMenu.CanvasPosition = Vector2.new(0, 0)
            ProviderDropdownMenu.Size = UDim2.new(1, 0, 0, 0)
            ProviderDropdownMenu.Visible = true
            chevronIcon.Rotation = 180
            tween(ProviderDropdownMenu, { Size = UDim2.new(1, 0, 0, 168) }, 0.18, Enum.EasingStyle.Quint)
        else
            closeProviderDropdown(true)
        end
    end)

    local function makeFieldRow(section, titleText, initialText, placeholder, order)
        local row = create("Frame", {
            Size = UDim2.new(1, 0, 0, 62),
            BackgroundTransparency = 1,
            LayoutOrder = order,
            ZIndex = 7,
        }, section)
        create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            Text = titleText,
            TextColor3 = Theme.PrimaryText,
            Font = Theme.FontBold,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 8,
        }, row)
        local box = create("TextBox", {
            Position = UDim2.new(0, 0, 0, 22),
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            Text = initialText or "",
            PlaceholderText = placeholder or "",
            PlaceholderColor3 = Theme.QuietText,
            TextColor3 = Theme.PrimaryText,
            Font = Theme.FontCode,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            ZIndex = 8,
        }, row)
        corner(box, 9)
        padding(box, 12, 12, 0, 0)
        ThemeEngine.registerSurface(box, "card", { withRimGradient = false })
        ThemeEngine.makeSelectable(box, true)
        return box
    end

    local CredentialsSection = makeSection("Model & Credentials", 2, AISettingsScroll)
    ModelInput = makeFieldRow(CredentialsSection, "Model ID", AI.Model, "deepseek-flash", 2)
    ModelInput.FocusLost:Connect(function() AI.Model = ModelInput.Text; saveSettings() end)

    local ApiInput = makeFieldRow(CredentialsSection, "API Key", AI.ApiKey, "sk-...", 3)
    ApiInput.FocusLost:Connect(function() AI.ApiKey = ApiInput.Text; saveSettings() end)

    EndpointInput = makeFieldRow(CredentialsSection, "Endpoint", (AI.Provider == "Custom") and AI.CustomEndpoint or AI.Endpoint, "https://...", 4)
    EndpointInput.TextEditable = AI.Provider == "Custom"
    EndpointInput.FocusLost:Connect(function()
        if AI.Provider == "Custom" then
            AI.CustomEndpoint = EndpointInput.Text
            AI.Endpoint = AI.CustomEndpoint
            saveSettings()
        end
    end)

    local GenSection = makeSection("Generation", 3, AISettingsScroll)
    local TemperatureInput = makeFieldRow(GenSection, "Temperature (0–2)", tostring(AI.Temperature), "0.7", 2)
    TemperatureInput.FocusLost:Connect(function()
        AI.Temperature = math.clamp(tonumber(TemperatureInput.Text) or 0.7, 0, 2)
        TemperatureInput.Text = tostring(AI.Temperature)
        saveSettings()
    end)
    local MaxTokensInput = makeFieldRow(GenSection, "Max output tokens (128–16384)", tostring(AI.MaxTokens), "1024", 3)
    MaxTokensInput.FocusLost:Connect(function()
        AI.MaxTokens = math.clamp(math.floor(tonumber(MaxTokensInput.Text) or 1024), 128, 16384)
        MaxTokensInput.Text = tostring(AI.MaxTokens)
        saveSettings()
    end)
    local ContextInput = makeFieldRow(GenSection, "Context window messages (2–100)", tostring(AI.ContextMessages), "30", 4)
    ContextInput.FocusLost:Connect(function()
        AI.ContextMessages = math.clamp(math.floor(tonumber(ContextInput.Text) or 30), 2, 100)
        ContextInput.Text = tostring(AI.ContextMessages)
        saveSettings()
    end)
    local TimeoutInput = makeFieldRow(GenSection, "Request timeout seconds (5–120)", tostring(AI.RequestTimeout), "45", 5)
    TimeoutInput.FocusLost:Connect(function()
        AI.RequestTimeout = math.clamp(math.floor(tonumber(TimeoutInput.Text) or 45), 5, 120)
        TimeoutInput.Text = tostring(AI.RequestTimeout)
        saveSettings()
    end)
    local MaxIterInput = makeFieldRow(GenSection, "Max tool iterations (1–10)", tostring(AI.MaxToolIterations), "4", 6)
    MaxIterInput.FocusLost:Connect(function()
        AI.MaxToolIterations = math.clamp(math.floor(tonumber(MaxIterInput.Text) or 4), 1, 10)
        MaxIterInput.Text = tostring(AI.MaxToolIterations)
        saveSettings()
    end)

    local PromptSection = makeSection("System Instructions", 4, AISettingsScroll)
    local SystemPromptInput = create("TextBox", {
        Size = UDim2.new(1, 0, 0, 104),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        Text = AI.SystemPrompt or "",
        PlaceholderText = "Optional instructions applied to each request…",
        PlaceholderColor3 = Theme.QuietText,
        TextColor3 = Theme.PrimaryText,
        Font = Theme.Font,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        ClearTextOnFocus = false,
        MultiLine = true,
        LayoutOrder = 2,
        ZIndex = 8,
    }, PromptSection)
    corner(SystemPromptInput, 10)
    padding(SystemPromptInput, 12, 12, 10, 10)
    ThemeEngine.registerSurface(SystemPromptInput, "card", { withRimGradient = false })
    ThemeEngine.makeSelectable(SystemPromptInput, true)
    SystemPromptInput.FocusLost:Connect(function() AI.SystemPrompt = SystemPromptInput.Text; saveSettings() end)

    local BehaviorSection = makeSection("Chat & Sandbox Behavior", 5, AISettingsScroll)
    local function bindAIBool(title, desc, key, order, onToggle)
        return addToggleRow(BehaviorSection, title, desc, function() return AI[key] end, function(v)
            AI[key] = v
            if onToggle then onToggle(v) end
        end, order, key)
    end

    bindAIBool("Send on Enter", "Press Enter to send a message (Shift+Enter inserts a newline).", "EnterToSend", 2)
    bindAIBool("Auto-scroll chat", "Keep the newest message in view unless scrolled up.", "AutoScroll", 3)
    bindAIBool("Chat timestamps", "Show monospace HH:MM timestamps on chat bubbles.", "ChatShowTimestamps", 4, function()
        if UIRefs.ChatDisplay then
            for _, desc in ipairs(UIRefs.ChatDisplay:GetDescendants()) do
                if desc.Name == "TimestampLabel" then
                    desc.Visible = AI.ChatShowTimestamps and desc.Text ~= ""
                end
            end
        end
    end)
    bindAIBool("Show tool panels", "Display collapsible [EXECUTE]/[INSPECT] output panels in All view.", "ChatShowTools", 5, function()
        if UIRefs.ApplyChatFilters then UIRefs.ApplyChatFilters() end
    end)
    bindAIBool("Mute non-error toasts", "Suppress informational toast banners during chat.", "ChatMuteNotifications", 6)
    bindAIBool("Save conversation history", "Persist chats locally via executor file storage.", "SaveHistory", 7)
    bindAIBool("Disable summarization", "Never send background requests to summarize older context.", "DisableSummarization", 8)
    bindAIBool("Auto-execute [EXECUTE] blocks", "Run tagged AI blocks automatically; untagged blocks display only.", "AutoExecute", 9)
    bindAIBool("Sandbox output capture", "Capture print/warn output inside [EXECUTE] blocks.", "CaptureOutput", 10)
    bindAIBool("Include workspace snapshot", "Attach a game.Workspace tree summary to requests.", "IncludeWorkspace", 11)

    local ConnectionSection = makeSection("Connection & Reset", 6, AISettingsScroll)
    local ConnectionStatus = create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = "Connection not tested.",
        TextColor3 = Theme.MutedText,
        Font = Theme.Font,
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 2,
        ZIndex = 7,
    }, ConnectionSection)

    local TestConnectionButton = create("TextButton", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Text = "Test API connection",
        TextColor3 = Theme.OnAccent,
        Font = Theme.FontBold,
        TextSize = 12,
        AutoButtonColor = false,
        LayoutOrder = 3,
        ZIndex = 7,
    }, ConnectionSection)
    corner(TestConnectionButton, 9)
    ThemeEngine.bindSoftButton(TestConnectionButton, { BackgroundColor3 = Theme.AccentHover }, 1.02)
    TestConnectionButton.Activated:Connect(function()
        if not AI.ApiKey or AI.ApiKey == "" then
            ConnectionStatus.Text = "Missing API key."
            ConnectionStatus.TextColor3 = Theme.Danger
            return
        end
        ConnectionStatus.Text = "Testing " .. AI.Provider .. " · " .. AI.Model .. "…"
        ConnectionStatus.TextColor3 = Theme.MutedText
        TestConnectionButton.Active = false
        task.spawn(function()
            local result, err = AI.CallAI({ { role = "user", content = "Reply with OK." } }, true)
            TestConnectionButton.Active = true
            if result then
                ConnectionStatus.Text = "OK · " .. tostring(result.content):sub(1, 90)
                ConnectionStatus.TextColor3 = Theme.Success
            else
                ConnectionStatus.Text = "Failed: " .. tostring(err):sub(1, 200)
                ConnectionStatus.TextColor3 = Theme.Danger
            end
        end)
    end)

    local ResetButton = create("TextButton", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        Text = "Restore default AI settings",
        TextColor3 = Theme.PrimaryText,
        Font = Theme.FontBold,
        TextSize = 12,
        AutoButtonColor = false,
        LayoutOrder = 4,
        ZIndex = 7,
    }, ConnectionSection)
    corner(ResetButton, 9)
    ThemeEngine.registerSurface(ResetButton, "card", { withRimGradient = false })
    ThemeEngine.bindSoftButton(ResetButton, { BackgroundColor3 = Theme.Hover }, 1.02)
    ResetButton.Activated:Connect(function()
        AI.Temperature = 0.7; AI.MaxTokens = 1024; AI.ContextMessages = 30; AI.RequestTimeout = 45
        AI.SystemPrompt = ""; AI.SaveHistory = true; AI.DisableSummarization = false
        AI.EnterToSend = true; AI.AutoScroll = true; AI.AutoExecute = true
        AI.CaptureOutput = true; AI.IncludeWorkspace = false; AI.MaxToolIterations = 4
        AI.Effort = "Medium"; AI.ChatShowTimestamps = true; AI.ChatShowTools = true
        AI.ChatMuteNotifications = false
        TemperatureInput.Text = tostring(AI.Temperature)
        MaxTokensInput.Text = tostring(AI.MaxTokens)
        ContextInput.Text = tostring(AI.ContextMessages)
        TimeoutInput.Text = tostring(AI.RequestTimeout)
        MaxIterInput.Text = tostring(AI.MaxToolIterations)
        SystemPromptInput.Text = AI.SystemPrompt
        for key, btn in pairs(toggleButtons) do
            local on = AI[key] == true
            btn.Text = on and "ON" or "OFF"
            tween(btn, {
                BackgroundColor3 = on and Theme.Accent or Theme.SegmentedBg,
                TextColor3 = on and Theme.OnAccent or Theme.MutedText,
            }, 0.14)
        end
        if setEffortIndex then setEffortIndex(3) end
        ConnectionStatus.Text = "Defaults restored."
        ConnectionStatus.TextColor3 = Theme.Success
        saveSettings()
    end)

    create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = "Security: file-enabled runtimes may store your API key in plain text.",
        TextColor3 = Theme.QuietText,
        Font = Theme.Font,
        TextSize = 10,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 7,
        ZIndex = 7,
    }, AISettingsScroll)

    SettingsView:GetPropertyChangedSignal("Visible"):Connect(function()
        if not SettingsView.Visible and closeProviderDropdown then closeProviderDropdown(false) end
    end)
end
