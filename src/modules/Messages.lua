--============================================================
--// UPGRADED CHAT BUBBLES, TIMESTAMPS, FILTERS & HISTORY
--============================================================
local function currentTimestamp()
    local ok, ts = pcall(os.date, "%H:%M")
    return (ok and type(ts) == "string") and ts or ""
end

local function rowMatchesFilter(row)
    local cat = row:GetAttribute("MessageCategory") or "chat"
    local mode = AI.ChatFilterMode or "All"
    if mode == "Chat" and cat ~= "chat" then return false end
    if mode == "Tools" and cat ~= "tool" then return false end
    if mode == "Errors" and cat ~= "error" then return false end
    if cat == "tool" and AI.ChatShowTools == false and mode == "All" then return false end

    local q = UIRefs.ChatSearchBox and (UIRefs.ChatSearchBox.Text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
    if q ~= "" then
        local txt = tostring(row:GetAttribute("SearchText") or "")
        if not txt:find(q, 1, true) then return false end
    end
    return true
end

function UIRefs.ApplyChatFilters()
    for mode, btn in pairs(UIRefs.ChatFilterButtons or {}) do
        local active = (AI.ChatFilterMode or "All") == mode
        btn.BackgroundTransparency = active and 0 or 1
        btn.TextColor3 = active and Theme.PrimaryText or Theme.MutedText
        btn.Font = active and Theme.FontBold or Theme.FontMedium
    end
    if not UIRefs.ChatDisplay then return end
    for _, child in ipairs(UIRefs.ChatDisplay:GetChildren()) do
        if child:IsA("GuiObject") and child.Name == "MessageRow" then
            child.Visible = rowMatchesFilter(child)
        end
    end
end

for mode, btn in pairs(UIRefs.ChatFilterButtons or {}) do
    btn.Activated:Connect(function()
        AI.ChatFilterMode = mode
        UIRefs.ApplyChatFilters()
        saveSettings()
    end)
end
if UIRefs.ChatSearchBox then
    UIRefs.ChatSearchBox:GetPropertyChangedSignal("Text"):Connect(UIRefs.ApplyChatFilters)
end
if UIRefs.ChatMuteBtn then
    UIRefs.ChatMuteBtn.Activated:Connect(function()
        AI.ChatMuteNotifications = not (AI.ChatMuteNotifications == true)
        for _, child in ipairs(UIRefs.ChatMuteBtn:GetChildren()) do
            if child.Name:match("^Icon_") then child:Destroy() end
        end
        ThemeEngine.Icons.build(AI.ChatMuteNotifications and "mute" or "bell", UIRefs.ChatMuteBtn, {
            size = 14, colorRole = AI.ChatMuteNotifications and "Danger" or "MutedText", zIndex = 9,
        })
        saveSettings()
        if not AI.ChatMuteNotifications then
            ThemeEngine.Notify("Chat notifications unmuted", "info", 1.8)
        end
    end)
end

local function makeTagPill(parent, text, bgRole, textRole, order)
    local pill = create("TextLabel", {
        Size = UDim2.fromOffset(0, 18),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Theme[bgRole or "AccentSoft"],
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Theme[textRole or "Accent"],
        Font = Theme.FontBold,
        TextSize = 9,
        LayoutOrder = order or 1,
        ZIndex = 5,
    }, parent)
    corner(pill, 5)
    padding(pill, 6, 6, 0, 0)
    return pill
end

local function makeTimestampLabel(parent, tsText, order)
    local lbl = create("TextLabel", {
        Name = "TimestampLabel",
        Size = UDim2.fromOffset(0, 18),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = tsText or "",
        TextColor3 = Theme.QuietText,
        Font = Theme.FontCode,
        TextSize = 10,
        Visible = AI.ChatShowTimestamps ~= false and tsText ~= nil and tsText ~= "",
        LayoutOrder = order or 10,
        ZIndex = 5,
    }, parent)
    return lbl
end

local function animateMessageEntrance(row, card, shouldAnimate)
    if not shouldAnimate or ThemeEngine.isReducedMotion() then return end
    if card:IsA("CanvasGroup") then
        card.GroupTransparency = 1
        tween(card, { GroupTransparency = 0 }, 0.18, Enum.EasingStyle.Quart)
    end
    local scale = create("UIScale", { Scale = 0.97 }, card)
    tween(scale, { Scale = 1 }, 0.20, Enum.EasingStyle.Quart)
end

-- Slim accent "spine" on the sender's side of a bubble: right edge for the user, left edge for the assistant.
-- Lives on the row (not inside the bubble) so the bubble's UIListLayout never owns it.
local function makeSenderSpine(row, side, shouldAnimate)
    local isRight = side == "right"
    local spine = create("Frame", {
        Name = "SenderSpine",
        AnchorPoint = Vector2.new(isRight and 1 or 0, 0),
        Position = UDim2.new(isRight and 1 or 0, isRight and -8 or 8, 0, 14),
        Size = UDim2.new(0, 3, 1, -28),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.3,
        BorderSizePixel = 0,
        Active = false,
        ZIndex = 6,
    }, row)
    corner(spine, 2)
    ThemeEngine.registerRole(spine, "BackgroundColor3", "Accent")
    pcall(function() spine.Interactable = false end)
    if shouldAnimate and not ThemeEngine.isReducedMotion() then
        spine.BackgroundTransparency = 1
        tween(spine, { BackgroundTransparency = 0.3 }, 0.3, Enum.EasingStyle.Quart)
    end
    return spine
end

-- Adaptive bubble sizing: bubbles hug their text up to a share of the chat width, and re-fit when the window resizes.
local bubbleFitRegistry = setmetatable({}, { __mode = "k" })
local bubbleFitConnected = false

local function chatRowWidth()
    local cd = UIRefs.ChatDisplay
    local scale = (UIRefs.RootScale and UIRefs.RootScale.Scale) or 1
    local w = cd and cd.AbsoluteSize.X or 0
    if w < 120 then return 480 end
    return math.max(180, math.floor((w - cd.ScrollBarThickness) / math.max(scale, 0.05)) - 10)
end

local function registerBubbleFit(inst, fn)
    bubbleFitRegistry[inst] = fn
    fn(chatRowWidth())
    if bubbleFitConnected or not UIRefs.ChatDisplay then return end
    bubbleFitConnected = true
    UIRefs.ChatDisplay:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        local w = chatRowWidth()
        for obj, refit in pairs(bubbleFitRegistry) do
            if obj.Parent then
                refit(w)
            else
                bubbleFitRegistry[obj] = nil
            end
        end
    end)
end

-- Widest unwrapped line of the text at the given size, or nil if it cannot be measured.
local function measureNaturalWidth(text, size)
    local ok, bounds = pcall(function()
        return game:GetService("TextService"):GetTextSize(text, size, Theme.Font, Vector2.new(10000, 10000))
    end)
    return ok and bounds and bounds.X or nil
end

local function addMessageBubble(text, role, saveToHistory, reasoning, modelName, toolKind, toolSuccess, targetConversationOverride, timestampOverride)
    role = role or "user"
    text = tostring(text or "")
    local ts = timestampOverride or currentTimestamp()
    messageOrder = messageOrder + 1
    local targetConversation = targetConversationOverride or currentConversation()

    if targetConversationOverride and targetConversationOverride.id ~= selectedConversationId then
        if saveToHistory ~= false then
            table.insert(targetConversationOverride.history, {
                role = role, text = text, reasoning = reasoning, model = modelName,
                toolKind = toolKind, toolSuccess = toolSuccess, timestamp = ts,
            })
            pcall(function()
                if AI.SaveHistory and type(writefile) == "function" then
                    writefile(UIRefs.CONVOS_FILE, UIRefs.HttpService:JSONEncode(conversations))
                end
            end)
        end
        return nil
    end

    local row = create("Frame", {
        Name = "MessageRow",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = messageOrder,
        ZIndex = 2,
    }, UIRefs.ChatDisplay)
    row:SetAttribute("SearchText", (text .. " " .. tostring(modelName or "") .. " " .. tostring(toolKind or "")):lower())

    if role == "tool" then
        row:SetAttribute("MessageCategory", "tool")
        local panel = create("CanvasGroup", {
            Name = "ToolResultPanel",
            Size = UDim2.new(0.96, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            ZIndex = 3,
        }, row)
        corner(panel, 11)
        ThemeEngine.registerSurface(panel, "card", { withRimGradient = false })
        if toolSuccess == false then
            local st = panel:FindFirstChild("SurfaceStroke")
            if st then st.Color = Theme.Danger; st.Transparency = 0.2 end
        end
        create("UIListLayout", { Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder }, panel)

        local header = create("TextButton", {
            Name = "ToolResultHeader",
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = Theme.PanelRaised,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = 1,
            ZIndex = 4,
        }, panel)
        ThemeEngine.registerSurface(header, "well", { withRimGradient = false, withRim = false })
        ThemeEngine.makeSelectable(header, true)

        local chevronHost = create("Frame", {
            Position = UDim2.new(0, 10, 0.5, -7),
            Size = UDim2.fromOffset(14, 14),
            BackgroundTransparency = 1,
            ZIndex = 5,
        }, header)
        local chevronIcon = ThemeEngine.Icons.build("chevronRight", chevronHost, { size = 12, colorRole = "MutedText", zIndex = 5 })

        local lineCount = 1
        for _ in text:gmatch("\n") do lineCount = lineCount + 1 end
        local kindLabel = string.upper(tostring(toolKind or "TOOL"))
        local statusLabel = toolSuccess == false and "FAILED" or "COMPLETE"

        local metaRow = create("Frame", {
            Position = UDim2.new(0, 30, 0, 0),
            Size = UDim2.new(1, -138, 1, 0),
            BackgroundTransparency = 1,
            ZIndex = 5,
        }, header)
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, metaRow)
        makeTagPill(metaRow, kindLabel, "AccentSoft", toolSuccess == false and "Danger" or "Accent", 1)
        create("TextLabel", {
            Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Text = statusLabel,
            TextColor3 = toolSuccess == false and Theme.Danger or Theme.PrimaryText,
            Font = Theme.FontBold, TextSize = 11, LayoutOrder = 2, ZIndex = 5,
        }, metaRow)
        makeTimestampLabel(metaRow, ts, 3)

        local detailLabel = create("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -12, 0, 0),
            Size = UDim2.fromOffset(96, 36),
            BackgroundTransparency = 1,
            Text = tostring(lineCount) .. (lineCount == 1 and " ln · Show" or " lns · Show"),
            TextColor3 = Theme.QuietText,
            Font = Theme.FontCode,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 5,
        }, header)

        local body = create("Frame", {
            Name = "ToolResultBody",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Visible = false,
            LayoutOrder = 2,
            ZIndex = 4,
        }, panel)
        create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, body)
        padding(body, 12, 12, 10, 10)
        renderMarkdown(text, body, 1)

        header.Activated:Connect(function()
            body.Visible = not body.Visible
            chevronIcon:Destroy()
            chevronIcon = ThemeEngine.Icons.build(body.Visible and "chevronDown" or "chevronRight", chevronHost, {
                size = 12, colorRole = "MutedText", zIndex = 5,
            })
            detailLabel.Text = tostring(lineCount) .. (lineCount == 1 and " ln" or " lns") .. (body.Visible and " · Hide" or " · Show")
            tween(header, { BackgroundColor3 = body.Visible and Theme.Selected or Theme.PanelRaised }, 0.12)
            scrollChatToBottom()
        end)

        if saveToHistory ~= false and targetConversation then
            table.insert(targetConversation.history, {
                role = "tool", text = text, toolKind = toolKind, toolSuccess = toolSuccess, timestamp = ts,
            })
            pcall(function()
                if AI.SaveHistory and type(writefile) == "function" then
                    writefile(UIRefs.CONVOS_FILE, UIRefs.HttpService:JSONEncode(conversations))
                end
            end)
        end
        animateMessageEntrance(row, panel, saveToHistory ~= false)

    elseif role == "error" then
        row:SetAttribute("MessageCategory", "error")
        local panel = create("CanvasGroup", {
            Name = "ErrorPanel",
            Size = UDim2.new(0.96, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            ZIndex = 3,
        }, row)
        corner(panel, 11)
        local st = ThemeEngine.registerSurface(panel, "card", { withRimGradient = false })
        if st then st.Color = Theme.Danger; st.Transparency = 0.15 end
        create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, panel)

        local errHeader = create("Frame", {
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundColor3 = Theme.PanelRaised,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 4,
        }, panel)
        ThemeEngine.registerSurface(errHeader, "well", { withRimGradient = false, withRim = false })
        padding(errHeader, 12, 12, 0, 0)
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 7),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, errHeader)
        local warnIc = ThemeEngine.Icons.build("warning", errHeader, { size = 14, colorRole = "Danger", zIndex = 5, centered = false })
        warnIc.LayoutOrder = 1
        makeTagPill(errHeader, "SYSTEM · ERROR", "SegmentedBg", "Danger", 2)
        makeTimestampLabel(errHeader, ts, 3)

        local content = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 2,
            ZIndex = 4,
        }, panel)
        create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, content)
        padding(content, 12, 12, 4, 10)
        renderMarkdown(text, content, 1)
        animateMessageEntrance(row, panel, true)

    elseif role == "user" then
        row:SetAttribute("MessageCategory", "chat")
        local bubble = create("CanvasGroup", {
            Name = "Bubble",
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.new(0, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundColor3 = Theme.AccentSoft,
            BorderSizePixel = 0,
            ZIndex = 3,
        }, row)
        corner(bubble, 18)
        ThemeEngine.registerSurface(bubble, "bubbleUser", { withRimGradient = true })
        padding(bubble, 18, 20, 12, 13)
        create("UIListLayout", {
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
        }, bubble)
        create("UISizeConstraint", { MinSize = Vector2.new(96, 0) }, bubble)
        makeSenderSpine(row, "right", saveToHistory ~= false)

        local meta = create("Frame", {
            Size = UDim2.new(0, 0, 0, 16),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            ZIndex = 4,
        }, bubble)
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, meta)
        makeTimestampLabel(meta, ts, 1)
        makeTagPill(meta, "YOU", "PanelRaised", "Accent", 2)

        local userText = create("TextLabel", {
            Name = "MessageText",
            Size = UDim2.new(0, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Theme.PrimaryText,
            Font = Theme.Font,
            TextSize = 14,
            LineHeight = 1.14,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            LayoutOrder = 2,
            ZIndex = 4,
        }, bubble)
        local userTextLimit = create("UISizeConstraint", { MaxSize = Vector2.new(360, math.huge) }, userText)
        registerBubbleFit(bubble, function(rowW)
            -- 80% of the row, minus the bubble's horizontal padding (18 + 20)
            userTextLimit.MaxSize = Vector2.new(math.max(120, math.floor(rowW * 0.8) - 38), math.huge)
        end)
        animateMessageEntrance(row, bubble, saveToHistory ~= false)
    else
        row:SetAttribute("MessageCategory", "chat")
        -- Short, plain replies get a bubble that fits their text; code, tables, headings and long answers use the wide layout.
        local hasReasoning = reasoning ~= nil and reasoning ~= ""
        local isPlainReply = not hasReasoning and #text <= 600
            and not text:find("```", 1, true)
            and not text:find("^%s*[|#]") and not text:find("\n%s*[|#]")
        local naturalWidth = isPlainReply and measureNaturalWidth(text, 13) or nil
        local wrapper = create("CanvasGroup", {
            Name = "Bubble",
            Size = naturalWidth and UDim2.fromOffset(300, 0) or UDim2.new(0.96, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            ZIndex = 3,
        }, row)
        corner(wrapper, 18)
        ThemeEngine.registerSurface(wrapper, "bubbleBot", { withRimGradient = true })
        if naturalWidth then
            registerBubbleFit(wrapper, function(rowW)
                -- text + horizontal padding (20 + 18) + slack, never narrower than the header needs, never wider than 96% of the row
                local want = math.max(264, math.ceil(naturalWidth) + 46)
                wrapper.Size = UDim2.fromOffset(math.min(want, math.floor(rowW * 0.96)), 0)
            end)
        end
        padding(wrapper, 20, 18, 12, 14)
        create("UIListLayout", { Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }, wrapper)
        makeSenderSpine(row, "left", saveToHistory ~= false)

        local model = modelName or AI.Model or "assistant"
        local headerRow = create("Frame", {
            Size = UDim2.new(1, 0, 0, 24),
            BackgroundTransparency = 1,
            LayoutOrder = 0,
            ZIndex = 4,
        }, wrapper)
        local headerRule = create("Frame", {
            Name = "HeaderRule",
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = Theme.Border,
            BackgroundTransparency = 0.82,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 4,
        }, wrapper)
        ThemeEngine.registerRole(headerRule, "BackgroundColor3", "Border")
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 7),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, headerRow)

        local badge = create("Frame", {
            Size = UDim2.fromOffset(20, 20),
            BackgroundColor3 = Theme.AccentSoft,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            ZIndex = 5,
        }, headerRow)
        corner(badge, 6)
        ThemeEngine.Icons.build("hub", badge, { size = 13, colorRole = "Accent", zIndex = 6 })

        makeTagPill(headerRow, "AERO", "AccentSoft", "Accent", 2)

        local modelLbl = create("TextLabel", {
            Size = UDim2.new(0, 60, 0, 18),
            BackgroundTransparency = 1,
            Text = model,
            TextColor3 = Theme.MutedText,
            Font = Theme.FontCode,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            LayoutOrder = 3,
            ZIndex = 5,
        }, headerRow)
        create("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, modelLbl)

        makeTimestampLabel(headerRow, ts, 4)

        local copyMsgBtn = ThemeEngine.createIconButton(headerRow, {
            name = "CopyMessageBtn", icon = "copy", size = 24, iconSize = 12, order = 5, zIndex = 5,
        })
        copyMsgBtn.Activated:Connect(function()
            local ok = false
            if type(setclipboard) == "function" then ok = pcall(setclipboard, text) end
            for _, ch in ipairs(copyMsgBtn:GetChildren()) do
                if ch.Name:match("^Icon_") then ch:Destroy() end
            end
            ThemeEngine.Icons.build(ok and "check" or "warning", copyMsgBtn, {
                size = 12, colorRole = ok and "Success" or "Warning", zIndex = 6,
            })
            task.delay(1.3, function()
                if not copyMsgBtn.Parent then return end
                for _, ch in ipairs(copyMsgBtn:GetChildren()) do
                    if ch.Name:match("^Icon_") then ch:Destroy() end
                end
                ThemeEngine.Icons.build("copy", copyMsgBtn, { size = 12, colorRole = "MutedText", zIndex = 6 })
            end)
        end)

        if reasoning and reasoning ~= "" then
            createReasoningBlock(wrapper, reasoning, true, 2)
        end

        local msgContainer = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 3,
            ZIndex = 4,
        }, wrapper)
        create("UIListLayout", { Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }, msgContainer)
        renderMarkdown(text, msgContainer, 1)

        -- Footer chips: only for longer replies or replies with code, so short answers stay clean.
        local wordCount = 0
        for _ in text:gmatch("%S+") do wordCount = wordCount + 1 end
        local fenceCount = 0
        for _ in text:gmatch("```") do fenceCount = fenceCount + 1 end
        local snippetCount = math.floor(fenceCount / 2)
        if wordCount >= 30 or snippetCount > 0 then
            local footer = create("Frame", {
                Name = "BubbleFooter",
                Size = UDim2.new(1, 0, 0, 18),
                BackgroundTransparency = 1,
                LayoutOrder = 4,
                ZIndex = 4,
            }, wrapper)
            create("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 6),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }, footer)
            if snippetCount > 0 then
                makeTagPill(footer, snippetCount .. (snippetCount == 1 and " SNIPPET" or " SNIPPETS"), "AccentSoft", "Accent", 1)
            end
            makeTagPill(footer, wordCount .. " WORDS", "SegmentedBg", "MutedText", 2)
            makeTagPill(footer, "~" .. math.ceil(#text / 4) .. " TOK", "SegmentedBg", "MutedText", 3)
        end
        animateMessageEntrance(row, wrapper, saveToHistory ~= false)
    end

    if saveToHistory ~= false and role ~= "tool" and role ~= "error" then
        local conversation = targetConversation or currentConversation()
        if conversation then
            if role == "user" and (not conversation.title or conversation.title == "New conversation") then
                local firstLine = text:match("([^\r\n]+)") or text
                firstLine = firstLine:gsub("^%s+", ""):gsub("%s+$", "")
                if #firstLine > 30 then firstLine = firstLine:sub(1, 29) .. "…" end
                conversation.title = firstLine ~= "" and firstLine or "New conversation"
                if UIRefs.ChatTitle and selectedConversationId == conversation.id then UIRefs.ChatTitle.Text = conversation.title end
                local rowButton = conversationRows[conversation.id]
                local selectButton = rowButton and rowButton:FindFirstChild("SelectConversationButton")
                local titleLabel = selectButton and selectButton:FindFirstChild("ConversationTitle")
                if titleLabel then titleLabel.Text = conversation.title end
            end
            table.insert(conversation.history, {
                role = role, text = text, reasoning = reasoning, model = modelName, timestamp = ts,
            })
            pcall(function()
                if AI.SaveHistory and type(writefile) == "function" then
                    writefile(UIRefs.CONVOS_FILE, UIRefs.HttpService:JSONEncode(conversations))
                end
            end)
        end
    end

    row.Visible = rowMatchesFilter(row)
    chatHasContent = true
    if UIRefs.EmptyChatLabel then UIRefs.EmptyChatLabel.Visible = false end
    scrollChatToBottom(role == "user")
    return row
end

local function addThinkingIndicator()
    messageOrder = messageOrder + 1
    local reduced = ThemeEngine.isReducedMotion()
    local startedAt = os.clock()
    local row = create("Frame", {
        Name = "MessageRow",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = messageOrder,
        ZIndex = 2,
    }, UIRefs.ChatDisplay)
    row:SetAttribute("MessageCategory", "chat")

    local wrapper = create("Frame", {
        Name = "ThinkingBubble",
        Size = UDim2.fromOffset(300, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, row)
    corner(wrapper, 18)
    ThemeEngine.registerSurface(wrapper, "bubbleBot", { withRimGradient = false })
    padding(wrapper, 20, 18, 12, 14)
    create("UIListLayout", { Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }, wrapper)
    makeSenderSpine(row, "left", false)
    registerBubbleFit(wrapper, function(rowW)
        wrapper.Size = UDim2.fromOffset(math.min(300, math.floor(rowW * 0.96)), 0)
    end)

    -- Header: badge + model + live elapsed timer
    local headerRow = create("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = 1, ZIndex = 4 }, wrapper)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, headerRow)
    local badge = create("Frame", { Size = UDim2.fromOffset(20, 20), BackgroundColor3 = Theme.AccentSoft, BorderSizePixel = 0, LayoutOrder = 1, ZIndex = 5 }, headerRow)
    corner(badge, 6)
    ThemeEngine.Icons.build("hub", badge, { size = 13, colorRole = "Accent", zIndex = 6 })
    local modelLbl = create("TextLabel", {
        Size = UDim2.new(0, 60, 0, 18), BackgroundTransparency = 1,
        Text = "AERO · " .. (AI.Model or "…"), TextColor3 = Theme.MutedText,
        Font = Theme.FontCode, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 2, ZIndex = 5,
    }, headerRow)
    create("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, modelLbl)
    local timerLbl = create("TextLabel", {
        Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
        Text = "0.0s", TextColor3 = Theme.QuietText, Font = Theme.FontCode, TextSize = 10,
        LayoutOrder = 3, ZIndex = 5,
    }, headerRow)

    -- Status row: bouncing dots + rotating status text
    local statusRow = create("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, LayoutOrder = 2, ZIndex = 4 }, wrapper)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 9),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, statusRow)
    local dotsHolder = create("Frame", { Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, LayoutOrder = 1, ZIndex = 5 }, statusRow)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, dotsHolder)
    local dots = {}
    for i = 1, 3 do
        -- Each dot sits in a static cell so the list layout never fights the bounce tween.
        local cell = create("Frame", { Size = UDim2.fromOffset(8, 20), BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 5 }, dotsHolder)
        local dot = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.fromOffset(7, 7),
            BackgroundColor3 = Theme.Accent,
            BackgroundTransparency = reduced and 0.35 or 0.7,
            BorderSizePixel = 0,
            ZIndex = 6,
        }, cell)
        corner(dot, 4)
        ThemeEngine.registerRole(dot, "BackgroundColor3", "Accent")
        dots[i] = dot
    end
    local statusLabel = create("TextLabel", {
        Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
        Text = "Thinking", TextColor3 = Theme.MutedText, Font = Theme.Font, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, ZIndex = 5,
    }, statusRow)

    -- Shimmer bar: a soft highlight sweeps across a thin track
    local track = create("Frame", {
        Name = "ShimmerTrack",
        Size = UDim2.new(1, 0, 0, 3),
        BackgroundColor3 = Theme.SegmentedBg,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        LayoutOrder = 3,
        ZIndex = 4,
    }, wrapper)
    corner(track, 2)
    ThemeEngine.registerRole(track, "BackgroundColor3", "SegmentedBg")
    local sweep = create("Frame", {
        Size = reduced and UDim2.fromScale(1, 1) or UDim2.new(0.38, 0, 1, 0),
        Position = reduced and UDim2.new(0, 0, 0, 0) or UDim2.new(-0.4, 0, 0, 0),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = reduced and 0.6 or 0.1,
        BorderSizePixel = 0,
        ZIndex = 5,
    }, track)
    ThemeEngine.registerRole(sweep, "BackgroundColor3", "Accent")
    sweep.Visible = not (type(AI) == "table" and AI.HighContrast == true)
    create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, sweep)

    chatHasContent = true
    if UIRefs.EmptyChatLabel then UIRefs.EmptyChatLabel.Visible = false end
    scrollChatToBottom()

    local phrases = { "Thinking", "Reading the context", "Working it out", "Drafting a reply" }
    local running, fixedStatus, phraseIndex = true, nil, 1
    local tweens = {}
    local function cleanup()
        running = false
        for _, tw in ipairs(tweens) do pcall(function() tw:Cancel() end) end
        table.clear(tweens)
    end

    if not reduced then
        for i, dot in ipairs(dots) do
            task.delay((i - 1) * 0.16, function()
                if not running or not dot.Parent then return end
                local tw = TweenService:Create(dot,
                    TweenInfo.new(0.42, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
                    { Position = UDim2.new(0.5, 0, 0.5, -4), BackgroundTransparency = 0 })
                tweens[#tweens + 1] = tw
                tw:Play()
            end)
        end
        local sweepTween = TweenService:Create(sweep,
            TweenInfo.new(1.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
            { Position = UDim2.new(1.02, 0, 0, 0) })
        tweens[#tweens + 1] = sweepTween
        sweepTween:Play()
    end

    task.spawn(function()
        local lastPhrase = os.clock()
        while running and row.Parent do
            local now = os.clock()
            timerLbl.Text = ("%.1fs"):format(now - startedAt)
            if not fixedStatus and now - lastPhrase >= 2.4 then
                lastPhrase = now
                phraseIndex = phraseIndex % #phrases + 1
            end
            -- Only write when the text changes; most ticks leave the phrase as it was.
            local statusText = fixedStatus or phrases[phraseIndex]
            if statusLabel.Text ~= statusText then statusLabel.Text = statusText end
            task.wait(0.1)
        end
        cleanup()
    end)
    return {
        row = row,
        stop = cleanup,
        setText = function(value)
            fixedStatus = tostring(value)
            if statusLabel and statusLabel.Parent then statusLabel.Text = fixedStatus end
        end,
    }
end

local setMenuOpen

local function showConversation(id)
    local conversation = getConversation(id)
    if not conversation then return end
    selectedConversationId = id
    if UIRefs.ChatTitle and activeView ~= "settings" and activeTab == "Chat" then
        UIRefs.ChatTitle.Text = conversation.title
    end
    refreshConversationStyles()
    clearRenderedMessages()
    chatHasContent = #conversation.history > 0
    if UIRefs.EmptyChatLabel then UIRefs.EmptyChatLabel.Visible = not chatHasContent end
    for _, message in ipairs(conversation.history) do
        addMessageBubble(
            message.text, message.role, false, message.reasoning,
            message.model, message.toolKind, message.toolSuccess, nil, message.timestamp
        )
    end
    RuntimeDiagnostics.ChatHistoryLoadedFor = id
    UIRefs.ApplyChatFilters()
end

local function createConversationRow(conversation)
    local id = conversation.id
    if conversationRows[id] then return end
    local row = create("Frame", {
        Name = "ConversationRow_" .. id,
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = Theme.Hover,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = 20,
        ZIndex = 23,
    }, UIRefs.SidebarScroll)
    corner(row, 8)
    row:SetAttribute("Hovered", false)

    local selectButton = create("TextButton", {
        Name = "SelectConversationButton",
        Size = UDim2.new(1, -32, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 24,
    }, row)
    ThemeEngine.makeSelectable(selectButton, true)

    local dot = create("Frame", {
        Name = "ConvoDot",
        Position = UDim2.new(0, 10, 0.5, -3),
        Size = UDim2.fromOffset(6, 6),
        BackgroundColor3 = Theme.QuietText,
        BorderSizePixel = 0,
        ZIndex = 25,
    }, selectButton)
    corner(dot, 99)

    create("TextLabel", {
        Name = "ConversationTitle",
        Position = UDim2.new(0, 22, 0, 0),
        Size = UDim2.new(1, -24, 1, 0),
        BackgroundTransparency = 1,
        Text = conversation.title,
        TextColor3 = Theme.MutedText,
        Font = Theme.Font,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 25,
    }, selectButton)

    local more = ThemeEngine.createIconButton(row, {
        name = "ConversationMoreBtn", icon = "more", size = 26, iconSize = 12, zIndex = 26,
    })
    more.AnchorPoint = Vector2.new(1, 0.5)
    more.Position = UDim2.new(1, -4, 0.5, 0)
    more.Visible = false

    row.MouseEnter:Connect(function()
        row:SetAttribute("Hovered", true)
        if id ~= selectedConversationId then tween(row, { BackgroundTransparency = 0.45 }, 0.12) end
        more.Visible = true
    end)
    row.MouseLeave:Connect(function()
        row:SetAttribute("Hovered", false)
        if id ~= selectedConversationId then tween(row, { BackgroundTransparency = 1 }, 0.12) end
        more.Visible = id == selectedConversationId
    end)

    selectButton.Activated:Connect(function()
        showConversation(id)
        setActiveTab("Chat")
    end)
    more.Activated:Connect(function()
        if setMenuOpen then setMenuOpen("conversation", id) end
    end)

    conversationRows[id] = row
    conversationButtons[id] = selectButton
    conversationOptions[id] = more
end

local function refreshConversationOrder()
    for index, conversation in ipairs(conversations) do
        createConversationRow(conversation)
        local row = conversationRows[conversation.id]
        if row then
            row.LayoutOrder = 20 + index
            local sb = row:FindFirstChild("SelectConversationButton")
            local lbl = sb and sb:FindFirstChild("ConversationTitle")
            if lbl then lbl.Text = conversation.title end
        end
    end
    refreshConversationStyles()
end

local function loadConversations()
    conversations = {}
    if not AI.SaveHistory or type(readfile) ~= "function" then return end
    local ok, raw = pcall(readfile, UIRefs.CONVOS_FILE)
    if not ok or type(raw) ~= "string" or raw == "" then return end
    local decodeOk, decoded = pcall(function() return UIRefs.HttpService:JSONDecode(raw) end)
    if not decodeOk or type(decoded) ~= "table" then return end

    local valid = {}
    for _, item in ipairs(decoded) do
        if type(item) == "table" and type(item.id) == "string" and item.id ~= "" and type(item.history) == "table" then
            local conversation = {
                id = item.id,
                title = type(item.title) == "string" and item.title or "New conversation",
                history = {},
                aiContextSummary = type(item.aiContextSummary) == "string" and item.aiContextSummary or nil,
                aiContextSummaryThrough = type(item.aiContextSummaryThrough) == "number"
                    and math.max(0, math.floor(item.aiContextSummaryThrough)) or 0,
            }
            for _, message in ipairs(item.history) do
                if type(message) == "table" and type(message.text) == "string"
                    and (message.role == "user" or message.role == "assistant" or message.role == "tool") then
                    table.insert(conversation.history, {
                        role = message.role,
                        text = message.text,
                        reasoning = type(message.reasoning) == "string" and message.reasoning or nil,
                        model = type(message.model) == "string" and message.model or nil,
                        toolKind = type(message.toolKind) == "string" and message.toolKind or nil,
                        toolSuccess = type(message.toolSuccess) == "boolean" and message.toolSuccess or nil,
                        timestamp = type(message.timestamp) == "string" and message.timestamp or nil,
                    })
                end
            end
            table.insert(valid, conversation)
        end
    end
    conversations = valid
end
loadConversations()
refreshConversationOrder()
