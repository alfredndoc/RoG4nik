--============================================================
--// GLASS SHELL UI (Experimental, adapted from Glass UI Shell v2)
--============================================================
do
    local GuiService = game:GetService("GuiService")
    local TweenService = game:GetService("TweenService")
    local UserInputService = UIRefs.UserInputService
    local RunService = UIRefs.RunService

    local RADIUS = { sm = 9, md = 12, lg = 18 }
    local SPACE = { xs = 4, sm = 8, md = 12, lg = 16 }

    local TWEEN_FAST = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local TWEEN_SMOOTH = TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    local TWEEN_SPRING = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

    local PALETTES = {
        Purple = {
            GradA = Color3.fromRGB(42, 29, 72),
            GradB = Color3.fromRGB(22, 18, 36),
            GradC = Color3.fromRGB(30, 19, 52),
            Canvas = Color3.fromRGB(23, 20, 31),
            Surface = Color3.fromRGB(33, 29, 44),
            Well = Color3.fromRGB(44, 39, 58),
            Hover = Color3.fromRGB(58, 51, 77),
            Border = Color3.fromRGB(65, 57, 86),
            Ink = Color3.fromRGB(241, 238, 250),
            InkMuted = Color3.fromRGB(171, 163, 194),
            Accent = Color3.fromRGB(185, 162, 255),
            AccentHover = Color3.fromRGB(205, 188, 255),
            OnAccent = Color3.fromRGB(27, 18, 48),
            IsLight = false,
        },
        Amber = {
            GradA = Color3.fromRGB(58, 41, 24),
            GradB = Color3.fromRGB(24, 19, 15),
            GradC = Color3.fromRGB(40, 28, 18),
            Canvas = Color3.fromRGB(23, 19, 15),
            Surface = Color3.fromRGB(34, 28, 22),
            Well = Color3.fromRGB(47, 39, 31),
            Hover = Color3.fromRGB(62, 52, 41),
            Border = Color3.fromRGB(74, 62, 48),
            Ink = Color3.fromRGB(247, 241, 232),
            InkMuted = Color3.fromRGB(185, 172, 153),
            Accent = Color3.fromRGB(245, 180, 84),
            AccentHover = Color3.fromRGB(255, 200, 119),
            OnAccent = Color3.fromRGB(36, 23, 4),
            IsLight = false,
        },
        Red = {
            GradA = Color3.fromRGB(64, 29, 38),
            GradB = Color3.fromRGB(24, 17, 20),
            GradC = Color3.fromRGB(44, 22, 30),
            Canvas = Color3.fromRGB(24, 18, 20),
            Surface = Color3.fromRGB(35, 26, 29),
            Well = Color3.fromRGB(48, 36, 40),
            Hover = Color3.fromRGB(65, 48, 53),
            Border = Color3.fromRGB(77, 57, 63),
            Ink = Color3.fromRGB(249, 239, 240),
            InkMuted = Color3.fromRGB(191, 169, 173),
            Accent = Color3.fromRGB(255, 138, 143),
            AccentHover = Color3.fromRGB(255, 166, 170),
            OnAccent = Color3.fromRGB(42, 11, 14),
            IsLight = false,
        },
    }

    local AUTO_GRADIENTS = {
        Dark = {
            GradA = Color3.fromRGB(38, 42, 68),
            GradB = Color3.fromRGB(20, 21, 28),
            GradC = Color3.fromRGB(28, 32, 50),
        },
        White = {
            GradA = Color3.fromRGB(228, 235, 255),
            GradB = Color3.fromRGB(246, 247, 252),
            GradC = Color3.fromRGB(220, 229, 250),
            IsLight = true,
        },
        Blue = {
            GradA = Color3.fromRGB(34, 60, 122),
            GradB = Color3.fromRGB(16, 28, 56),
            GradC = Color3.fromRGB(26, 46, 94),
        },
        MidnightBlue = {
            GradA = Color3.fromRGB(22, 34, 78),
            GradB = Color3.fromRGB(9, 13, 27),
            GradC = Color3.fromRGB(16, 24, 56),
        },
        Red = {
            GradA = PALETTES.Red.GradA,
            GradB = PALETTES.Red.GradB,
            GradC = PALETTES.Red.GradC,
        },
        CursorBlack = {
            GradA = Color3.fromRGB(32, 26, 56),
            GradB = Color3.fromRGB(8, 9, 12),
            GradC = Color3.fromRGB(19, 18, 34),
        },
    }

    local function toThemeTable(p)
        return {
            Background = p.Canvas,
            Sidebar = p.Surface,
            Panel = p.Surface,
            PanelRaised = p.Well,
            Hover = p.Hover,
            Selected = p.Well:Lerp(p.Accent, 0.2),
            Accent = p.Accent,
            AccentHover = p.AccentHover,
            AccentSoft = p.Canvas:Lerp(p.Accent, 0.24),
            PrimaryText = p.Ink,
            MutedText = p.InkMuted,
            QuietText = p.InkMuted:Lerp(p.Canvas, 0.35),
            Border = p.Border,
            Danger = Color3.fromRGB(235, 83, 91),
            White = Color3.new(1, 1, 1),
            RightBg = p.Canvas,
            SegmentedBg = p.Well,
        }
    end

    local function activePaletteName()
        local p = tostring(AI.GlassShellPalette or "Auto")
        if PALETTES[p] then return p end
        return "Auto"
    end

    local function resolvePalette()
        local choice = activePaletteName()
        if PALETTES[choice] then return PALETTES[choice] end
        local baseName = ThemeEngine.CurrentThemeName
        local base = Themes[baseName] or Themes.Dark
        local g = AUTO_GRADIENTS[baseName] or AUTO_GRADIENTS.Dark
        return {
            GradA = g.GradA,
            GradB = g.GradB,
            GradC = g.GradC,
            Canvas = base.Background,
            Surface = base.Panel,
            Well = base.SegmentedBg or base.PanelRaised,
            Hover = base.Hover,
            Border = base.Border,
            Ink = base.PrimaryText,
            InkMuted = base.MutedText,
            Accent = base.Accent,
            AccentHover = base.AccentHover,
            OnAccent = base.White,
            IsLight = g.IsLight == true,
        }
    end

    local function reduced()
        local ok, v = pcall(function() return GuiService.ReducedMotionEnabled end)
        return ok and v == true
    end

    local activeTweens = setmetatable({}, { __mode = "k" })
    local function cancelMotion(target, tag)
        local bucket = activeTweens[target]
        if bucket and bucket[tag] then
            pcall(function() bucket[tag]:Cancel() end)
            bucket[tag] = nil
        end
    end

    local function motion(target, tag, tweenInfo, props)
        if not target or not target.Parent then return nil end
        if reduced() then
            for k, v in pairs(props) do target[k] = v end
            return nil
        end
        local bucket = activeTweens[target]
        if not bucket then
            bucket = {}
            activeTweens[target] = bucket
        end
        cancelMotion(target, tag)
        local tw = TweenService:Create(target, tweenInfo, props)
        bucket[tag] = tw
        tw.Completed:Connect(function()
            if bucket[tag] == tw then bucket[tag] = nil end
        end)
        tw:Play()
        return tw
    end

    local GlassShell = {
        Active = false,
        PaletteOptions = { "Auto", "Purple", "Amber", "Red" },
    }
    UIRefs.GlassShell = GlassShell

    local state = {
        ambient = {},
        connections = {},
        styledObjects = {},
        disabledStrokes = {},
        savedCorners = {},
        backdrop = nil,
        edgeStroke = nil,
        edgeGradient = nil,
        shadow = nil,
        rootScale = nil,
        openScale = 1,
        baseScale = 1,
        dragActive = false,
        dragLift = 0,
        dragConn = nil,
        curX = 0,
        curY = 0,
        vx = 0,
        vy = 0,
        overlay = nil,
        toasts = nil,
        descendantConn = nil,
        sizeConn = nil,
        keyConn = nil,
        brandDiamond = nil,
    }

    local function ensureOverlay()
        if state.overlay and state.overlay.Parent then return state.overlay end
        local overlay = Instance.new("Frame")
        overlay.Name = "GlassShellOverlay"
        overlay.BackgroundTransparency = 1
        overlay.Size = UDim2.fromScale(1, 1)
        overlay.ZIndex = 140
        overlay:SetAttribute("GlassShellManaged", true)
        overlay.Parent = UIRefs.ScreenGui

        local toasts = Instance.new("Frame")
        toasts.Name = "GlassShellToasts"
        toasts.BackgroundTransparency = 1
        toasts.AnchorPoint = Vector2.new(1, 1)
        toasts.Position = UDim2.new(1, -SPACE.lg, 1, -SPACE.lg)
        toasts.Size = UDim2.new(0, 280, 1, -SPACE.lg * 2)
        toasts:SetAttribute("GlassShellManaged", true)
        toasts.Parent = overlay

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, SPACE.sm)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
        layout.Parent = toasts

        state.overlay = overlay
        state.toasts = toasts
        return overlay
    end

    local function addRim(parent, transparency, palette)
        if not parent or not parent.Parent then return nil end
        local existing = parent:FindFirstChild("GlassShellRim")
        local p = palette or resolvePalette()
        local rimColor = p.IsLight and p.Border or Color3.new(1, 1, 1)
        local rimTransparency = transparency or (p.IsLight and 0.55 or 0.84)

        if existing and existing:IsA("UIStroke") then
            existing.Color = rimColor
            existing.Transparency = rimTransparency
            return existing
        end

        local stroke = Instance.new("UIStroke")
        stroke.Name = "GlassShellRim"
        stroke.Color = rimColor
        stroke.Thickness = 1
        stroke.Transparency = rimTransparency
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke:SetAttribute("GlassShellManaged", true)

        local grad = Instance.new("UIGradient")
        grad.Name = "GlassShellRimGradient"
        grad.Rotation = 90
        grad.Transparency = NumberSequence.new(0, 0.75)
        grad:SetAttribute("GlassShellManaged", true)
        grad.Parent = stroke

        stroke.Parent = parent
        return stroke
    end

    function GlassShell.Notify(text, duration)
        if not UIRefs.ScreenGui or not UIRefs.ScreenGui.Parent then return end
        ensureOverlay()
        local p = resolvePalette()

        local toast = Instance.new("CanvasGroup")
        toast.Name = "GlassToast"
        toast.GroupTransparency = 1
        toast.BackgroundColor3 = p.Surface
        toast.BackgroundTransparency = 0.14
        toast.BorderSizePixel = 0
        toast.AutomaticSize = Enum.AutomaticSize.Y
        toast.Size = UDim2.new(1, 0, 0, 0)
        toast:SetAttribute("GlassShellManaged", true)

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, RADIUS.md)
        c.Parent = toast

        local rim = addRim(toast, p.IsLight and 0.5 or 0.8, p)
        if rim then rim:SetAttribute("GlassShellManaged", true) end

        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, SPACE.md)
        pad.PaddingBottom = UDim.new(0, SPACE.md)
        pad.PaddingLeft = UDim.new(0, SPACE.lg)
        pad.PaddingRight = UDim.new(0, SPACE.lg)
        pad.Parent = toast

        local lbl = Instance.new("TextLabel")
        lbl.BackgroundTransparency = 1
        lbl.Font = Theme.Font or Enum.Font.GothamMedium
        lbl.Text = tostring(text)
        lbl.TextColor3 = p.Ink
        lbl.TextSize = 13
        lbl.TextWrapped = true
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.AutomaticSize = Enum.AutomaticSize.Y
        lbl.Size = UDim2.new(1, 0, 0, 0)
        lbl:SetAttribute("GlassShellManaged", true)
        lbl.Parent = toast

        toast.Parent = state.toasts
        motion(toast, "fade", TWEEN_SMOOTH, { GroupTransparency = 0 })
        task.delay(duration or 2.8, function()
            if not toast.Parent then return end
            local t = motion(toast, "fade", TWEEN_SMOOTH, { GroupTransparency = 1 })
            if t then t.Completed:Wait() end
            if toast.Parent then toast:Destroy() end
        end)
    end

    local function stopAmbient()
        for _, tw in ipairs(state.ambient) do
            pcall(function() tw:Cancel() end)
        end
        table.clear(state.ambient)
        if state.brandDiamond and state.brandDiamond.Parent then
            state.brandDiamond.Rotation = 45
        end
    end

    local function startAmbient()
        stopAmbient()
        if not GlassShell.Active or reduced() then return end
        if UIRefs.WindowState and UIRefs.WindowState.state == "minimized" then return end
        if state.backdrop and state.backdrop.Parent then
            state.backdrop.Offset = Vector2.new(-0.18, 0)
            state.ambient[#state.ambient + 1] = TweenService:Create(
                state.backdrop,
                TweenInfo.new(7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
                { Offset = Vector2.new(0.18, 0) }
            )
        end
        if state.edgeGradient and state.edgeGradient.Parent then
            state.edgeGradient.Rotation = 0
            state.ambient[#state.ambient + 1] = TweenService:Create(
                state.edgeGradient,
                TweenInfo.new(9, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
                { Rotation = 360 }
            )
        end
        if state.brandDiamond and state.brandDiamond.Parent then
            state.brandDiamond.Rotation = 45
            state.ambient[#state.ambient + 1] = TweenService:Create(
                state.brandDiamond,
                TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
                { Rotation = 135 }
            )
        end
        for _, tw in ipairs(state.ambient) do
            tw:Play()
        end
    end

    local function applyScale()
        if not state.rootScale or not state.rootScale.Parent then return end
        state.rootScale.Scale = state.baseScale * state.openScale * (1 + 0.014 * state.dragLift)
    end

    local function updateResponsiveScale()
        if not GlassShell.Active then
            state.baseScale = 1
            return
        end
        if UIRefs.WindowState and UIRefs.WindowState.state == "maximized" then
            state.baseScale = 1
            applyScale()
            return
        end
        local vp = viewportSize()
        if vp.X <= 0 or vp.Y <= 0 then return end
        local w = UIRefs.MainFrame.Size.X.Offset > 0 and UIRefs.MainFrame.Size.X.Offset or UIRefs.WINDOW_WIDTH
        local h = UIRefs.MainFrame.Size.Y.Offset > 0 and UIRefs.MainFrame.Size.Y.Offset or UIRefs.WINDOW_HEIGHT
        state.baseScale = math.clamp(math.min((vp.X - 16) / w, (vp.Y - 16) / h, 1), 0.6, 1)
        applyScale()
    end

    local function paintShellGradients(p)
        if state.backdrop and state.backdrop.Parent then
            state.backdrop.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, p.GradA),
                ColorSequenceKeypoint.new(0.55, p.GradB),
                ColorSequenceKeypoint.new(1, p.GradC),
            })
        end
        if state.edgeGradient and state.edgeGradient.Parent then
            state.edgeGradient.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, p.Accent),
                ColorSequenceKeypoint.new(0.5, p.Border),
                ColorSequenceKeypoint.new(1, p.AccentHover),
            })
        end
        if state.edgeStroke and state.edgeStroke.Parent then
            state.edgeStroke.Transparency = p.IsLight and 0.35 or 0.45
        end
    end

    local POPUP_NAMES = {
        OptionsMenu = true,
        EffortPopup = true,
        SaveAsPopup = true,
        ThemeDropdownMenu = true,
        GradientColorPicker = true,
        ProviderDropdownMenu = true,
    }

    local CHROME_BUTTON_NAMES = {
        MinimizeButton = true,
        MaximizeButton = true,
        CloseButton = true,
    }

    local HEADER_ICON_NAMES = {
        BackButton = true,
        ForwardButton = true,
        MenuButton = true,
        SearchButton = true,
        FilesButton = true,
    }

    local SKIP_SURFACE_NAMES = {
        MainWindow = true,
        LeftPane = true,
        LeftPaneEdgeFill = true,
        RightPane = true,
        ProfileFooter = true,
        ThemeTransitionOverlay = true,
        StartupReveal = true,
        DividerLine = true,
        DividerHitbox = true,
        TabIndicator = true,
        BrandMark = true,
        ProgressFill = true,
        Knob = true,
    }

    local function disableOriginalStrokes(obj)
        for _, child in ipairs(obj:GetChildren()) do
            if child:IsA("UIStroke") and not child:GetAttribute("GlassShellManaged") and child.Enabled then
                state.disabledStrokes[child] = true
                child.Enabled = false
            end
        end
    end

    local function styleGuiObject(obj, palette)
        if not GlassShell.Active or not obj or not obj.Parent then return end
        if obj:GetAttribute("GlassShellManaged") then return end
        if not obj:IsA("GuiObject") then return end

        local name = obj.Name
        local p = palette or resolvePalette()

        if CHROME_BUTTON_NAMES[name] or HEADER_ICON_NAMES[name] then
            state.styledObjects[obj] = true
            local isChrome = CHROME_BUTTON_NAMES[name]
            local cornerInst = obj:FindFirstChildOfClass("UICorner")
            if cornerInst then
                if state.savedCorners[cornerInst] == nil then state.savedCorners[cornerInst] = cornerInst.CornerRadius end
                cornerInst.CornerRadius = UDim.new(0, RADIUS.sm)
            end
            local pill = obj:FindFirstChild("GlassChromePill")
            if not pill then
                pill = Instance.new("Frame")
                pill.Name = "GlassChromePill"
                pill.Size = UDim2.fromScale(1, 1)
                pill.BorderSizePixel = 0
                pill.Active = false
                pill.Selectable = false
                pill.ZIndex = math.max(1, obj.ZIndex - 1)
                pill:SetAttribute("GlassShellManaged", true)
                local pc = Instance.new("UICorner")
                pc.CornerRadius = UDim.new(0, RADIUS.sm)
                pc:SetAttribute("GlassShellManaged", true)
                pc.Parent = pill
                pill.Parent = obj
            end
            pill.BackgroundColor3 = p.Well
            pill.BackgroundTransparency = isChrome and 0.30 or 0.55
            addRim(pill, p.IsLight and 0.65 or (isChrome and 0.86 or 0.88), p)
            return
        end

        if SKIP_SURFACE_NAMES[name] then return end

        if POPUP_NAMES[name] then
            state.styledObjects[obj] = true
            disableOriginalStrokes(obj)
            obj.BackgroundTransparency = 0.12
            addRim(obj, p.IsLight and 0.55 or 0.78, p)
            return
        end

        local roles = ThemeEngine.ThemeRoleRegistry and ThemeEngine.ThemeRoleRegistry[obj]
        local role = roles and roles.BackgroundColor3
        local baseTrans = ThemeEngine.ThemeBaseTransparency and ThemeEngine.ThemeBaseTransparency[obj]
        if baseTrans == nil then baseTrans = obj.BackgroundTransparency end

        if not role or baseTrans >= 0.65 then return end

        local surfaceRole = (role == "Panel" or role == "PanelRaised" or role == "SegmentedBg" or role == "Background" or role == "Sidebar")
        if not surfaceRole then return end

        -- Keep small status dots, glyphs, or accent stripes untouched.
        if obj.AbsoluteSize.X > 0 and obj.AbsoluteSize.Y > 0 then
            if obj.AbsoluteSize.X < 24 or obj.AbsoluteSize.Y < 20 then return end
        end

        state.styledObjects[obj] = true
        if obj:IsA("Frame") or obj:IsA("ScrollingFrame") or obj:IsA("TextBox") or obj:IsA("TextButton") then
            local targetTrans = 0.34
            if name == "CodeHeader" or name == "CodeToolbar" or name == "CodeFooter" then
                targetTrans = 0.44
            elseif name == "SegmentedControl" or name == "SettingsTabs" then
                targetTrans = 0.36
            elseif name == "InputBar" or name == "CodePanel" then
                targetTrans = 0.30
            end
            obj.BackgroundTransparency = targetTrans
            if obj:FindFirstChildOfClass("UICorner") then
                disableOriginalStrokes(obj)
                addRim(obj, p.IsLight and 0.62 or 0.84, p)
            end
        end
    end

    local function applyShellVisuals(isInitial)
        local main = UIRefs.MainFrame
        if not main then return end
        local p = resolvePalette()

        main:SetAttribute("GlassShellBackdropActive", true)
        main.BackgroundColor3 = Color3.new(1, 1, 1)
        main.BackgroundTransparency = 0.1
        disableOriginalStrokes(main)

        local mainCorner = main:FindFirstChildOfClass("UICorner")
        if mainCorner then
            if state.savedCorners[mainCorner] == nil then state.savedCorners[mainCorner] = mainCorner.CornerRadius end
            mainCorner.CornerRadius = UDim.new(0, RADIUS.lg)
        end

        if not state.backdrop or not state.backdrop.Parent then
            local backdrop = Instance.new("UIGradient")
            backdrop.Name = "GlassShellBackdrop"
            backdrop.Rotation = 35
            backdrop:SetAttribute("GlassShellManaged", true)
            backdrop.Parent = main
            state.backdrop = backdrop
        end

        if not state.edgeStroke or not state.edgeStroke.Parent then
            local edge = Instance.new("UIStroke")
            edge.Name = "GlassShellEdgeStroke"
            edge.Color = Color3.new(1, 1, 1)
            edge.Thickness = 1
            edge.Transparency = 0.45
            edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            edge:SetAttribute("GlassShellManaged", true)

            local eg = Instance.new("UIGradient")
            eg.Name = "GlassShellEdgeGradient"
            eg.Rotation = 45
            eg:SetAttribute("GlassShellManaged", true)
            eg.Parent = edge

            edge.Parent = main
            state.edgeStroke = edge
            state.edgeGradient = eg
        end

        if not state.shadow or not state.shadow.Parent then
            pcall(function()
                local sh = Instance.new("UIShadow")
                sh.Name = "GlassShellShadow"
                sh.BlurRadius = UDim.new(0, 28)
                sh.Color = Color3.fromRGB(10, 3, 24)
                sh.Transparency = 0.5
                sh.Offset = UDim2.fromOffset(0, 8)
                sh.Parent = main
                state.shadow = sh
            end)
        end

        if not state.rootScale or not state.rootScale.Parent then
            local sc = Instance.new("UIScale")
            sc.Name = "GlassShellRootScale"
            sc.Scale = 1
            sc.Parent = main
            state.rootScale = sc
        end

        if UIRefs.BrandMark then
            local glyph = UIRefs.BrandMark:FindFirstChild("Dr4gonikGlyph")
            state.brandDiamond = glyph and glyph:FindFirstChild("GlyphDiamond") or nil
        end

        paintShellGradients(p)

        if UIRefs.LeftPane then
            UIRefs.LeftPane.BackgroundTransparency = 0.38
            local lc = UIRefs.LeftPane:FindFirstChildOfClass("UICorner")
            if lc then
                if state.savedCorners[lc] == nil then state.savedCorners[lc] = lc.CornerRadius end
                lc.CornerRadius = UDim.new(0, 14)
            end
            addRim(UIRefs.LeftPane, p.IsLight and 0.55 or 0.84, p)
            local edgeFill = UIRefs.LeftPane:FindFirstChild("LeftPaneEdgeFill")
            if edgeFill then edgeFill.Visible = false end
        end

        if UIRefs.RightPane then
            UIRefs.RightPane.BackgroundTransparency = 1
        end
        if UIRefs.Footer then
            UIRefs.Footer.BackgroundTransparency = 1
        end
        if UIRefs.DividerLine then
            UIRefs.DividerLine.BackgroundTransparency = 0.65
        end

        UIRefs.MINIMIZED_HEIGHT = 64
        if UIRefs.SetSidebarWidth and UIRefs.GetSidebarWidth then
            UIRefs.SetSidebarWidth(UIRefs.GetSidebarWidth())
        end

        for _, desc in ipairs(main:GetDescendants()) do
            styleGuiObject(desc, p)
        end

        if not state.descendantConn then
            state.descendantConn = main.DescendantAdded:Connect(function(inst)
                if not GlassShell.Active then return end
                task.defer(function()
                    if GlassShell.Active and inst and inst.Parent then
                        styleGuiObject(inst)
                    end
                end)
            end)
        end

        if not state.sizeConn and UIRefs.ScreenGui then
            state.sizeConn = UIRefs.ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateResponsiveScale)
        end

        if not state.keyConn then
            state.keyConn = UserInputService.InputBegan:Connect(function(input, gp)
                if not GlassShell.Active or gp then return end
                if UserInputService:GetFocusedTextBox() then return end
                if input.KeyCode == Enum.KeyCode.RightShift and UIRefs.WindowState then
                    local nextState = UIRefs.WindowState.state == "minimized" and "normal" or "minimized"
                    UIRefs.WindowState.setState(nextState)
                end
            end)
        end

        updateResponsiveScale()
        if not reduced() then
            state.openScale = isInitial and 0.9 or 0.94
            applyScale()
            local opener = Instance.new("NumberValue")
            opener.Value = state.openScale
            opener:GetPropertyChangedSignal("Value"):Connect(function()
                state.openScale = opener.Value
                applyScale()
            end)
            local tw = TweenService:Create(opener, TWEEN_SPRING, { Value = 1 })
            tw.Completed:Connect(function() opener:Destroy() end)
            tw:Play()
        else
            state.openScale = 1
            applyScale()
        end

        startAmbient()
    end

    local function removeShellVisuals()
        stopAmbient()

        if state.descendantConn then state.descendantConn:Disconnect(); state.descendantConn = nil end
        if state.sizeConn then state.sizeConn:Disconnect(); state.sizeConn = nil end
        if state.keyConn then state.keyConn:Disconnect(); state.keyConn = nil end
        if state.dragConn then state.dragConn:Disconnect(); state.dragConn = nil end
        state.dragActive = false
        state.dragLift = 0

        local main = UIRefs.MainFrame
        if main then
            main:SetAttribute("GlassShellBackdropActive", nil)
            main.BackgroundColor3 = Theme.Background
            main.BackgroundTransparency = 0
            for _, desc in ipairs(main:GetDescendants()) do
                if (desc.Name == "GlassShellRim" or desc.Name == "GlassChromePill") and desc:GetAttribute("GlassShellManaged") then
                    desc:Destroy()
                end
            end
            local mainRim = main:FindFirstChild("GlassShellRim")
            if mainRim then mainRim:Destroy() end
        end

        if state.backdrop then state.backdrop:Destroy(); state.backdrop = nil end
        if state.edgeStroke then state.edgeStroke:Destroy(); state.edgeStroke = nil end
        state.edgeGradient = nil
        if state.shadow then state.shadow:Destroy(); state.shadow = nil end
        if state.rootScale then state.rootScale:Destroy(); state.rootScale = nil end

        for cornerInst, radius in pairs(state.savedCorners) do
            if cornerInst and cornerInst.Parent then
                cornerInst.CornerRadius = radius
            end
        end
        table.clear(state.savedCorners)

        for strokeInst in pairs(state.disabledStrokes) do
            if strokeInst and strokeInst.Parent then
                strokeInst.Enabled = true
            end
        end
        table.clear(state.disabledStrokes)

        for obj in pairs(state.styledObjects) do
            if obj and obj.Parent then
                local baseTrans = ThemeEngine.ThemeBaseTransparency and ThemeEngine.ThemeBaseTransparency[obj]
                if baseTrans ~= nil then
                    obj.BackgroundTransparency = baseTrans
                end
                local roles = ThemeEngine.ThemeRoleRegistry and ThemeEngine.ThemeRoleRegistry[obj]
                if roles and roles.BackgroundColor3 and Theme[roles.BackgroundColor3] then
                    obj.BackgroundColor3 = Theme[roles.BackgroundColor3]
                elseif CHROME_BUTTON_NAMES[obj.Name] then
                    obj.BackgroundColor3 = obj.Name == "CloseButton" and Theme.Danger or Theme.Hover
                elseif HEADER_ICON_NAMES[obj.Name] then
                    obj.BackgroundColor3 = Theme.Hover
                end
            end
        end
        table.clear(state.styledObjects)

        if UIRefs.LeftPane then
            UIRefs.LeftPane.BackgroundTransparency = 0
            UIRefs.LeftPane.BackgroundColor3 = Theme.Sidebar
            local edgeFill = UIRefs.LeftPane:FindFirstChild("LeftPaneEdgeFill")
            if edgeFill then edgeFill.Visible = true end
        end
        if UIRefs.RightPane then
            UIRefs.RightPane.BackgroundTransparency = 0
            UIRefs.RightPane.BackgroundColor3 = Theme.RightBg
        end
        if UIRefs.Footer then
            UIRefs.Footer.BackgroundTransparency = 0
            UIRefs.Footer.BackgroundColor3 = Theme.Sidebar
        end
        if UIRefs.DividerLine then
            UIRefs.DividerLine.BackgroundTransparency = 0
        end

        UIRefs.MINIMIZED_HEIGHT = 60
        if UIRefs.SetSidebarWidth and UIRefs.GetSidebarWidth then
            UIRefs.SetSidebarWidth(UIRefs.GetSidebarWidth())
        end
    end

    local function syncCustomPalette(applyThemeEngine)
        if not GlassShell.Active then return end
        local choice = activePaletteName()
        if choice ~= "Auto" and PALETTES[choice] then
            if applyThemeEngine then
                ThemeEngine.applyCustomPalette(toThemeTable(PALETTES[choice]), "Glass " .. choice)
            end
        elseif applyThemeEngine and RuntimeDiagnostics.CustomPaletteActive then
            ThemeEngine.restorePresetTheme()
        end
        local p = resolvePalette()
        paintShellGradients(p)
        if UIRefs.LeftPane then
            addRim(UIRefs.LeftPane, p.IsLight and 0.55 or 0.84, p)
        end
        for obj in pairs(state.styledObjects) do
            if obj and obj.Parent then
                if CHROME_BUTTON_NAMES[obj.Name] or HEADER_ICON_NAMES[obj.Name] then
                    local pill = obj:FindFirstChild("GlassChromePill")
                    if pill then
                        pill.BackgroundColor3 = p.Well
                        addRim(pill, p.IsLight and 0.65 or 0.86, p)
                    end
                end
                local rim = obj:FindFirstChild("GlassShellRim")
                if rim and rim:IsA("UIStroke") then
                    rim.Color = p.IsLight and p.Border or Color3.new(1, 1, 1)
                end
            end
        end
    end

    function GlassShell.SetEnabled(enabled, silent)
        enabled = enabled == true
        AI.ExperimentalGlassShell = enabled
        if enabled == GlassShell.Active then
            if enabled then syncCustomPalette(false) end
            return
        end
        GlassShell.Active = enabled
        if enabled then
            if activePaletteName() ~= "Auto" and PALETTES[activePaletteName()] then
                ThemeEngine.applyCustomPalette(toThemeTable(PALETTES[activePaletteName()]), "Glass " .. activePaletteName())
            end
            applyShellVisuals(silent == true)
            if not silent then
                GlassShell.Notify("Glass Shell UI enabled (Experimental)")
            end
        else
            removeShellVisuals()
            if RuntimeDiagnostics.CustomPaletteActive then
                ThemeEngine.restorePresetTheme()
            end
            if not silent then
                GlassShell.Notify("Glass Shell UI disabled")
            end
        end
    end

    function GlassShell.SetPalette(name, silent)
        if name ~= "Auto" and not PALETTES[name] then name = "Auto" end
        AI.GlassShellPalette = name
        if GlassShell.Active then
            syncCustomPalette(true)
            if not silent then
                GlassShell.Notify("Glass palette: " .. name)
            end
        end
    end

    function GlassShell.OnWindowStateChanged(newState)
        if not GlassShell.Active then return end
        if newState == "minimized" then
            stopAmbient()
        else
            startAmbient()
        end
        if UIRefs.SetSidebarWidth and UIRefs.GetSidebarWidth then
            UIRefs.SetSidebarWidth(UIRefs.GetSidebarWidth())
        end
        updateResponsiveScale()
    end

    local function stepDragLoop(dt)
        dt = math.min(dt, 1 / 20)
        local main = UIRefs.MainFrame
        if not main or not GlassShell.Active then
            if state.dragConn then state.dragConn:Disconnect(); state.dragConn = nil end
            return
        end

        local target = RuntimeDiagnostics.DragTargetPos
        local follow = 1 - math.exp(-dt * (state.dragActive and 26 or 14))
        local px, py = state.curX, state.curY
        state.curX = state.curX + (target.X.Offset - state.curX) * follow
        state.curY = state.curY + (target.Y.Offset - state.curY) * follow
        if state.dragActive then
            local blend = 1 - math.exp(-dt * 18)
            state.vx = state.vx + ((state.curX - px) / dt - state.vx) * blend
            state.vy = state.vy + ((state.curY - py) / dt - state.vy) * blend
        end
        state.dragLift = state.dragLift + ((state.dragActive and 1 or 0) - state.dragLift) * (1 - math.exp(-dt * 16))
        main.Position = UDim2.new(target.X.Scale, math.floor(state.curX + 0.5), target.Y.Scale, math.floor(state.curY + 0.5))
        applyScale()

        if not state.dragActive
            and math.abs(target.X.Offset - state.curX) < 0.5
            and math.abs(target.Y.Offset - state.curY) < 0.5
            and state.dragLift < 0.01 then
            state.curX, state.curY, state.dragLift = target.X.Offset, target.Y.Offset, 0
            main.Position = target
            applyScale()
            if state.dragConn then state.dragConn:Disconnect(); state.dragConn = nil end
        end
    end

    function GlassShell.IsDragActive()
        return GlassShell.Active and not reduced() and (state.dragActive or state.dragConn ~= nil)
    end

    function GlassShell.OnDragBegin()
        if not GlassShell.Active or not UIRefs.MainFrame then return end
        state.dragActive = false
        state.vx = 0
        state.vy = 0
    end

    function GlassShell.OnDragMove()
        if not GlassShell.Active or not UIRefs.MainFrame or state.dragActive then return end
        local pos = UIRefs.MainFrame.Position
        state.dragActive = true
        state.curX = pos.X.Offset
        state.curY = pos.Y.Offset
        state.vx = 0
        state.vy = 0
        if state.shadow then
            motion(state.shadow, "lift", TWEEN_SMOOTH, {
                Offset = UDim2.fromOffset(0, 18),
                Transparency = 0.38,
            })
        end
        if not reduced() and not state.dragConn then
            state.dragConn = RunService.RenderStepped:Connect(stepDragLoop)
        end
    end

    function GlassShell.OnDragEnd()
        if not GlassShell.Active or not UIRefs.MainFrame or not state.dragActive then return false end
        state.dragActive = false
        if state.shadow then
            motion(state.shadow, "lift", TWEEN_SMOOTH, {
                Offset = UDim2.fromOffset(0, 8),
                Transparency = 0.5,
            })
        end
        if reduced() then
            UIRefs.MainFrame.Position = RuntimeDiagnostics.DragTargetPos
            state.dragLift = 0
            applyScale()
            return true
        end
        local vp = viewportSize()
        local frameSize = UIRefs.MainFrame.AbsoluteSize
        local cur = RuntimeDiagnostics.DragTargetPos
        local startAbs = RuntimeDiagnostics.DragStartAbsolute
        local startPos = RuntimeDiagnostics.DragStartPosition
        local rawX = cur.X.Offset + state.vx * 0.07
        local rawY = cur.Y.Offset + state.vy * 0.07
        local deltaX = rawX - startPos.X.Offset
        local deltaY = rawY - startPos.Y.Offset
        local clampedAbsX = math.clamp(startAbs.X + deltaX, 0, math.max(0, vp.X - frameSize.X))
        local clampedAbsY = math.clamp(startAbs.Y + deltaY, 0, math.max(0, vp.Y - frameSize.Y))
        RuntimeDiagnostics.DragTargetPos = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + (clampedAbsX - startAbs.X),
            startPos.Y.Scale, startPos.Y.Offset + (clampedAbsY - startAbs.Y)
        )
        return true
    end

    ThemeEngine.onThemeChanged(function(_, isCustom)
        if not GlassShell.Active then return end
        if not isCustom then
            paintShellGradients(resolvePalette())
        end
    end)
end
