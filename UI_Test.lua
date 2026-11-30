--[[
    MarvenRiz UI Library  -  v2 (full rewrite)
    ------------------------------------------------------------
    Public API is 100% compatible with v1:
      Library:CreateWindow{...} -> Window
      Window:CreateTab(name, isDefault, isLocked) -> Tab
      Tab:CreatePage(name) -> Page
      Page:CreateSection(name, side) -> Section      (side: "Left" | "Right" | "Full" | nil = auto)
      Section:Button / CopyButton / Paragraph / Toggle / Slider /
              Dropdown / Textbox / ColorPicker / ConfigManager
      Library:Notify{Title, Description, Duration}
      Library.SaveManager (SetFolder, SetMap, Save, Load, Delete, autoload ...)

    What changed under the hood (performance):
      * no TextScaled / UITextSizeConstraint anywhere (was the #1 lag source)
      * no RenderStepped loop
      * open / close = ONE CanvasGroup fade + ONE UIScale tween (no per-descendant tweens)
      * window dragging writes Position directly (no tween per mouse move)
      * pages use AutomaticCanvasSize (no per-frame canvas recalculation signals)
      * every global connection is tracked and disconnected when the window is destroyed
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local Players = game:GetService("Players")

local Library = {
    WhitelistedUsers = {}
}

-- ---------------------------------------------------------------- file helpers
local _isfolder = isfolder or function() return true end
local _makefolder = makefolder or function() end
local _writefile = writefile or function(path, data) warn("File saving not supported on this executor.") end
local _readfile = readfile or function() return "{}" end
local _listfiles = listfiles or function() return {} end
local _delfile = delfile or function() warn("File deletion not supported.") end

local function SafeCopyToClipboard(text)
    if setclipboard then
        setclipboard(text)
    elseif toclipboard then
        toclipboard(text)
    else
        warn("Clipboard copying is not supported on your current executor.")
    end
end

local function IsAutoloadFile(filepath)
    if type(filepath) ~= "string" then return false end
    return filepath:lower():sub(-13) == "autoload.json"
end

-- ---------------------------------------------------------------- theme
local Theme = {
    Accent     = Color3.fromRGB(50, 150, 255),
    Background = Color3.fromRGB(13, 13, 16),
    Sidebar    = Color3.fromRGB(16, 16, 20),
    Card       = Color3.fromRGB(21, 21, 26),
    Element    = Color3.fromRGB(29, 29, 36),
    Inset      = Color3.fromRGB(17, 17, 22),
    Hover      = Color3.fromRGB(39, 39, 48),
    Stroke     = Color3.fromRGB(40, 40, 50),
    Text       = Color3.fromRGB(238, 238, 244),
    SubText    = Color3.fromRGB(146, 146, 164),
    Dim        = Color3.fromRGB(92, 92, 106),
    Off        = Color3.fromRGB(54, 54, 66),
    Danger     = Color3.fromRGB(228, 70, 82),
    Gold       = Color3.fromRGB(255, 205, 70),
}
Library.Theme = Theme

local FONT      = Enum.Font.Gotham
local FONT_MED  = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

-- ---------------------------------------------------------------- tiny helpers
local function New(className, props, parent)
    local inst = Instance.new(className)
    if inst:IsA("GuiObject") then
        inst.BorderSizePixel = 0
    end
    if inst:IsA("TextLabel") then
        inst.BackgroundTransparency = 1
        inst.Font = FONT
        inst.TextSize = 12
        inst.TextColor3 = Theme.Text
    elseif inst:IsA("TextButton") then
        inst.AutoButtonColor = false
        inst.Font = FONT
        inst.TextSize = 12
        inst.TextColor3 = Theme.Text
    elseif inst:IsA("TextBox") then
        inst.Font = FONT
        inst.TextSize = 12
        inst.TextColor3 = Theme.Text
        inst.ClearTextOnFocus = false
    elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
        inst.BackgroundTransparency = 1
    end
    if props then
        for k, v in pairs(props) do
            inst[k] = v
        end
    end
    if parent then
        inst.Parent = parent
    end
    return inst
end

local function Corner(parent, radius)
    return New("UICorner", {CornerRadius = UDim.new(0, radius or 6)}, parent)
end

local function Stroke(parent, color, thickness, transparency)
    return New("UIStroke", {
        Color = color or Theme.Stroke,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function Pad(parent, l, t, r, b)
    return New("UIPadding", {
        PaddingLeft = UDim.new(0, l or 0),
        PaddingTop = UDim.new(0, t or 0),
        PaddingRight = UDim.new(0, r or 0),
        PaddingBottom = UDim.new(0, b or 0),
    }, parent)
end

local function Tween(instance, properties, duration, style, direction)
    local tween = TweenService:Create(
        instance,
        TweenInfo.new(duration or 0.18, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
        properties
    )
    tween:Play()
    return tween
end

local function IsPointer(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

local function IsMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
end

-- ---------------------------------------------------------------- notifications
local NotifHost
local notifCounter = 0

function Library:Notify(options)
    if not NotifHost or not NotifHost.Parent then return end
    if type(options) ~= "table" then options = {Description = tostring(options)} end

    local title = tostring(options.Title or "Notification")
    local desc = tostring(options.Description or "")
    local duration = tonumber(options.Duration) or 3
    local color = options.Color or Theme.Accent
    local width = 292

    local descH = 0
    if desc ~= "" then
        local ok, size = pcall(function()
            return TextService:GetTextSize(desc, 12, FONT, Vector2.new(width - 28, 1000))
        end)
        descH = ok and size.Y or 15
    end
    local height = 8 + 17 + (descH > 0 and (2 + descH) or 0) + 13

    -- keep at most 5 toasts on screen
    local existing = {}
    for _, child in ipairs(NotifHost:GetChildren()) do
        if child:IsA("Frame") then table.insert(existing, child) end
    end
    while #existing >= 5 do
        local old = table.remove(existing, 1)
        old:Destroy()
    end

    notifCounter = notifCounter + 1
    local Slot = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, height),
        LayoutOrder = notifCounter,
    }, NotifHost)

    local Toast = New("CanvasGroup", {
        BackgroundColor3 = Theme.Card,
        Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.new(1, 50, 0, 0),
        GroupTransparency = 1,
    }, Slot)
    Corner(Toast, 8)
    Stroke(Toast, Theme.Stroke, 1)

    New("Frame", {BackgroundColor3 = color, Size = UDim2.new(0, 3, 1, 0)}, Toast)
    New("TextLabel", {
        Text = title, Font = FONT_BOLD, TextSize = 13,
        Position = UDim2.new(0, 14, 0, 8), Size = UDim2.new(1, -24, 0, 17),
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, Toast)
    if descH > 0 then
        New("TextLabel", {
            Text = desc, TextSize = 12, TextColor3 = Theme.SubText,
            Position = UDim2.new(0, 14, 0, 27), Size = UDim2.new(1, -24, 0, descH),
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
        }, Toast)
    end
    local Bar = New("Frame", {
        BackgroundColor3 = color, BackgroundTransparency = 0.35,
        Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2),
    }, Toast)

    Tween(Toast, {Position = UDim2.new(0, 0, 0, 0), GroupTransparency = 0}, 0.35, Enum.EasingStyle.Quart)
    Tween(Bar, {Size = UDim2.new(0, 0, 0, 2)}, duration, Enum.EasingStyle.Linear)

    task.delay(duration, function()
        if not Slot.Parent then return end
        Tween(Toast, {Position = UDim2.new(1, 50, 0, 0), GroupTransparency = 1}, 0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        task.wait(0.32)
        if Slot.Parent then Slot:Destroy() end
    end)
end

-- ---------------------------------------------------------------- save manager
Library.SaveManager = {
    Folder = "MarvenRizSave",
    BaseFolder = "MarvenRizSave",
    Window = nil
}
local SaveManager = Library.SaveManager

local function ResolveMapKey(mapOption)
    if mapOption == nil then return nil end
    local names = {}
    if type(mapOption) == "table" then
        for _, v in ipairs(mapOption) do table.insert(names, tostring(v)) end
    else
        table.insert(names, tostring(mapOption))
    end
    if #names == 0 then return nil end
    table.sort(names)
    return table.concat(names, "_")
end

function SaveManager:SetFolder(folder)
    if folder and folder ~= "" then
        self.Folder = folder
    end
    local built = ""
    for segment in self.Folder:gmatch("[^/\\]+") do
        built = (built == "") and segment or (built .. "/" .. segment)
        if not _isfolder(built) then _makefolder(built) end
    end
end

function SaveManager:SetMap(mapOption, baseFolder)
    if baseFolder and baseFolder ~= "" then
        self.BaseFolder = baseFolder
    end
    local mapKey = ResolveMapKey(mapOption)
    self:SetFolder(mapKey and (self.BaseFolder .. "/" .. mapKey) or self.BaseFolder)
end

function SaveManager:GetConfigs()
    if not _isfolder(self.Folder) then _makefolder(self.Folder) end
    local list = {}
    for _, filepath in ipairs(_listfiles(self.Folder)) do
        local rawName = filepath:match("([^/\\]+)%.json$")
        if rawName and not IsAutoloadFile(filepath) then table.insert(list, rawName) end
    end
    table.sort(list)
    return list
end

function SaveManager:Save(name)
    if not self.Window or name == nil or name == "" then return false end
    if not _isfolder(self.Folder) then _makefolder(self.Folder) end
    local payload = {}
    for k, el in pairs(self.Window.ConfigElements) do
        if el.Get then payload[k] = el.Get() end
    end
    local ok, encoded = pcall(function() return HttpService:JSONEncode(payload) end)
    if not ok then return false end
    _writefile(self.Folder .. "/" .. name .. ".json", encoded)
    Library:Notify({Title = "Config Saved", Description = "Saved [" .. name .. "] successfully.", Duration = 3})
    return true
end

local function ApplyConfigData(window, data, tag)
    for k, v in pairs(data) do
        local el = window.ConfigElements[k]
        if el and el.Set then
            local setOk, setErr = pcall(function() el.Set(v) end)
            if not setOk then
                warn("[" .. tag .. "] Skipped key '" .. tostring(k) .. "': " .. tostring(setErr))
            end
        end
    end
end

function SaveManager:Load(name)
    if not self.Window or name == nil or name == "" then return false end
    local path = self.Folder .. "/" .. name .. ".json"
    local ok, data = pcall(function() return HttpService:JSONDecode(_readfile(path)) end)
    if ok and type(data) == "table" then
        ApplyConfigData(self.Window, data, "SaveManager:Load")
        Library:Notify({Title = "Config Loaded", Description = "Loaded [" .. name .. "] successfully.", Duration = 3})
        return true
    end
    return false
end

function SaveManager:GetAutoloadData()
    local ok, raw = pcall(function() return _readfile(self.Folder .. "/autoload.json") end)
    if ok and raw and raw ~= "" then
        local okDecode, data = pcall(function() return HttpService:JSONDecode(raw) end)
        if okDecode and type(data) == "table" then return data end
    end
    return {Enabled = false, Path = nil}
end

function SaveManager:SetAutoloadData(data)
    if not _isfolder(self.Folder) then _makefolder(self.Folder) end
    local ok, encoded = pcall(function() return HttpService:JSONEncode(data) end)
    if ok then _writefile(self.Folder .. "/autoload.json", encoded) end
end

function SaveManager:Delete(name)
    if name == nil or name == "" then return end
    pcall(function() _delfile(self.Folder .. "/" .. name .. ".json") end)
    local data = self:GetAutoloadData()
    if data.Path == (self.Folder .. "/" .. name .. ".json") then
        data.Path = nil
        data.Enabled = false
        self:SetAutoloadData(data)
    end
end

function SaveManager:GetAutoloadPath()
    return self:GetAutoloadData().Path
end

function SaveManager:IsAutoloadEnabled()
    return self:GetAutoloadData().Enabled == true
end

function SaveManager:SetAutoloadConfig(name)
    local data = self:GetAutoloadData()
    data.Path = (name and name ~= "") and (self.Folder .. "/" .. name .. ".json") or nil
    self:SetAutoloadData(data)
end

function SaveManager:SetAutoloadEnabled(enabled)
    local data = self:GetAutoloadData()
    data.Enabled = enabled and true or false
    self:SetAutoloadData(data)
end

function SaveManager:LoadAutoloadConfig()
    if not self.Window then return false end
    local data = self:GetAutoloadData()
    if not data.Enabled or not data.Path then return false end
    local ok, fdata = pcall(function() return HttpService:JSONDecode(_readfile(data.Path)) end)
    if ok and type(fdata) == "table" then
        ApplyConfigData(self.Window, fdata, "SaveManager:LoadAutoloadConfig")
        Library:Notify({Title = "Autoload", Description = "Configuration loaded automatically.", Duration = 3})
        return true
    end
    return false
end

function SaveManager:BuildConfigTab(tab, folderName)
    self:SetFolder(folderName or self.Folder)
    if not tab or not tab.CreatePage then
        warn("SaveManager:BuildConfigTab expects a Tab object returned by Window:CreateTab(...)")
        return
    end
    local Page = tab:CreatePage("Config")
    local SaveSection = Page:CreateSection("Save Manager", "Full")
    local UISection = Page:CreateSection("UI Settings", "Left")
    if self.Window then
        local window = self.Window
        UISection:Toggle({
            Title = "Transparency",
            Desc = "Makes the main window background slightly see-through.",
            Value = false,
            Callback = function(state)
                window:SetTransparency(state and 0.2 or 0)
            end
        })
        UISection:Slider({
            Title = "Menu Scale (%)",
            Desc = "Resize the whole menu. Useful on phones or small screens.",
            Min = 70, Max = 120, Value = 100,
            Callback = function(v)
                window:SetScale(v / 100)
            end
        })
    end
    SaveSection:AddConfigManager(self.Folder)

    return Page, UISection, SaveSection
end

-- ================================================================ WINDOW
function Library:CreateWindow(options)
    if type(options) == "string" then options = {Title = options} end
    options = type(options) == "table" and options or {}

    local hubName = options.Title or "MarvenRiz UI"
    local subText = options.Subtitle or "Made By Zens"
    if options.AccentColor ~= nil then
        if typeof(options.AccentColor) == "Color3" then
            Theme.Accent = options.AccentColor
        elseif type(options.AccentColor) == "string" then
            local okHex, cHex = pcall(function() return Color3.fromHex(options.AccentColor) end)
            if okHex then Theme.Accent = cHex end
        end
    end
    local subColor = options.SubtitleColor or Theme.Accent
    local sphTextToggle = options.SphereText == true
    local sphWords = "MZ"
    if options.SphereWords ~= nil then
        local words = string.split(tostring(options.SphereWords), " ")
        sphWords = (#words > 2) and (words[1] .. " " .. words[2]) or tostring(options.SphereWords)
    end
    local sphImage = options.SphereImage
    local topbarLogo = options.Logo
    local logoSize = math.clamp(options.LogoSize or 28, 16, 38)
    local sphIconSize = options.SphereIconSize or 26
    local windowSize = options.Size or UDim2.fromOffset(560, 380)
    local sideW = options.SideBarWidth or 150
    local toggleKey = options.ToggleKey or Enum.KeyCode.RightShift
    if type(toggleKey) == "string" then toggleKey = Enum.KeyCode[toggleKey] or Enum.KeyCode.RightShift end

    if options.Map ~= nil or options.MapId ~= nil then
        Library.SaveManager:SetMap(options.Map or options.MapId, options.SaveFolder)
    end

    local TOP_H = 46

    -- every global connection goes through here so it dies with the window
    local conns = {}
    local function Track(c)
        conns[#conns + 1] = c
        return c
    end

    -- ------------------------------------------------------------ gui root
    local parentGui = CoreGui
    if RunService:IsStudio() then
        parentGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    end
    local ScreenGui = New("ScreenGui", {
        Name = "MarvenRiz_UI_" .. HttpService:GenerateGUID(false),
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 100,
    })
    local okParent = pcall(function() ScreenGui.Parent = parentGui end)
    if not okParent then
        ScreenGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    end
    ScreenGui.Destroying:Connect(function()
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        table.clear(conns)
        if NotifHost and NotifHost.Parent == ScreenGui then NotifHost = nil end
    end)

    NotifHost = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 292, 1, -24),
        Position = UDim2.new(1, -308, 0, 12),
        ZIndex = 100,
    }, ScreenGui)
    New("UIListLayout", {
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
    }, NotifHost)

    -- ------------------------------------------------------------ main window
    local Root = New("CanvasGroup", {
        Name = "Root",
        BackgroundColor3 = Theme.Background,
        Size = windowSize,
        Position = UDim2.new(0.5, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        GroupTransparency = 1,
        Active = true,
    }, ScreenGui)
    Corner(Root, 10)
    Stroke(Root, Theme.Stroke, 1)
    local Scaler = New("UIScale", {Scale = 1}, Root)

    local userScale = 1
    local function BaseScale()
        local w, h = windowSize.X.Offset, windowSize.Y.Offset
        local fit = 1
        local cam = workspace.CurrentCamera
        if cam and w > 0 and h > 0 then
            local vp = cam.ViewportSize
            fit = math.max(math.min(1, (vp.X - 16) / w, (vp.Y - 16) / h), 0.45)
        end
        return fit * userScale
    end

    local windowVisible = true

    -- accent glow line on the very top edge
    local Glow = New("Frame", {
        BackgroundColor3 = Theme.Accent, Size = UDim2.new(1, 0, 0, 2), ZIndex = 5,
    }, Root)
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.55, 0.35),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, Glow)

    -- ------------------------------------------------------------ top bar
    local TopBar = New("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, TOP_H), Active = true}, Root)
    New("Frame", {BackgroundColor3 = Theme.Stroke, Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1)}, TopBar)

    local titleX = 14
    if topbarLogo then
        New("ImageLabel", {
            Image = topbarLogo, ScaleType = Enum.ScaleType.Fit,
            Size = UDim2.fromOffset(logoSize, logoSize),
            Position = UDim2.new(0, 12, 0.5, -logoSize / 2),
        }, TopBar)
        titleX = 12 + logoSize + 8
    end

    local TitleLabel = New("TextLabel", {
        Text = hubName, Font = FONT_BOLD, TextSize = 14,
        Position = UDim2.new(0, titleX, 0, 7), Size = UDim2.new(0, 150, 0, 18),
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, TopBar)
    New("TextLabel", {
        Text = subText, TextSize = 11, TextColor3 = subColor,
        Position = UDim2.new(0, titleX, 0, 25), Size = UDim2.new(0, 150, 0, 14),
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, TopBar)

    local searchX = titleX + 156
    local SearchBar = New("Frame", {
        BackgroundColor3 = Theme.Element,
        Position = UDim2.new(0, searchX, 0.5, -14),
        Size = UDim2.new(1, -(searchX + 84), 0, 28),
    }, TopBar)
    Corner(SearchBar, 7)
    local SearchStroke = Stroke(SearchBar, Theme.Stroke, 1)
    New("UISizeConstraint", {MaxSize = Vector2.new(250, 28)}, SearchBar)
    New("ImageLabel", {
        Image = "rbxassetid://6031154871", ImageColor3 = Theme.SubText,
        Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, 9, 0.5, -7),
    }, SearchBar)
    local SearchInput = New("TextBox", {
        BackgroundTransparency = 1, PlaceholderText = "Search...", PlaceholderColor3 = Theme.Dim,
        Text = "", Position = UDim2.new(0, 30, 0, 0), Size = UDim2.new(1, -38, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, SearchBar)
    SearchInput.Focused:Connect(function() Tween(SearchStroke, {Color = Theme.Accent}, 0.15) end)
    SearchInput.FocusLost:Connect(function() Tween(SearchStroke, {Color = Theme.Stroke}, 0.15) end)

    local function WindowButton(text, xFromRight, hoverColor)
        local b = New("TextButton", {
            Text = text, Font = FONT_BOLD, TextSize = 16, TextColor3 = Theme.SubText,
            BackgroundColor3 = hoverColor, BackgroundTransparency = 1,
            Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, xFromRight, 0.5, -14),
        }, TopBar)
        Corner(b, 7)
        b.MouseEnter:Connect(function()
            Tween(b, {BackgroundTransparency = 0.82, TextColor3 = Theme.Text}, 0.12)
        end)
        b.MouseLeave:Connect(function()
            Tween(b, {BackgroundTransparency = 1, TextColor3 = Theme.SubText}, 0.12)
        end)
        return b
    end
    local CloseBtn = WindowButton("×", -38, Theme.Danger)
    local MinBtn = WindowButton("–", -70, Theme.Accent)

    -- ------------------------------------------------------------ sidebar
    local Sidebar = New("Frame", {
        BackgroundColor3 = Theme.Sidebar,
        Position = UDim2.new(0, 0, 0, TOP_H), Size = UDim2.new(0, sideW, 1, -TOP_H),
    }, Root)
    New("Frame", {BackgroundColor3 = Theme.Stroke, Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0)}, Sidebar)

    local TabSearch = New("TextBox", {
        BackgroundColor3 = Theme.Element, PlaceholderText = "Search tabs...", PlaceholderColor3 = Theme.Dim,
        Text = "", Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(1, -17, 0, 28),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, Sidebar)
    Corner(TabSearch, 7)
    Pad(TabSearch, 10, 0, 6, 0)
    local TabSearchStroke = Stroke(TabSearch, Theme.Stroke, 1)
    TabSearch.Focused:Connect(function() Tween(TabSearchStroke, {Color = Theme.Accent}, 0.15) end)
    TabSearch.FocusLost:Connect(function() Tween(TabSearchStroke, {Color = Theme.Stroke}, 0.15) end)

    local TabList = New("ScrollingFrame", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 8, 0, 44), Size = UDim2.new(1, -17, 1, -44 - 54),
        CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y,
    }, Sidebar)
    New("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4)}, TabList)

    -- player card (footer)
    local Footer = New("Frame", {
        BackgroundColor3 = Theme.Element,
        Position = UDim2.new(0, 8, 1, -46), Size = UDim2.new(1, -17, 0, 38),
    }, Sidebar)
    Corner(Footer, 8)
    local Avatar = New("ImageLabel", {
        BackgroundTransparency = 0, BackgroundColor3 = Theme.Inset,
        Size = UDim2.fromOffset(26, 26), Position = UDim2.new(0, 6, 0.5, -13),
    }, Footer)
    Corner(Avatar, 13)
    local lp = Players.LocalPlayer
    New("TextLabel", {
        Text = lp and lp.DisplayName or "Player", Font = FONT_BOLD, TextSize = 11,
        Position = UDim2.new(0, 38, 0, 5), Size = UDim2.new(1, -44, 0, 14),
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, Footer)
    New("TextLabel", {
        Text = lp and ("@" .. lp.Name) or "", TextSize = 10, TextColor3 = Theme.SubText,
        Position = UDim2.new(0, 38, 0, 19), Size = UDim2.new(1, -44, 0, 12),
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, Footer)
    if lp then
        task.spawn(function()
            local ok, img = pcall(function()
                return Players:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
            end)
            if ok and Avatar.Parent then Avatar.Image = img end
        end)
    end

    local ContentArea = New("Frame", {
        BackgroundTransparency = 1, ClipsDescendants = true,
        Position = UDim2.new(0, sideW, 0, TOP_H), Size = UDim2.new(1, -sideW, 1, -TOP_H),
    }, Root)

    -- ------------------------------------------------------------ window object
    local Window = {
        CurrentTab = nil, Tabs = {}, Title = TitleLabel, AllCards = {}, MainFrame = Root,
        ConfigElements = {}, CurrentTransparency = 0,
        MapId = options.Map or options.MapId,
    }

    function Window:SetTransparency(val)
        val = math.clamp(tonumber(val) or 0, 0, 0.9)
        Window.CurrentTransparency = val
        Tween(Root, {BackgroundTransparency = val}, 0.25)
        Tween(Sidebar, {BackgroundTransparency = val}, 0.25)
    end

    function Window:SetScale(mult)
        userScale = math.clamp(tonumber(mult) or 1, 0.5, 1.5)
        if windowVisible then Tween(Scaler, {Scale = BaseScale()}, 0.2) end
    end

    function Window:SetMap(mapOption)
        Window.MapId = mapOption
        SaveManager:SetMap(mapOption)
    end

    -- ------------------------------------------------------------ search (cards of the current page)
    local function CardMatches(card, query)
        for _, d in ipairs(card:GetDescendants()) do
            if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and d.Text ~= "" then
                if string.find(d.Text:lower(), query, 1, true) then return true end
            end
        end
        return false
    end

    local function ApplySearch()
        local q = SearchInput.Text:lower()
        local tab = Window.CurrentTab
        local page = tab and tab.CurrentPage
        for _, data in ipairs(Window.AllCards) do
            if q == "" or data.Page ~= page then
                data.Card.Visible = true
            else
                data.Card.Visible = CardMatches(data.Card, q)
            end
        end
    end
    SearchInput:GetPropertyChangedSignal("Text"):Connect(ApplySearch)

    TabSearch:GetPropertyChangedSignal("Text"):Connect(function()
        local q = TabSearch.Text:lower()
        for _, t in ipairs(Window.Tabs) do
            t.Button.Visible = (q == "" or string.find(t.Name:lower(), q, 1, true) ~= nil)
        end
    end)

    -- ------------------------------------------------------------ drag helper
    -- ONE pair of global connections for every drag in the window (sliders, colour pickers, window, sphere)
    local activeDrag = nil
    Track(UserInputService.InputChanged:Connect(function(input)
        if activeDrag and IsMove(input) then activeDrag.onMove(input.Position, false) end
    end))
    Track(UserInputService.InputEnded:Connect(function(input)
        if activeDrag and IsPointer(input) then
            local d = activeDrag
            activeDrag = nil
            if d.onEnd then d.onEnd() end
        end
    end))
    local function Dragger(frame, onMove, onEnd)
        local entry = {onMove = onMove, onEnd = onEnd}
        frame.InputBegan:Connect(function(input)
            if IsPointer(input) then
                activeDrag = entry
                onMove(input.Position, true)
            end
        end)
    end

    local function MakeWindowDraggable(handle, target)
        local startPos, startMouse
        Dragger(handle, function(pos, began)
            if began then
                startMouse = pos
                startPos = target.Position
                return
            end
            local d = pos - startMouse
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end)
    end
    MakeWindowDraggable(TopBar, Root)

    -- ------------------------------------------------------------ modal helpers (info + exit)
    local Overlay = New("TextButton", {
        Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0), ZIndex = 50, Visible = false, AutoButtonColor = false,
    }, ScreenGui)

    local ModalCard = New("CanvasGroup", {
        BackgroundColor3 = Theme.Card, Size = UDim2.new(0, 320, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
        ZIndex = 51, GroupTransparency = 1, Visible = false,
    }, ScreenGui)
    Corner(ModalCard, 10)
    Stroke(ModalCard, Theme.Stroke, 1)
    local ModalScale = New("UIScale", {Scale = 0.92}, ModalCard)
    Pad(ModalCard, 16, 14, 16, 16)
    New("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8)}, ModalCard)

    local ModalTitle = New("TextLabel", {
        Text = "", Font = FONT_BOLD, TextSize = 15, LayoutOrder = 1,
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
    }, ModalCard)
    local ModalDesc = New("TextLabel", {
        Text = "", TextSize = 12, TextColor3 = Theme.SubText, LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
    }, ModalCard)
    local ModalCodeBox = New("Frame", {
        BackgroundColor3 = Theme.Inset, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 3, Visible = false,
    }, ModalCard)
    Corner(ModalCodeBox, 6)
    Stroke(ModalCodeBox, Theme.Stroke, 1)
    Pad(ModalCodeBox, 10, 8, 10, 8)
    local ModalCode = New("TextLabel", {
        Text = "", Font = Enum.Font.Code, TextSize = 12, TextColor3 = Theme.Accent,
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
    }, ModalCodeBox)
    local ModalButtons = New("Frame", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 4,
    }, ModalCard)

    local modalOnConfirm
    local ModalYes = New("TextButton", {
        Text = "Confirm", Font = FONT_BOLD, TextSize = 12, TextColor3 = Color3.new(1, 1, 1),
        BackgroundColor3 = Theme.Accent, Size = UDim2.new(0.5, -4, 1, 0),
    }, ModalButtons)
    Corner(ModalYes, 7)
    local ModalNo = New("TextButton", {
        Text = "Close", Font = FONT_BOLD, TextSize = 12,
        BackgroundColor3 = Theme.Element, Size = UDim2.new(0.5, -4, 1, 0), Position = UDim2.new(0.5, 4, 0, 0),
    }, ModalButtons)
    Corner(ModalNo, 7)
    ModalNo.MouseEnter:Connect(function() Tween(ModalNo, {BackgroundColor3 = Theme.Hover}, 0.12) end)
    ModalNo.MouseLeave:Connect(function() Tween(ModalNo, {BackgroundColor3 = Theme.Element}, 0.12) end)

    local function CloseModal()
        Tween(Overlay, {BackgroundTransparency = 1}, 0.15)
        Tween(ModalCard, {GroupTransparency = 1}, 0.15)
        Tween(ModalScale, {Scale = 0.92}, 0.15)
        task.delay(0.17, function()
            if ModalCard.GroupTransparency >= 0.99 then
                ModalCard.Visible = false
                Overlay.Visible = false
            end
        end)
    end

    local function OpenModal(title, desc, example, confirmText, onConfirm, danger)
        ModalTitle.Text = title or "Information"
        ModalDesc.Text = desc or ""
        ModalDesc.Visible = (desc ~= nil and desc ~= "")
        ModalCode.Text = example or ""
        ModalCodeBox.Visible = example ~= nil
        modalOnConfirm = onConfirm
        if onConfirm then
            ModalYes.Visible = true
            ModalYes.Text = confirmText or "Confirm"
            ModalYes.BackgroundColor3 = danger and Theme.Danger or Theme.Accent
            ModalNo.Text = "Cancel"
            ModalNo.Size = UDim2.new(0.5, -4, 1, 0)
            ModalNo.Position = UDim2.new(0.5, 4, 0, 0)
        else
            ModalYes.Visible = false
            ModalNo.Text = "Close"
            ModalNo.Size = UDim2.new(1, 0, 1, 0)
            ModalNo.Position = UDim2.new(0, 0, 0, 0)
        end
        Overlay.Visible = true
        ModalCard.Visible = true
        Tween(Overlay, {BackgroundTransparency = 0.5}, 0.2)
        Tween(ModalCard, {GroupTransparency = 0}, 0.2)
        Tween(ModalScale, {Scale = 1}, 0.25, Enum.EasingStyle.Back)
    end

    Overlay.MouseButton1Click:Connect(CloseModal)
    ModalNo.MouseButton1Click:Connect(CloseModal)
    ModalYes.MouseButton1Click:Connect(function()
        local cb = modalOnConfirm
        CloseModal()
        if cb then cb() end
    end)

    local function OpenInfo(data)
        OpenModal(data.Title or "Information", data.Description or "No description provided.", data.Example, nil, nil)
    end

    -- ------------------------------------------------------------ show / hide / minimise
    local Sphere = New("ImageButton", {
        BackgroundColor3 = Theme.Background, Size = UDim2.fromOffset(0, 0),
        Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
        Visible = false, ZIndex = 40, BackgroundTransparency = 0, AutoButtonColor = false, ClipsDescendants = true,
    }, ScreenGui)
    Corner(Sphere, 16)
    local SphereStroke = Stroke(Sphere, Theme.Accent, 2)
    if sphImage and not sphTextToggle then
        New("ImageLabel", {
            Image = sphImage, ScaleType = Enum.ScaleType.Fit,
            Size = UDim2.fromOffset(sphIconSize, sphIconSize),
            Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 41,
        }, Sphere)
    else
        New("TextLabel", {
            Text = sphWords, Font = FONT_BOLD, TextSize = 15, TextColor3 = Theme.Accent,
            Size = UDim2.new(1, 0, 1, 0), ZIndex = 41,
        }, Sphere)
    end

    local sphereMoved = 0
    do
        local startPos, startMouse
        Dragger(Sphere, function(pos, began)
            if began then
                startMouse = pos
                startPos = Sphere.Position
                sphereMoved = 0
                return
            end
            local d = pos - startMouse
            sphereMoved = math.max(sphereMoved, math.abs(d.X) + math.abs(d.Y))
            Sphere.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end)
    end

    local function ShowWindow()
        if windowVisible then return end
        windowVisible = true
        Tween(Sphere, {Size = UDim2.fromOffset(0, 0)}, 0.18)
        task.delay(0.18, function() if windowVisible then Sphere.Visible = false end end)
        Root.Visible = true
        Scaler.Scale = BaseScale() * 0.93
        Tween(Scaler, {Scale = BaseScale()}, 0.28, Enum.EasingStyle.Quint)
        Tween(Root, {GroupTransparency = 0}, 0.2)
    end

    local function HideWindow()
        if not windowVisible then return end
        windowVisible = false
        Tween(Scaler, {Scale = BaseScale() * 0.93}, 0.18)
        Tween(Root, {GroupTransparency = 1}, 0.18)
        task.delay(0.19, function()
            if not windowVisible then Root.Visible = false end
        end)
        if not Sphere.Visible then Sphere.Position = Root.Position end
        Sphere.Visible = true
        Tween(Sphere, {Size = UDim2.fromOffset(46, 46)}, 0.3, Enum.EasingStyle.Back)
    end

    function Window:Show() ShowWindow() end
    function Window:Hide() HideWindow() end
    function Window:Toggle()
        if windowVisible then HideWindow() else ShowWindow() end
    end
    function Window:Destroy() ScreenGui:Destroy() end

    MinBtn.MouseButton1Click:Connect(HideWindow)
    Sphere.MouseButton1Click:Connect(function()
        if sphereMoved < 8 then ShowWindow() end
    end)
    CloseBtn.MouseButton1Click:Connect(function()
        OpenModal(
            "Close " .. hubName .. "?",
            "The menu will be closed and all features will be turned off. Save your config first if you want to keep your settings.",
            nil, "Close menu",
            function()
                Tween(Scaler, {Scale = BaseScale() * 0.9}, 0.2)
                Tween(Root, {GroupTransparency = 1}, 0.2)
                task.wait(0.22)
                ScreenGui:Destroy()
            end,
            true
        )
    end)

    Track(UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == toggleKey then Window:Toggle() end
    end))

    do
        local cam = workspace.CurrentCamera
        if cam then
            Track(cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                if windowVisible then Scaler.Scale = BaseScale() end
            end))
        end
    end

    -- ------------------------------------------------------------ small shared UI pieces
    local function InfoIcon(parent, position, data)
        if not data then return end
        local Btn = New("TextButton", {
            Text = "?", Font = FONT_BOLD, TextSize = 10, TextColor3 = Theme.SubText,
            BackgroundColor3 = Theme.Hover, Size = UDim2.fromOffset(16, 16), Position = position, ZIndex = 3,
        }, parent)
        Corner(Btn, 8)
        Btn.MouseEnter:Connect(function() Tween(Btn, {TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Theme.Accent}, 0.12) end)
        Btn.MouseLeave:Connect(function() Tween(Btn, {TextColor3 = Theme.SubText, BackgroundColor3 = Theme.Hover}, 0.12) end)
        Btn.MouseButton1Click:Connect(function() OpenInfo(data) end)
        return Btn
    end

    local function MakeSwitch(parent, position, state)
        local Track_ = New("Frame", {
            BackgroundColor3 = state and Theme.Accent or Theme.Off,
            Size = UDim2.fromOffset(32, 16), Position = position,
        }, parent)
        Corner(Track_, 8)
        local Knob = New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(12, 12),
            Position = state and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6),
        }, Track_)
        Corner(Knob, 6)
        local Lock = New("ImageLabel", {
            Image = "rbxassetid://6031082533", ImageColor3 = Color3.fromRGB(70, 70, 82),
            Size = UDim2.fromOffset(8, 8), Position = UDim2.new(0.5, -4, 0.5, -4),
            Visible = false, ZIndex = 2,
        }, Knob)
        local obj = {Track = Track_, Knob = Knob, Lock = Lock}
        function obj.Render(on)
            Tween(Track_, {BackgroundColor3 = on and Theme.Accent or Theme.Off}, 0.18)
            Tween(Knob, {Position = on and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)}, 0.18)
        end
        return obj
    end

    local function IsWhitelisted()
        local player = Players.LocalPlayer
        if not player then return false end
        for _, allowed in ipairs(Library.WhitelistedUsers) do
            if player.Name == allowed or player.DisplayName == allowed then return true end
        end
        return false
    end

    -- ------------------------------------------------------------ tab selection logic
    local function SetTabVisual(tab, selected)
        tab.Selected = selected
        Tween(tab.Button, {
            BackgroundColor3 = selected and Theme.Accent or Theme.Hover,
            BackgroundTransparency = selected and 0.86 or 1,
        }, 0.18)
        Tween(tab.Label, {TextColor3 = selected and Theme.Text or Theme.SubText}, 0.18)
        Tween(tab.Indicator, {Size = UDim2.new(0, 3, 0, selected and 16 or 0)}, 0.22)
    end

    local function SelectPage(tab, page)
        if tab.CurrentPage == page then return end
        local prev = tab.CurrentPage
        if prev then
            prev.Scroll.Visible = false
            Tween(prev.Btn, {TextColor3 = Theme.SubText}, 0.15)
            Tween(prev.Underline, {Size = UDim2.new(0, 0, 0, 2)}, 0.15)
        end
        tab.CurrentPage = page
        page.Scroll.Visible = true
        page.Scroll.Position = UDim2.new(0, 0, 0, 10)
        Tween(page.Scroll, {Position = UDim2.new(0, 0, 0, 0)}, 0.25, Enum.EasingStyle.Quart)
        Tween(page.Btn, {TextColor3 = Theme.Text}, 0.15)
        Tween(page.Underline, {Size = UDim2.new(1, -16, 0, 2)}, 0.22)
        ApplySearch()
    end

    local function SelectTab(tab)
        if Window.CurrentTab == tab then return end
        local prev = Window.CurrentTab
        if prev then
            prev.Content.Visible = false
            SetTabVisual(prev, false)
        end
        Window.CurrentTab = tab
        tab.Content.Visible = true
        tab.Content.Position = UDim2.new(0, 0, 0, 8)
        Tween(tab.Content, {Position = UDim2.new(0, 0, 0, 0)}, 0.25, Enum.EasingStyle.Quart)
        SetTabVisual(tab, true)
        tab.PageNav.CanvasPosition = Vector2.new(0, 0)
        if not tab.CurrentPage and tab.Pages[1] then
            SelectPage(tab, tab.Pages[1])
        end
        ApplySearch()
    end

    -- ============================================================ TAB
    function Window:CreateTab(tabName, isDefault, isLocked)
        local TabBtn = New("TextButton", {
            Text = "", BackgroundColor3 = Theme.Hover, BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 34), LayoutOrder = #Window.Tabs + 1,
        }, TabList)
        Corner(TabBtn, 7)
        local Indicator = New("Frame", {
            BackgroundColor3 = isLocked and Theme.Gold or Theme.Accent,
            Size = UDim2.new(0, 3, 0, 0), Position = UDim2.new(0, 0, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
        }, TabBtn)
        Corner(Indicator, 2)
        local TabLabel = New("TextLabel", {
            Text = tabName, Font = FONT_BOLD, TextSize = 12, TextColor3 = Theme.SubText,
            Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, isLocked and -38 or -22, 1, 0),
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, TabBtn)
        if isLocked then
            New("ImageLabel", {
                Image = "rbxassetid://6031082533", ImageColor3 = Theme.Gold,
                Size = UDim2.fromOffset(13, 13), Position = UDim2.new(1, -22, 0.5, -6.5),
            }, TabBtn)
        end

        local Content = New("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Visible = false}, ContentArea)
        local PageNav = New("ScrollingFrame", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36),
            CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.X,
            ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0,
            ElasticBehavior = Enum.ElasticBehavior.Never,
        }, Content)
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder,
            VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 2),
        }, PageNav)
        Pad(PageNav, 8, 0, 8, 0)
        PageNav.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseWheel then
                local maxX = math.max(PageNav.AbsoluteCanvasSize.X - PageNav.AbsoluteWindowSize.X, 0)
                PageNav.CanvasPosition = Vector2.new(math.clamp(PageNav.CanvasPosition.X - input.Position.Z * 50, 0, maxX), 0)
            end
        end)
        New("Frame", {BackgroundColor3 = Theme.Stroke, BackgroundTransparency = 0.5, Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0, 36)}, Content)
        local PageContainer = New("Frame", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 38), Size = UDim2.new(1, 0, 1, -38),
        }, Content)

        local Tab = {
            Name = tabName, Button = TabBtn, Label = TabLabel, Indicator = Indicator, Content = Content,
            PageNav = PageNav, Pages = {}, CurrentPage = nil, Selected = false,
        }
        table.insert(Window.Tabs, Tab)

        TabBtn.MouseEnter:Connect(function()
            if not Tab.Selected then Tween(TabBtn, {BackgroundTransparency = 0.55}, 0.12) end
        end)
        TabBtn.MouseLeave:Connect(function()
            if not Tab.Selected then Tween(TabBtn, {BackgroundTransparency = 1}, 0.12) end
        end)
        TabBtn.MouseButton1Click:Connect(function()
            if isLocked and not IsWhitelisted() then
                Library:Notify({Title = "ACCESS DENIED", Description = "This tab is for whitelisted users only.", Color = Theme.Gold, Duration = 3})
                return
            end
            SelectTab(Tab)
        end)

        -- ======================================================== PAGE
        function Tab:CreatePage(pageName)
            local PageBtn = New("TextButton", {
                Text = pageName, Font = FONT_BOLD, TextSize = 12, TextColor3 = Theme.SubText,
                BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.new(0, 0, 1, 0), LayoutOrder = #Tab.Pages + 1,
            }, PageNav)
            Pad(PageBtn, 8, 0, 8, 0)
            local Underline = New("Frame", {
                BackgroundColor3 = Theme.Accent, Size = UDim2.new(0, 0, 0, 2),
                Position = UDim2.new(0.5, 0, 1, -2), AnchorPoint = Vector2.new(0.5, 1),
            }, PageBtn)
            Corner(Underline, 1)

            local Scroll = New("ScrollingFrame", {
                BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Visible = false,
                CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3,
                ScrollBarImageColor3 = Color3.fromRGB(72, 72, 88), ElasticBehavior = Enum.ElasticBehavior.Never,
                VerticalScrollBarInset = Enum.ScrollBarInset.None,
            }, PageContainer)
            Pad(Scroll, 8, 8, 10, 12)
            New("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8)}, Scroll)

            local FullHolder = New("Frame", {
                BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 1, Visible = false,
            }, Scroll)
            New("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8)}, FullHolder)

            local Columns = New("Frame", {
                BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 2,
            }, Scroll)
            local Left = New("Frame", {
                BackgroundTransparency = 1, Size = UDim2.new(0.5, -3, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            }, Columns)
            local Right = New("Frame", {
                BackgroundTransparency = 1, Size = UDim2.new(0.5, -3, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                Position = UDim2.new(0.5, 3, 0, 0),
            }, Columns)
            New("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8)}, Left)
            New("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8)}, Right)

            local Page = {Scroll = Scroll, Btn = PageBtn, Underline = Underline, NextLeft = true, Order = 0}
            table.insert(Tab.Pages, Page)

            PageBtn.MouseEnter:Connect(function()
                if Tab.CurrentPage ~= Page then Tween(PageBtn, {TextColor3 = Theme.Text}, 0.12) end
            end)
            PageBtn.MouseLeave:Connect(function()
                if Tab.CurrentPage ~= Page then Tween(PageBtn, {TextColor3 = Theme.SubText}, 0.12) end
            end)
            PageBtn.MouseButton1Click:Connect(function()
                SelectPage(Tab, Page)
                -- scroll the page strip so the pressed page is fully visible
                task.defer(function()
                    if not PageBtn.Parent then return end
                    local viewW = PageNav.AbsoluteWindowSize.X
                    local cur = PageNav.CanvasPosition.X
                    local left = PageBtn.AbsolutePosition.X - PageNav.AbsolutePosition.X + cur
                    local right = left + PageBtn.AbsoluteSize.X
                    local target = cur
                    if left < cur + 8 then target = left - 8
                    elseif right > cur + viewW - 8 then target = right - viewW + 8 end
                    local maxX = math.max(PageNav.AbsoluteCanvasSize.X - viewW, 0)
                    target = math.clamp(target, 0, maxX)
                    if math.abs(target - cur) > 1 then
                        Tween(PageNav, {CanvasPosition = Vector2.new(target, 0)}, 0.2)
                    end
                end)
            end)

            if #Tab.Pages == 1 and Window.CurrentTab == Tab then
                SelectPage(Tab, Page)
            end

            -- ==================================================== SECTION
            function Page:CreateSection(sectionName, side)
                local key = type(side) == "string" and side:lower() or nil
                local host
                if key == "full" then
                    FullHolder.Visible = true
                    host = FullHolder
                elseif key == "left" then
                    host = Left
                elseif key == "right" then
                    host = Right
                else
                    host = Page.NextLeft and Left or Right
                    Page.NextLeft = not Page.NextLeft
                end
                Page.Order = Page.Order + 1

                local Card = New("Frame", {
                    BackgroundColor3 = Theme.Card, Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = Page.Order,
                }, host)
                Corner(Card, 8)
                Stroke(Card, Theme.Stroke, 1, 0.3)
                Pad(Card, 6, 8, 6, 8)
                New("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6)}, Card)

                local Header = New("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 0}, Card)
                local HeaderBar = New("Frame", {
                    BackgroundColor3 = Theme.Accent, Size = UDim2.new(0, 3, 0, 12), Position = UDim2.new(0, 1, 0.5, -6),
                }, Header)
                Corner(HeaderBar, 2)
                New("TextLabel", {
                    Text = sectionName, Font = FONT_BOLD, TextSize = 13,
                    Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -12, 1, 0),
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                }, Header)

                table.insert(Window.AllCards, {Card = Card, Tab = Tab, Page = Page})

                local order = 0
                local function NextOrder()
                    order = order + 1
                    return order
                end
                local function Row(height)
                    local f = New("Frame", {
                        BackgroundColor3 = Theme.Element, Size = UDim2.new(1, 0, 0, height), LayoutOrder = NextOrder(),
                    }, Card)
                    Corner(f, 6)
                    return f
                end
                local function BuildInfo(config)
                    if config and config.Desc then
                        return {Title = config.Title, Description = config.Desc, Example = config.Example}
                    end
                    return nil
                end
                local function Self(a, b)
                    -- allow both obj.Set(v) and obj:Set(v)
                    if type(a) == "table" and rawget(a, "__isHandle") then return b end
                    return a
                end

                local Elements = {}

                -- ---------------------------------------------------- buttons
                local function BuildButton(name, onClick, infoData, copyMode, copyText)
                    local Btn = New("TextButton", {
                        Text = name, Font = FONT_MED, TextSize = 12,
                        BackgroundColor3 = Theme.Element, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = NextOrder(),
                    }, Card)
                    Corner(Btn, 6)
                    local BtnStroke = Stroke(Btn, Theme.Stroke, 1)
                    Pad(Btn, 10, 0, infoData and 28 or 10, 0)
                    local busy = false
                    Btn.MouseEnter:Connect(function()
                        Tween(Btn, {BackgroundColor3 = Theme.Hover}, 0.12)
                        Tween(BtnStroke, {Color = Theme.Accent}, 0.12)
                    end)
                    Btn.MouseLeave:Connect(function()
                        Tween(Btn, {BackgroundColor3 = Theme.Element}, 0.12)
                        Tween(BtnStroke, {Color = Theme.Stroke}, 0.12)
                    end)
                    Btn.MouseButton1Down:Connect(function()
                        Tween(Btn, {BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0.7}, 0.08)
                    end)
                    Btn.MouseButton1Up:Connect(function()
                        Tween(Btn, {BackgroundColor3 = Theme.Hover, BackgroundTransparency = 0}, 0.12)
                    end)
                    Btn.MouseButton1Click:Connect(function()
                        if copyMode then
                            if busy then return end
                            busy = true
                            SafeCopyToClipboard(copyText)
                            local old = Btn.Text
                            Btn.Text = "Copied to clipboard!"
                            Btn.TextColor3 = Theme.Accent
                            task.wait(1.4)
                            if Btn.Parent then
                                Btn.Text = old
                                Btn.TextColor3 = Theme.Text
                            end
                            busy = false
                        elseif onClick then
                            task.spawn(onClick)
                        end
                    end)
                    InfoIcon(Btn, UDim2.new(1, -22, 0.5, -8), infoData)
                    return Btn
                end

                function Elements:AddButton(name, callback, infoData)
                    BuildButton(name, callback, infoData, false)
                end

                function Elements:AddCopyButton(name, copyText, infoData)
                    BuildButton(name, nil, infoData, true, copyText)
                end

                -- ---------------------------------------------------- paragraph
                function Elements:AddParagraph(title, content, infoData)
                    local hasTitle = title ~= nil and title ~= ""
                    local Box = New("Frame", {
                        BackgroundColor3 = Theme.Inset, Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = NextOrder(),
                    }, Card)
                    Corner(Box, 6)
                    Stroke(Box, Theme.Stroke, 1, 0.25)
                    Pad(Box, 10, 8, infoData and 30 or 10, 9)
                    New("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4)}, Box)

                    local TitleLbl = New("TextLabel", {
                        Text = title or "", Font = FONT_BOLD, TextSize = 12, LayoutOrder = 1,
                        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
                        TextWrapped = true, Visible = hasTitle,
                    }, Box)
                    local ContentLbl = New("TextLabel", {
                        Text = content or "", TextSize = 11, TextColor3 = Theme.SubText, LayoutOrder = 2,
                        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
                        TextWrapped = true, LineHeight = 1.1, Visible = (content ~= nil and content ~= ""),
                    }, Box)
                    InfoIcon(Box, UDim2.new(1, -24, 0, 7), infoData)

                    local Handle = {__isHandle = true}
                    function Handle.SetTitle(a, b)
                        local t = Self(a, b)
                        t = t == nil and "" or tostring(t)
                        if TitleLbl.Text ~= t then TitleLbl.Text = t end
                        TitleLbl.Visible = (t ~= "")
                    end
                    function Handle.SetContent(a, b)
                        local c = Self(a, b)
                        c = c == nil and "" or tostring(c)
                        if ContentLbl.Text ~= c then ContentLbl.Text = c end
                        ContentLbl.Visible = (c ~= "")
                    end
                    return Handle
                end

                -- ---------------------------------------------------- toggle
                function Elements:AddToggle(name, default, callback, infoData)
                    local state = default == true
                    local disabled = false
                    local R = Row(32)
                    local Hit = New("TextButton", {Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0)}, R)
                    local Lbl = New("TextLabel", {
                        Text = name, Font = FONT_MED, TextSize = 12,
                        Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, infoData and -76 or -54, 1, 0),
                        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    }, R)
                    local Sw = MakeSwitch(R, UDim2.new(1, -40, 0.5, -8), state)
                    InfoIcon(R, UDim2.new(1, -62, 0.5, -8), infoData)

                    local function internalSet(a, b)
                        local val = Self(a, b) and true or false
                        if disabled and val then return end
                        state = val
                        Sw.Render(state)
                        if callback then callback(state) end
                    end

                    local function setDisabled(a, b)
                        local d = Self(a, b) and true or false
                        disabled = d
                        Sw.Lock.Visible = d
                        Tween(Lbl, {TextColor3 = d and Theme.Dim or Theme.Text}, 0.15)
                        Tween(Sw.Track, {BackgroundTransparency = d and 0.55 or 0}, 0.15)
                        Tween(R, {BackgroundTransparency = d and 0.4 or 0}, 0.15)
                    end

                    Hit.MouseEnter:Connect(function()
                        if not disabled then Tween(R, {BackgroundColor3 = Theme.Hover}, 0.12) end
                    end)
                    Hit.MouseLeave:Connect(function()
                        Tween(R, {BackgroundColor3 = Theme.Element}, 0.12)
                    end)
                    Hit.MouseButton1Click:Connect(function()
                        if disabled and not state then
                            -- blocked: quick red flash so the player sees it is locked
                            Sw.Track.BackgroundColor3 = Theme.Danger
                            Tween(Sw.Track, {BackgroundColor3 = Theme.Off}, 0.35)
                            return
                        end
                        internalSet(not state)
                    end)

                    if callback then callback(state) end
                    local Handle = {
                        __isHandle = true,
                        Set = internalSet, SetValue = internalSet,
                        Get = function() return state end,
                        SetDisabled = setDisabled,
                        IsDisabled = function() return disabled end,
                    }
                    Window.ConfigElements[name] = {Set = internalSet, Get = Handle.Get}
                    return Handle
                end

                -- ---------------------------------------------------- slider
                function Elements:AddSlider(name, min, max, default, callback, infoData, step)
                    min = tonumber(min) or 0
                    max = tonumber(max) or 100
                    if max <= min then max = min + 1 end
                    step = tonumber(step) or 1
                    local range = max - min

                    local function snap(v)
                        v = math.clamp(v, min, max)
                        if step > 0 then v = min + math.floor((v - min) / step + 0.5) * step end
                        v = math.clamp(v, min, max)
                        return tonumber(string.format("%.4f", v)) or v
                    end
                    local function fmt(v)
                        if v == math.floor(v) then return tostring(math.floor(v)) end
                        return tostring(v)
                    end

                    local val = snap(tonumber(default) or min)
                    local R = Row(46)
                    New("TextLabel", {
                        Text = name, Font = FONT_MED, TextSize = 12,
                        Position = UDim2.new(0, 10, 0, 5), Size = UDim2.new(1, infoData and -108 or -84, 0, 16),
                        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    }, R)
                    local ValBox = New("TextBox", {
                        Text = fmt(val), Font = FONT_BOLD, TextSize = 11, TextColor3 = Theme.Accent,
                        BackgroundColor3 = Theme.Inset, Size = UDim2.fromOffset(52, 18),
                        Position = UDim2.new(1, -62, 0, 4), ClearTextOnFocus = false,
                    }, R)
                    Corner(ValBox, 5)
                    InfoIcon(R, UDim2.new(1, -84, 0, 5), infoData)

                    local Track_ = New("Frame", {
                        BackgroundColor3 = Theme.Off, Size = UDim2.new(1, -20, 0, 6), Position = UDim2.new(0, 10, 0, 31),
                    }, R)
                    Corner(Track_, 3)
                    local Fill = New("Frame", {
                        BackgroundColor3 = Theme.Accent, Size = UDim2.new((val - min) / range, 0, 1, 0),
                    }, Track_)
                    Corner(Fill, 3)
                    local Knob = New("Frame", {
                        BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(12, 12),
                        Position = UDim2.new(1, -6, 0.5, -6), ZIndex = 2,
                    }, Fill)
                    Corner(Knob, 6)
                    local KnobStroke = Stroke(Knob, Theme.Accent, 2, 1)
                    local Hit = New("TextButton", {
                        Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, -12, 0, 24), Position = UDim2.new(0, 6, 0, 22),
                    }, R)

                    local dragging = false
                    local function render(v, instant)
                        local goal = UDim2.new((v - min) / range, 0, 1, 0)
                        if instant then Fill.Size = goal else Tween(Fill, {Size = goal}, 0.12) end
                        ValBox.Text = fmt(v)
                    end
                    local function apply(v, force)
                        v = snap(v)
                        if v == val and not force then return end
                        val = v
                        render(v, dragging)
                        if callback then callback(v) end
                    end
                    local function internalSet(a, b)
                        local v = tonumber(Self(a, b))
                        if v then apply(v, true) end
                    end

                    Dragger(Hit, function(pos, began)
                        if began then
                            dragging = true
                            Tween(KnobStroke, {Transparency = 0}, 0.1)
                        end
                        local pct = math.clamp((pos.X - Track_.AbsolutePosition.X) / math.max(Track_.AbsoluteSize.X, 1), 0, 1)
                        apply(min + range * pct)
                    end, function()
                        dragging = false
                        Tween(KnobStroke, {Transparency = 1}, 0.15)
                    end)

                    ValBox.FocusLost:Connect(function()
                        local n = tonumber(ValBox.Text)
                        if n then apply(n, true) else ValBox.Text = fmt(val) end
                    end)

                    if callback then callback(val) end
                    Window.ConfigElements[name] = {Set = internalSet, Get = function() return val end}
                    return {__isHandle = true, Set = internalSet, SetValue = internalSet, Get = function() return val end}
                end

                -- ---------------------------------------------------- dropdown
                function Elements:AddDropdown(name, options, isMulti, default, callback, infoData)
                    options = type(options) == "table" and options or {}
                    local selected
                    if isMulti then
                        selected = {}
                        if type(default) == "table" then
                            for _, v in ipairs(default) do table.insert(selected, v) end
                        end
                    else
                        selected = default
                        if selected == nil then selected = options[1] end
                    end

                    local HEAD, ITEM = 54, 26
                    local dropped = false
                    local Handle = {}
                    local buttons = {}

                    local R = New("Frame", {
                        BackgroundColor3 = Theme.Element, Size = UDim2.new(1, 0, 0, HEAD),
                        ClipsDescendants = true, LayoutOrder = NextOrder(),
                    }, Card)
                    Corner(R, 6)
                    New("TextLabel", {
                        Text = name, TextSize = 11, TextColor3 = Theme.SubText,
                        Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, infoData and -40 or -20, 0, 14),
                        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    }, R)
                    InfoIcon(R, UDim2.new(1, -26, 0, 5), infoData)

                    local MainBtn = New("TextButton", {
                        Text = "", BackgroundColor3 = Theme.Inset,
                        Position = UDim2.new(0, 8, 0, 23), Size = UDim2.new(1, -16, 0, 25),
                    }, R)
                    Corner(MainBtn, 6)
                    local MainStroke = Stroke(MainBtn, Theme.Stroke, 1)
                    local ValueLbl = New("TextLabel", {
                        Text = "", Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -30, 1, 0),
                        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    }, MainBtn)
                    local Arrow = New("TextLabel", {
                        Text = "▼", TextSize = 8, TextColor3 = Theme.SubText,
                        Size = UDim2.fromOffset(16, 25), Position = UDim2.new(1, -20, 0, 0),
                    }, MainBtn)

                    local SearchBox = New("TextBox", {
                        BackgroundColor3 = Theme.Inset, PlaceholderText = "Search...", PlaceholderColor3 = Theme.Dim,
                        Text = "", Position = UDim2.new(0, 8, 0, HEAD), Size = UDim2.new(1, -16, 0, 24),
                        TextXAlignment = Enum.TextXAlignment.Left, Visible = false,
                    }, R)
                    Corner(SearchBox, 6)
                    Pad(SearchBox, 8, 0, 6, 0)
                    Stroke(SearchBox, Theme.Stroke, 1)

                    local List = New("ScrollingFrame", {
                        BackgroundColor3 = Theme.Inset, Position = UDim2.new(0, 8, 0, HEAD), Size = UDim2.new(1, -16, 0, 30),
                        CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
                        ScrollBarThickness = 2, ScrollBarImageColor3 = Color3.fromRGB(80, 80, 96),
                        ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
                    }, R)
                    Corner(List, 6)
                    Pad(List, 2, 2, 2, 2)
                    New("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 0)}, List)

                    local function isSel(opt)
                        if isMulti then return table.find(selected, opt) ~= nil end
                        return selected == opt
                    end
                    local function displayText()
                        if isMulti then
                            if #selected == 0 then return "None selected" end
                            local t = {}
                            for _, v in ipairs(selected) do t[#t + 1] = tostring(v) end
                            return table.concat(t, ", ")
                        end
                        return selected ~= nil and tostring(selected) or "Select..."
                    end
                    local function paint()
                        ValueLbl.Text = displayText()
                        local empty = (isMulti and #selected == 0) or (not isMulti and selected == nil)
                        ValueLbl.TextColor3 = empty and Theme.Dim or Theme.Text
                        for _, b in ipairs(buttons) do
                            local on = isSel(b.value)
                            b.btn.BackgroundColor3 = on and Theme.Accent or Theme.Hover
                            b.btn.BackgroundTransparency = on and 0.85 or 1
                            b.mark.BackgroundTransparency = on and 0 or 1
                            Tween(b.label, {TextColor3 = on and Theme.Text or Theme.SubText}, 0.12)
                        end
                    end
                    local function fire()
                        if not callback then return end
                        if isMulti then
                            local copy = {}
                            for i, v in ipairs(selected) do copy[i] = v end
                            callback(copy)
                        else
                            callback(selected)
                        end
                    end
                    local function metrics()
                        local count = #options
                        local hasSearch = count > 7
                        local listH = math.max(math.min(count, 6) * ITEM + 4, 30)
                        local searchH = hasSearch and 28 or 0
                        return hasSearch, searchH, listH, HEAD + searchH + listH + 8
                    end
                    local function layout()
                        local hasSearch, searchH, listH, openH = metrics()
                        SearchBox.Visible = hasSearch
                        List.Position = UDim2.new(0, 8, 0, HEAD + searchH)
                        List.Size = UDim2.new(1, -16, 0, listH)
                        if dropped then Tween(R, {Size = UDim2.new(1, 0, 0, openH)}, 0.18) end
                    end
                    local function close()
                        dropped = false
                        Tween(Arrow, {Rotation = 0}, 0.18)
                        Tween(MainStroke, {Color = Theme.Stroke}, 0.15)
                        Tween(R, {Size = UDim2.new(1, 0, 0, HEAD)}, 0.18)
                    end
                    local function choose(opt)
                        if isMulti then
                            local idx = table.find(selected, opt)
                            if idx then table.remove(selected, idx) else table.insert(selected, opt) end
                        else
                            selected = opt
                            close()
                        end
                        paint()
                        fire()
                    end
                    local function render()
                        for _, b in ipairs(buttons) do b.btn:Destroy() end
                        table.clear(buttons)
                        for i, opt in ipairs(options) do
                            local B = New("TextButton", {
                                Text = "", BackgroundColor3 = Theme.Hover, BackgroundTransparency = 1,
                                Size = UDim2.new(1, 0, 0, ITEM), LayoutOrder = i,
                            }, List)
                            Corner(B, 5)
                            local Mark = New("Frame", {
                                BackgroundColor3 = Theme.Accent, BackgroundTransparency = 1,
                                Size = UDim2.fromOffset(3, 12), Position = UDim2.new(0, 3, 0.5, -6),
                            }, B)
                            Corner(Mark, 2)
                            local L = New("TextLabel", {
                                Text = tostring(opt), TextColor3 = Theme.SubText,
                                Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -16, 1, 0),
                                TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                            }, B)
                            buttons[#buttons + 1] = {btn = B, label = L, mark = Mark, value = opt}
                            B.MouseEnter:Connect(function()
                                if not isSel(opt) then Tween(B, {BackgroundTransparency = 0.35}, 0.1) end
                            end)
                            B.MouseLeave:Connect(function()
                                if not isSel(opt) then Tween(B, {BackgroundTransparency = 1}, 0.1) end
                            end)
                            B.MouseButton1Click:Connect(function() choose(opt) end)
                        end
                        paint()
                        layout()
                    end

                    MainBtn.MouseEnter:Connect(function()
                        if not dropped then Tween(MainStroke, {Color = Theme.Dim}, 0.12) end
                    end)
                    MainBtn.MouseLeave:Connect(function()
                        if not dropped then Tween(MainStroke, {Color = Theme.Stroke}, 0.12) end
                    end)
                    MainBtn.MouseButton1Click:Connect(function()
                        if dropped then
                            close()
                        else
                            dropped = true
                            SearchBox.Text = ""
                            Tween(Arrow, {Rotation = 180}, 0.18)
                            Tween(MainStroke, {Color = Theme.Accent}, 0.15)
                            local _, _, _, openH = metrics()
                            Tween(R, {Size = UDim2.new(1, 0, 0, openH)}, 0.2)
                        end
                    end)
                    SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
                        local q = SearchBox.Text:lower()
                        for _, b in ipairs(buttons) do
                            b.btn.Visible = (q == "" or string.find(b.label.Text:lower(), q, 1, true) ~= nil)
                        end
                    end)

                    local function internalSet(a, b)
                        local v = a
                        if a == Handle then v = b end
                        if isMulti then
                            selected = {}
                            if type(v) == "table" then
                                for _, x in ipairs(v) do selected[#selected + 1] = x end
                            end
                        else
                            selected = v
                        end
                        paint()
                        fire()
                    end

                    local function refresh(a, b, c)
                        local newOptions, preserve
                        if a == Handle then newOptions, preserve = b, c else newOptions, preserve = a, b end
                        newOptions = type(newOptions) == "table" and newOptions or options
                        if preserve == nil then preserve = true end
                        options = newOptions
                        if isMulti then
                            if preserve then
                                local kept = {}
                                for _, v in ipairs(selected) do
                                    if table.find(options, v) then kept[#kept + 1] = v end
                                end
                                selected = kept
                            else
                                selected = {}
                            end
                        else
                            if not (preserve and selected ~= nil and table.find(options, selected)) then
                                selected = options[1]
                            end
                        end
                        render()
                        fire()
                    end

                    local function getValue()
                        if isMulti then
                            local copy = {}
                            for i, v in ipairs(selected) do copy[i] = v end
                            return copy
                        end
                        return selected
                    end

                    render()
                    fire()
                    Window.ConfigElements[name] = {Set = internalSet, Get = getValue}
                    Handle.Refresh = refresh
                    Handle.RefreshOptions = refresh
                    Handle.SetOptions = refresh
                    Handle.Set = internalSet
                    Handle.Get = getValue
                    return Handle
                end

                -- ---------------------------------------------------- textbox
                function Elements:AddTextbox(name, placeholder, default, callback, infoData)
                    local R = Row(54)
                    New("TextLabel", {
                        Text = name, TextSize = 11, TextColor3 = Theme.SubText,
                        Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, infoData and -40 or -20, 0, 14),
                        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    }, R)
                    InfoIcon(R, UDim2.new(1, -26, 0, 5), infoData)
                    local Input = New("TextBox", {
                        Text = default ~= nil and tostring(default) or "",
                        PlaceholderText = placeholder or "Type here...", PlaceholderColor3 = Theme.Dim,
                        BackgroundColor3 = Theme.Inset, Position = UDim2.new(0, 8, 0, 23), Size = UDim2.new(1, -16, 0, 25),
                        TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
                    }, R)
                    Corner(Input, 6)
                    Pad(Input, 10, 0, 8, 0)
                    local InputStroke = Stroke(Input, Theme.Stroke, 1)
                    Input.Focused:Connect(function() Tween(InputStroke, {Color = Theme.Accent}, 0.15) end)

                    local function internalSet(a, b)
                        local v = Self(a, b)
                        v = v == nil and "" or tostring(v)
                        Input.Text = v
                        if callback then callback(v) end
                    end
                    Input.FocusLost:Connect(function()
                        Tween(InputStroke, {Color = Theme.Stroke}, 0.15)
                        if callback then callback(Input.Text) end
                    end)
                    if callback then callback(Input.Text) end
                    Window.ConfigElements[name] = {Set = internalSet, Get = function() return Input.Text end}
                    return {__isHandle = true, Set = internalSet, Get = function() return Input.Text end}
                end

                -- ---------------------------------------------------- color picker
                function Elements:AddColorPicker(name, defaultColor, callback, infoData)
                    local color = Color3.new(1, 1, 1)
                    if typeof(defaultColor) == "Color3" then
                        color = defaultColor
                    elseif type(defaultColor) == "string" then
                        local okHex, cHex = pcall(function() return Color3.fromHex(defaultColor) end)
                        if okHex then color = cHex end
                    end
                    local h, s, v = color:ToHSV()
                    local PANEL = 130
                    local dropped = false

                    local R = New("Frame", {
                        BackgroundColor3 = Theme.Element, Size = UDim2.new(1, 0, 0, 32),
                        ClipsDescendants = true, LayoutOrder = NextOrder(),
                    }, Card)
                    Corner(R, 6)
                    local Head = New("TextButton", {Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32)}, R)
                    New("TextLabel", {
                        Text = name, Font = FONT_MED, Position = UDim2.new(0, 10, 0, 0),
                        Size = UDim2.new(1, infoData and -88 or -66, 0, 32),
                        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    }, R)
                    local Swatch = New("Frame", {
                        BackgroundColor3 = color, Size = UDim2.fromOffset(30, 16), Position = UDim2.new(1, -40, 0, 8),
                    }, R)
                    Corner(Swatch, 4)
                    Stroke(Swatch, Color3.new(1, 1, 1), 1, 0.8)
                    InfoIcon(R, UDim2.new(1, -66, 0, 8), infoData)

                    local Panel = New("Frame", {BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 32), Size = UDim2.new(1, 0, 0, PANEL)}, R)

                    local SV = New("TextButton", {
                        Text = "", BackgroundColor3 = Color3.fromHSV(h, 1, 1),
                        Position = UDim2.new(0, 8, 0, 2), Size = UDim2.new(1, -34, 0, 94),
                    }, Panel)
                    Corner(SV, 5)
                    local White = New("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 1, 0)}, SV)
                    Corner(White, 5)
                    New("UIGradient", {Transparency = NumberSequence.new(0, 1)}, White)
                    local Black = New("Frame", {BackgroundColor3 = Color3.new(0, 0, 0), Size = UDim2.new(1, 0, 1, 0)}, SV)
                    Corner(Black, 5)
                    New("UIGradient", {Rotation = 90, Transparency = NumberSequence.new(1, 0)}, Black)
                    local SVCursor = New("Frame", {
                        BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(10, 10),
                        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(s, 0, 1 - v, 0), ZIndex = 3,
                    }, SV)
                    Corner(SVCursor, 5)
                    Stroke(SVCursor, Color3.new(0, 0, 0), 1.5)

                    local HueBar = New("TextButton", {
                        Text = "", BackgroundColor3 = Color3.new(1, 1, 1),
                        Position = UDim2.new(1, -22, 0, 2), Size = UDim2.fromOffset(14, 94),
                    }, Panel)
                    Corner(HueBar, 5)
                    local hueKeys = {}
                    for i = 0, 6 do
                        hueKeys[#hueKeys + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(math.min(i / 6, 0.9999), 1, 1))
                    end
                    New("UIGradient", {Rotation = 90, Color = ColorSequence.new(hueKeys)}, HueBar)
                    local HueCursor = New("Frame", {
                        BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 4, 0, 5),
                        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, h, 0), ZIndex = 3,
                    }, HueBar)
                    Corner(HueCursor, 2)
                    Stroke(HueCursor, Color3.new(0, 0, 0), 1.5)

                    local Hex = New("TextBox", {
                        Text = "", Font = FONT_MED, BackgroundColor3 = Theme.Inset,
                        Position = UDim2.new(0, 8, 0, 100), Size = UDim2.new(1, -16, 0, 24),
                    }, Panel)
                    Corner(Hex, 6)
                    Stroke(Hex, Theme.Stroke, 1)

                    local function refresh(fire)
                        color = Color3.fromHSV(h, s, v)
                        Swatch.BackgroundColor3 = color
                        SV.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                        SVCursor.Position = UDim2.new(s, 0, 1 - v, 0)
                        HueCursor.Position = UDim2.new(0.5, 0, h, 0)
                        if not Hex:IsFocused() then Hex.Text = "#" .. color:ToHex():upper() end
                        if fire and callback then callback(color) end
                    end

                    local function internalSet(a, b)
                        local val = Self(a, b)
                        local c
                        if typeof(val) == "Color3" then
                            c = val
                        elseif type(val) == "string" then
                            local ok, parsed = pcall(function() return Color3.fromHex(val) end)
                            if ok then c = parsed end
                        end
                        if c then
                            h, s, v = c:ToHSV()
                            refresh(true)
                        end
                    end

                    Dragger(SV, function(pos)
                        s = math.clamp((pos.X - SV.AbsolutePosition.X) / math.max(SV.AbsoluteSize.X, 1), 0, 1)
                        v = 1 - math.clamp((pos.Y - SV.AbsolutePosition.Y) / math.max(SV.AbsoluteSize.Y, 1), 0, 1)
                        refresh(true)
                    end)
                    Dragger(HueBar, function(pos)
                        h = math.clamp((pos.Y - HueBar.AbsolutePosition.Y) / math.max(HueBar.AbsoluteSize.Y, 1), 0, 0.9999)
                        refresh(true)
                    end)
                    Hex.FocusLost:Connect(function()
                        local txt = Hex.Text:gsub("#", ""):gsub("%s", "")
                        if txt:match("^%x%x%x%x%x%x$") then
                            local c = Color3.fromHex(txt)
                            h, s, v = c:ToHSV()
                            refresh(true)
                        else
                            refresh(false)
                        end
                    end)

                    Head.MouseEnter:Connect(function() Tween(R, {BackgroundColor3 = Theme.Hover}, 0.12) end)
                    Head.MouseLeave:Connect(function() Tween(R, {BackgroundColor3 = Theme.Element}, 0.12) end)
                    Head.MouseButton1Click:Connect(function()
                        dropped = not dropped
                        Tween(R, {Size = UDim2.new(1, 0, 0, dropped and (32 + PANEL) or 32)}, 0.2)
                    end)

                    refresh(false)
                    if callback then callback(color) end
                    Window.ConfigElements[name] = {Set = internalSet, Get = function() return color:ToHex() end}
                    return {__isHandle = true, Set = internalSet, Get = function() return color end}
                end

                -- ---------------------------------------------------- config manager
                function Elements:AddConfigManager(folderName)
                    folderName = folderName or SaveManager.Folder
                    if not _isfolder(folderName) then _makefolder(folderName) end

                    local function ReadAuto()
                        local ok, raw = pcall(function() return _readfile(folderName .. "/autoload.json") end)
                        if ok and raw and raw ~= "" then
                            local okD, data = pcall(function() return HttpService:JSONDecode(raw) end)
                            if okD and type(data) == "table" then return data end
                        end
                        return {Enabled = false, Path = nil}
                    end
                    local function WriteAuto(data)
                        if not _isfolder(folderName) then _makefolder(folderName) end
                        local ok, enc = pcall(function() return HttpService:JSONEncode(data) end)
                        if ok then _writefile(folderName .. "/autoload.json", enc) end
                    end
                    local function CleanName(text)
                        local cleaned = tostring(text or ""):gsub('[\\/:*?"<>|]', ""):gsub("^%s+", ""):gsub("%s+$", "")
                        return cleaned
                    end
                    local function SmallButton(parent, text, color, props)
                        local b = New("TextButton", {
                            Text = text, Font = FONT_BOLD, TextSize = 11, TextColor3 = Color3.new(1, 1, 1),
                            BackgroundColor3 = color,
                        }, parent)
                        for k, val in pairs(props or {}) do b[k] = val end
                        Corner(b, 6)
                        b.MouseEnter:Connect(function() Tween(b, {BackgroundTransparency = 0.18}, 0.1) end)
                        b.MouseLeave:Connect(function() Tween(b, {BackgroundTransparency = 0}, 0.1) end)
                        return b
                    end
                    local function InputBox(parent, placeholder, props)
                        local t = New("TextBox", {
                            BackgroundColor3 = Theme.Inset, PlaceholderText = placeholder, PlaceholderColor3 = Theme.Dim,
                            Text = "", TextXAlignment = Enum.TextXAlignment.Left,
                        }, parent)
                        for k, val in pairs(props or {}) do t[k] = val end
                        Corner(t, 6)
                        Pad(t, 10, 0, 8, 0)
                        local st = Stroke(t, Theme.Stroke, 1)
                        t.Focused:Connect(function() Tween(st, {Color = Theme.Accent}, 0.15) end)
                        t.FocusLost:Connect(function() Tween(st, {Color = Theme.Stroke}, 0.15) end)
                        return t
                    end

                    local Wrap = New("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 244), LayoutOrder = NextOrder()}, Card)

                    local Search = InputBox(Wrap, "Search saves...", {Size = UDim2.new(1, 0, 0, 28)})
                    InfoIcon(Wrap, UDim2.new(1, -22, 0, 6), {
                        Title = "Saves Manager",
                        Description = "Create Save: type a name and press 'Create Save'. Every save gets its own file, so the same name never overwrites an older save.\n\n" ..
                            "Load: press 'Load' on a row.\n" ..
                            "Star: marks the save that is loaded automatically when 'Auto Load' is ON.\n" ..
                            "Edit: press 'Edit', change the name, then 'Save Edit'. The old file is replaced by your CURRENT settings under the new name.\n" ..
                            "Delete Mode: press it, tap the saves you want to remove (they turn red), then 'Delete Selected'.\n" ..
                            "Cancel backs out of Edit / Delete without changing anything.",
                    })

                    local Monitor = New("ScrollingFrame", {
                        BackgroundColor3 = Theme.Inset, Position = UDim2.new(0, 0, 0, 34), Size = UDim2.new(1, 0, 0, 104),
                        CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
                        ScrollBarThickness = 2, ScrollBarImageColor3 = Color3.fromRGB(80, 80, 96),
                        ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
                    }, Wrap)
                    Corner(Monitor, 6)
                    Stroke(Monitor, Theme.Stroke, 1, 0.2)
                    Pad(Monitor, 4, 4, 4, 4)
                    New("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4)}, Monitor)
                    local EmptyLbl = New("TextLabel", {
                        Text = "No saves yet - create one below", TextColor3 = Theme.Dim, TextSize = 11,
                        Size = UDim2.new(1, 0, 0, 90), Visible = false,
                    }, Monitor)

                    local AutoRow = New("Frame", {
                        BackgroundColor3 = Theme.Element, Position = UDim2.new(0, 0, 0, 144), Size = UDim2.new(1, 0, 0, 28),
                    }, Wrap)
                    Corner(AutoRow, 6)
                    local AutoHit = New("TextButton", {Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0)}, AutoRow)
                    New("TextLabel", {
                        Text = "Auto Load (starred save)", Font = FONT_MED, Position = UDim2.new(0, 10, 0, 0),
                        Size = UDim2.new(1, -60, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    }, AutoRow)
                    local autoState = ReadAuto().Enabled == true
                    local AutoSw = MakeSwitch(AutoRow, UDim2.new(1, -40, 0.5, -8), autoState)
                    AutoHit.MouseButton1Click:Connect(function()
                        autoState = not autoState
                        AutoSw.Render(autoState)
                        local data = ReadAuto()
                        data.Enabled = autoState
                        WriteAuto(data)
                    end)

                    local NameBox = InputBox(Wrap, "Enter save name...", {Position = UDim2.new(0, 0, 0, 178), Size = UDim2.new(1, 0, 0, 28)})
                    local CreateBtn = SmallButton(Wrap, "Create Save", Theme.Accent, {
                        Position = UDim2.new(0, 0, 0, 212), Size = UDim2.new(0.5, -3, 0, 28),
                    })
                    local DeleteBtn = SmallButton(Wrap, "Delete Mode", Theme.Off, {
                        Position = UDim2.new(0.5, 3, 0, 212), Size = UDim2.new(0.5, -3, 0, 28),
                    })
                    local ActionArea = New("Frame", {
                        BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 212), Size = UDim2.new(1, 0, 0, 28), Visible = false,
                    }, Wrap)
                    local ConfirmBtn = SmallButton(ActionArea, "Confirm", Theme.Accent, {Size = UDim2.new(0.5, -3, 1, 0)})
                    local CancelBtn = SmallButton(ActionArea, "Cancel", Theme.Off, {
                        Size = UDim2.new(0.5, -3, 1, 0), Position = UDim2.new(0.5, 3, 0, 0),
                    })

                    local deleteMode, editMode = false, false
                    local selectedForDelete = {}
                    local editTarget = ""
                    local RefreshMonitor

                    local function ResetModes()
                        deleteMode, editMode, editTarget = false, false, ""
                        ActionArea.Visible = false
                        CreateBtn.Visible = true
                        DeleteBtn.Visible = true
                    end

                    local function ExecuteSave(saveName)
                        local payload = {}
                        for k, el in pairs(Window.ConfigElements) do
                            if el.Get then
                                local ok, val = pcall(el.Get)
                                if ok then payload[k] = val end
                            end
                        end
                        local ok, enc = pcall(function() return HttpService:JSONEncode(payload) end)
                        if not ok then
                            Library:Notify({Title = "Save failed", Description = "Could not encode your settings.", Color = Theme.Danger})
                            return nil
                        end
                        local finalPath = folderName .. "/" .. saveName .. "_" .. tostring(math.floor(tick())) .. ".json"
                        _writefile(finalPath, enc)
                        RefreshMonitor()
                        Library:Notify({Title = "Saved", Description = "Config [" .. saveName .. "] saved."})
                        return finalPath
                    end

                    RefreshMonitor = function()
                        for _, child in ipairs(Monitor:GetChildren()) do
                            if child:IsA("Frame") then child:Destroy() end
                        end
                        selectedForDelete = {}
                        local currentAuto = ReadAuto().Path
                        local okList, files = pcall(_listfiles, folderName)
                        if not okList or type(files) ~= "table" then files = {} end
                        table.sort(files)
                        local count = 0
                        for _, filepath in ipairs(files) do
                            local rawName = filepath:match("([^/\\]+)%.json$")
                            if rawName and not IsAutoloadFile(filepath) then
                                count = count + 1
                                local display = rawName:gsub("_%d+%.%d+$", ""):gsub("_%d+$", "")
                                local isAuto = (currentAuto == filepath)

                                local Row_ = New("Frame", {
                                    BackgroundColor3 = Theme.Element, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = count,
                                }, Monitor)
                                Corner(Row_, 6)
                                New("TextLabel", {
                                    Text = display, Font = FONT_MED, Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -124, 1, 0),
                                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                                }, Row_)
                                local Mask = New("TextButton", {
                                    Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, -120, 1, 0), ZIndex = 2,
                                }, Row_)
                                local Star = New("TextButton", {
                                    Text = isAuto and "★" or "☆", Font = FONT_BOLD, TextSize = 14,
                                    TextColor3 = isAuto and Theme.Gold or Theme.SubText, BackgroundTransparency = 1,
                                    Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, -118, 0.5, -11), ZIndex = 3,
                                }, Row_)
                                local LoadBtn = SmallButton(Row_, "Load", Theme.Accent, {
                                    TextSize = 10, Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -92, 0.5, -10), ZIndex = 3,
                                })
                                local EditBtn = SmallButton(Row_, "Edit", Theme.Off, {
                                    TextSize = 10, Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -48, 0.5, -10), ZIndex = 3,
                                })

                                Mask.MouseButton1Click:Connect(function()
                                    if not deleteMode then return end
                                    if selectedForDelete[filepath] then
                                        selectedForDelete[filepath] = nil
                                        Tween(Row_, {BackgroundColor3 = Theme.Element}, 0.15)
                                    else
                                        selectedForDelete[filepath] = true
                                        Tween(Row_, {BackgroundColor3 = Theme.Danger}, 0.15)
                                    end
                                end)
                                Star.MouseButton1Click:Connect(function()
                                    if deleteMode or editMode then return end
                                    local data = ReadAuto()
                                    if isAuto then
                                        data.Path = nil
                                        WriteAuto(data)
                                        Library:Notify({Title = "Auto Load cleared", Description = display .. " is no longer the Auto Load save."})
                                    else
                                        data.Path = filepath
                                        WriteAuto(data)
                                        Library:Notify({Title = "Auto Load set", Description = display .. " will load automatically when Auto Load is ON."})
                                    end
                                    RefreshMonitor()
                                end)
                                LoadBtn.MouseButton1Click:Connect(function()
                                    if deleteMode or editMode then return end
                                    local ok, data = pcall(function() return HttpService:JSONDecode(_readfile(filepath)) end)
                                    if ok and type(data) == "table" then
                                        ApplyConfigData(Window, data, "Saves Manager")
                                        Library:Notify({Title = "Loaded", Description = "Loaded " .. display})
                                    else
                                        Library:Notify({Title = "Load failed", Description = "Could not read " .. display, Color = Theme.Danger})
                                    end
                                end)
                                EditBtn.MouseButton1Click:Connect(function()
                                    if deleteMode then return end
                                    editMode = true
                                    editTarget = filepath
                                    NameBox.Text = display
                                    CreateBtn.Visible = false
                                    DeleteBtn.Visible = false
                                    ActionArea.Visible = true
                                    ConfirmBtn.Text = "Save Edit"
                                    ConfirmBtn.BackgroundColor3 = Theme.Accent
                                end)
                            end
                        end
                        EmptyLbl.Visible = (count == 0)
                    end

                    CreateBtn.MouseButton1Click:Connect(function()
                        local name_ = CleanName(NameBox.Text)
                        if name_ == "" then
                            Library:Notify({Title = "Name needed", Description = "Type a name for your save first.", Color = Theme.Gold})
                            return
                        end
                        ExecuteSave(name_)
                        NameBox.Text = ""
                    end)
                    DeleteBtn.MouseButton1Click:Connect(function()
                        if editMode then return end
                        deleteMode = true
                        CreateBtn.Visible = false
                        DeleteBtn.Visible = false
                        ActionArea.Visible = true
                        ConfirmBtn.Text = "Delete Selected"
                        ConfirmBtn.BackgroundColor3 = Theme.Danger
                    end)
                    CancelBtn.MouseButton1Click:Connect(function()
                        ResetModes()
                        NameBox.Text = ""
                        RefreshMonitor()
                    end)
                    ConfirmBtn.MouseButton1Click:Connect(function()
                        if deleteMode then
                            if next(selectedForDelete) == nil then
                                Library:Notify({Title = "Nothing selected", Description = "Tap the saves you want to delete first.", Color = Theme.Gold})
                                return
                            end
                            OpenModal("Delete selected saves?", "These saves will be removed permanently.", nil, "Delete", function()
                                local auto = ReadAuto()
                                local autoCleared = false
                                for file in pairs(selectedForDelete) do
                                    pcall(function() _delfile(file) end)
                                    if auto.Path == file then
                                        auto.Path = nil
                                        auto.Enabled = false
                                        autoCleared = true
                                    end
                                end
                                if autoCleared then
                                    WriteAuto(auto)
                                    autoState = false
                                    AutoSw.Render(false)
                                end
                                ResetModes()
                                RefreshMonitor()
                                Library:Notify({Title = "Deleted", Description = "Selected saves were removed."})
                            end, true)
                        elseif editMode then
                            local newName = CleanName(NameBox.Text)
                            if newName == "" then
                                Library:Notify({Title = "Name needed", Description = "Type the new name first.", Color = Theme.Gold})
                                return
                            end
                            local oldPath = editTarget
                            pcall(function() _delfile(oldPath) end)
                            local newPath = ExecuteSave(newName)
                            local auto = ReadAuto()
                            if newPath and auto.Path == oldPath then
                                auto.Path = newPath
                                WriteAuto(auto)
                            end
                            ResetModes()
                            NameBox.Text = ""
                            RefreshMonitor()
                        end
                    end)
                    Search:GetPropertyChangedSignal("Text"):Connect(function()
                        local q = Search.Text:lower()
                        for _, child in ipairs(Monitor:GetChildren()) do
                            if child:IsA("Frame") then
                                local lbl = child:FindFirstChildOfClass("TextLabel")
                                if lbl then child.Visible = (q == "" or string.find(lbl.Text:lower(), q, 1, true) ~= nil) end
                            end
                        end
                    end)

                    RefreshMonitor()
                end

                -- ---------------------------------------------------- config-table wrappers
                function Elements:Button(config)
                    config = config or {}
                    return self:AddButton(config.Title, config.Callback, BuildInfo(config))
                end
                function Elements:CopyButton(config)
                    config = config or {}
                    return self:AddCopyButton(config.Title, config.Text or config.Copy or config.Value, BuildInfo(config))
                end
                function Elements:Paragraph(config)
                    config = config or {}
                    return self:AddParagraph(config.Title, config.Content, BuildInfo(config))
                end
                function Elements:Toggle(config)
                    config = config or {}
                    return self:AddToggle(config.Title, config.Value, config.Callback, BuildInfo(config))
                end
                function Elements:Slider(config)
                    config = config or {}
                    return self:AddSlider(config.Title, config.Min, config.Max, config.Value, config.Callback, BuildInfo(config), config.Step)
                end
                function Elements:Dropdown(config)
                    config = config or {}
                    return self:AddDropdown(config.Title, config.Options, config.Multi, config.Value, config.Callback, BuildInfo(config))
                end
                function Elements:Textbox(config)
                    config = config or {}
                    return self:AddTextbox(config.Title, config.Placeholder, config.Value, config.Callback, BuildInfo(config))
                end
                function Elements:ColorPicker(config)
                    config = config or {}
                    return self:AddColorPicker(config.Title, config.Value, config.Callback, BuildInfo(config))
                end
                function Elements:ConfigManager(config)
                    config = config or {}
                    return self:AddConfigManager(config.Folder)
                end

                return Elements
            end -- Page:CreateSection

            return Page
        end -- Tab:CreatePage

        if isDefault or (#Window.Tabs == 1 and not isLocked) then
            SelectTab(Tab)
        end
        return Tab
    end -- Window:CreateTab

    -- ------------------------------------------------------------ open animation
    Scaler.Scale = BaseScale() * 0.93
    Tween(Scaler, {Scale = BaseScale()}, 0.35, Enum.EasingStyle.Quint)
    Tween(Root, {GroupTransparency = 0}, 0.25)

    Library.SaveManager.Window = Window
    return Window
end

return Library
