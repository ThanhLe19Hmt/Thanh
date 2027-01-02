-- NeoHub | Rise Piece : Auto Farm Level + ESP
local env = (type(getgenv) == "function" and getgenv()) or _G
if env.RiseStop then env.RiseStop() end

---------------------------------------------------------------- UI (MarvenRiz library, embedded)
local Library = (function()
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")

local Library = {
    WhitelistedUsers = {} 
}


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


local function Create(className, properties)
    local instance = Instance.new(className)
    
    if className == "TextBox" then
        instance.Text = ""
    end

    -- without this, strokes on buttons outline the text instead of the box
    if className == "UIStroke" then
        instance.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    end

    for k, v in pairs(properties or {}) do
        instance[k] = v
    end
    
    if (className == "TextLabel" or className == "TextButton" or className == "TextBox") then
        if properties.TextSize and properties.RichText ~= true then
            instance.TextScaled = true
            local constraint = Instance.new("UITextSizeConstraint")
            constraint.MaxTextSize = properties.TextSize
            constraint.MinTextSize = 6
            constraint.Parent = instance
        end
    end
    
    return instance
end


local function IsAutoloadFile(filepath)
    if type(filepath) ~= "string" then return false end
    local lower = filepath:lower()
    return lower:sub(-13) == "autoload.json"
end

local function BuildSearchIndex(card)
    local parts = {}
    for _, desc in ipairs(card:GetDescendants()) do
        if desc:IsA("TextLabel") or desc:IsA("TextButton") or desc:IsA("TextBox") then
            if desc.Text and desc.Text ~= "" then
                table.insert(parts, desc.Text:lower())
            end
        end
    end
    return table.concat(parts, " ")
end


local function Tween(instance, properties, duration)
    duration = duration or 0.25
    local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    local tween = TweenService:Create(instance, tweenInfo, properties)
    tween:Play()
    return tween
end

local function AddBounce(button, scaleFactor)
    scaleFactor = scaleFactor or 0.96
    local scaleObj = button:FindFirstChild("UIScale") or Create("UIScale", {Parent = button, Scale = 1})
    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            Tween(scaleObj, {Scale = scaleFactor}, 0.15)
        end
    end)
    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            Tween(scaleObj, {Scale = 1}, 0.15)
        end
    end)
    button.MouseLeave:Connect(function()
        Tween(scaleObj, {Scale = 1}, 0.15)
    end)
end

local function MakeDraggable(topbar, object)
    topbar.Active = true
    object.Active = true
    local dragging, dragInput, dragStart, startPos
    
    topbar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = object.Position
            
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    
    topbar.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            Tween(object, {Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)}, 0.08)
        end
    end)
end

local AccentColor = Color3.fromRGB(40, 40, 40)
local BackgroundColor = Color3.fromRGB(20, 6, 8)
local CardColor = Color3.fromRGB(34, 10, 12)
local HoverColor = Color3.fromRGB(74, 20, 22)
local TextColor = Color3.fromRGB(255, 240, 214)
local SubTextColor = Color3.fromRGB(206, 158, 130)

local GlobalNotifContainer

function Library:Notify(options)
    if not GlobalNotifContainer then return end
    local title = options.Title or "Notification"
    local desc = options.Description or "Information updated."
    local duration = options.Duration or 3

    local Notif = Create("Frame", {Parent = GlobalNotifContainer, BackgroundColor3 = Color3.fromRGB(34, 10, 12), Size = UDim2.new(1, 0, 0, 65), BackgroundTransparency = 1, ZIndex = 201, ClipsDescendants = true})
    Create("UICorner", {Parent = Notif, CornerRadius = UDim.new(0, 8)})
    local Stroke = Create("UIStroke", {Parent = Notif, Color = Color3.fromRGB(40, 40, 40), Thickness = 1.5, Transparency = 1})

    local TitleText = Create("TextLabel", {Parent = Notif, Text = title, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = TextColor, BackgroundTransparency = 1, Position = UDim2.new(0, 15, 0, 15), Size = UDim2.new(1, -30, 0, 15), TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, ZIndex = 202})
    local DescText = Create("TextLabel", {Parent = Notif, Text = desc, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = SubTextColor, BackgroundTransparency = 1, Position = UDim2.new(0, 15, 0, 32), Size = UDim2.new(1, -30, 0, 15), TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, ZIndex = 202})

    Tween(Notif, {BackgroundTransparency = 0}, 0.3)
    Tween(Stroke, {Transparency = 0}, 0.3)
    Tween(TitleText, {TextTransparency = 0}, 0.3)
    Tween(DescText, {TextTransparency = 0}, 0.3)

    task.delay(duration, function()
        Tween(Notif, {BackgroundTransparency = 1}, 0.4)
        Tween(Stroke, {Transparency = 1}, 0.4)
        Tween(TitleText, {TextTransparency = 1}, 0.4)
        Tween(DescText, {TextTransparency = 1}, 0.4)
        task.wait(0.4)
        Notif:Destroy()
    end)
end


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

function SaveManager:Load(name)
    if not self.Window or name == nil or name == "" then return false end
    local path = self.Folder .. "/" .. name .. ".json"
    local ok, data = pcall(function() return HttpService:JSONDecode(_readfile(path)) end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if self.Window.ConfigElements[k] and self.Window.ConfigElements[k].Set then
                local setOk, setErr = pcall(function() self.Window.ConfigElements[k].Set(v) end)
                if not setOk then
                    warn("[SaveManager:Load] Skipped key '" .. tostring(k) .. "': " .. tostring(setErr))
                end
            end
        end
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
        for k, v in pairs(fdata) do
            if self.Window.ConfigElements[k] and self.Window.ConfigElements[k].Set then
                local setOk, setErr = pcall(function() self.Window.ConfigElements[k].Set(v) end)
                if not setOk then
                    warn("[SaveManager:LoadAutoloadConfig] Skipped key '" .. tostring(k) .. "': " .. tostring(setErr))
                end
            end
        end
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
    local UISection = Page:CreateSection("UI Settings")
    if self.Window then
        UISection:Toggle({
            Title = "Transparency",
            Desc = "Overrides main window background for a sleek 0.2 transparency visual.",
            Value = false,
            Callback = function(state)
                self.Window:SetTransparency(state and 0.2 or 0)
            end
        })
    end
    local SaveSection = Page:CreateSection("Save Manager")
    SaveSection:AddConfigManager(self.Folder)

    return Page, UISection, SaveSection
end

function Library:CreateWindow(options)
    local hubName = "MarvenRiz Ui Lib"
    local subText = "Made By Zens"
    local subColor = AccentColor
    local sphTextToggle = false
    local sphWords = "ZX"
    local sphImage = nil
    local topbarLogo = nil
    local logoSize = 32
    local sphIconSize = 26
    local windowSize = UDim2.fromOffset(580, 460)
    local sideBarWidth = 160

    if type(options) == "table" then
        hubName = options.Title or hubName
        subText = options.Subtitle or subText

        if options.AccentColor ~= nil then
            if typeof(options.AccentColor) == "Color3" then
                AccentColor = options.AccentColor
            elseif type(options.AccentColor) == "string" then
                local okHex, cHex = pcall(function() return Color3.fromHex(options.AccentColor) end)
                if okHex then AccentColor = cHex end
            end
        end
        subColor = options.SubtitleColor or AccentColor
        
        if options.SphereText ~= nil then
            sphTextToggle = options.SphereText
        end
        if options.SphereWords ~= nil then
           
            local wordList = string.split(tostring(options.SphereWords), " ")
            if #wordList > 2 then
                sphWords = wordList[1] .. " " .. wordList[2]
            else
                sphWords = tostring(options.SphereWords)
            end
        end
        
        sphImage = options.SphereImage
        topbarLogo = options.Logo
        logoSize = options.LogoSize or 32
        sphIconSize = options.SphereIconSize or 26
        windowSize = options.Size or windowSize
        sideBarWidth = options.SideBarWidth or sideBarWidth

        if options.Map ~= nil or options.MapId ~= nil then
            Library.SaveManager:SetMap(options.Map or options.MapId, options.SaveFolder)
        end
    elseif type(options) == "string" then
        hubName = options
    end

    local uniqueID = HttpService:GenerateGUID(false)
    local ScreenGui = Create("ScreenGui", {
        Name = "MarvenRiz_UI_" .. uniqueID,
        Parent = RunService:IsStudio() and game.Players.LocalPlayer:WaitForChild("PlayerGui") or CoreGui,
        ResetOnSpawn = false,
        IgnoreGuiInset = true
    })

    local NotifContainer = Create("Frame", {
        Parent = ScreenGui,
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 320, 1, -20),
        Position = UDim2.new(1, -340, 0, 10),
        ZIndex = 200,
        Active = false
    })
    Create("UIListLayout", {Parent = NotifContainer, VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12)})
    GlobalNotifContainer = NotifContainer

    local function SendPremiumNotification()
        local Notif = Create("Frame", {Parent = NotifContainer, BackgroundColor3 = Color3.fromRGB(34, 10, 12), Size = UDim2.new(1, 0, 0, 65), BackgroundTransparency = 1, ZIndex = 201, ClipsDescendants = true})
        Create("UICorner", {Parent = Notif, CornerRadius = UDim.new(0, 8)})
        
        local Stroke = Create("UIStroke", {Parent = Notif, Thickness = 1.5, Transparency = 1})
        local StrokeGrad = Create("UIGradient", {Parent = Stroke, Color = ColorSequence.new(Color3.fromRGB(255, 215, 0), Color3.fromRGB(180, 130, 20)), Rotation = 45})

        local LockIcon = Create("ImageLabel", {Parent = Notif, BackgroundTransparency = 1, Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(0, 15, 0.5, -12), Image = "rbxassetid://6031082533", ImageColor3 = Color3.fromRGB(255, 215, 0), ImageTransparency = 1, ZIndex = 202})
        local TitleText = Create("TextLabel", {Parent = Notif, Text = "ACCESS DENIED", Font = Enum.Font.GothamBlack, TextSize = 12, TextColor3 = SubTextColor, BackgroundTransparency = 1, Position = UDim2.new(0, 50, 0, 15), Size = UDim2.new(1, -60, 0, 15), TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, ZIndex = 202})
        local DescText = Create("TextLabel", {Parent = Notif, Text = 'This Is For <font color="#FFD700"><b>Whitelisted Users</b></font>', RichText = true, Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = TextColor, BackgroundTransparency = 1, Position = UDim2.new(0, 50, 0, 32), Size = UDim2.new(1, -60, 0, 15), TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, ZIndex = 202})
        
        local Shine = Create("Frame", {Parent = Notif, BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.8, BorderSizePixel = 0, Size = UDim2.new(0, 20, 2, 0), Position = UDim2.new(-0.2, 0, -0.5, 0), Rotation = 25, ZIndex = 203})

        Tween(Notif, {BackgroundTransparency = 0}, 0.3)
        Tween(Stroke, {Transparency = 0}, 0.3)
        Tween(LockIcon, {ImageTransparency = 0}, 0.3)
        Tween(TitleText, {TextTransparency = 0}, 0.3)
        Tween(DescText, {TextTransparency = 0}, 0.3)

        local shineTween = TweenService:Create(Shine, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {Position = UDim2.new(1.2, 0, -0.5, 0)})
        task.delay(0.2, function() shineTween:Play() end)

        task.delay(4, function()
            Tween(Notif, {BackgroundTransparency = 1}, 0.4)
            Tween(Stroke, {Transparency = 1}, 0.4)
            Tween(LockIcon, {ImageTransparency = 1}, 0.4)
            Tween(TitleText, {TextTransparency = 1}, 0.4)
            Tween(DescText, {TextTransparency = 1}, 0.4)
            task.wait(0.4)
            Notif:Destroy()
        end)
    end

    local InfoOverlay = Create("Frame", {Parent = ScreenGui, BackgroundColor3 = Color3.fromRGB(5, 5, 8), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 150, Visible = false, Active = true})
    local InfoCard = Create("Frame", {Parent = InfoOverlay, BackgroundColor3 = Color3.fromRGB(28, 8, 10), Size = UDim2.new(0, 360, 0, 280), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 151, BackgroundTransparency = 1, ClipsDescendants = true})
    Create("UICorner", {Parent = InfoCard, CornerRadius = UDim.new(0, 8)})
    Create("UIStroke", {Parent = InfoCard, Color = AccentColor, Thickness = 1.5, Transparency = 1})
    local InfoScale = Create("UIScale", {Parent = InfoCard, Scale = 0})

    local InfoHeader = Create("Frame", {Parent = InfoCard, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), ZIndex = 152})
    local InfoTitle = Create("TextLabel", {Parent = InfoHeader, Text = "Feature Info", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = TextColor, BackgroundTransparency = 1, Position = UDim2.new(0, 20, 0, 0), Size = UDim2.new(1, -60, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, ZIndex = 152})
    local InfoCloseBtn = Create("TextButton", {Parent = InfoHeader, Text = "X", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(0, 40, 1, 0), Position = UDim2.new(1, -40, 0, 0), ZIndex = 152, TextTransparency = 1})
    AddBounce(InfoCloseBtn)

    local InfoScroll = Create("ScrollingFrame", {Parent = InfoCard, BackgroundTransparency = 1, Size = UDim2.new(1, -40, 1, -60), Position = UDim2.new(0, 20, 0, 50), CanvasSize = UDim2.new(0, 0, 0, 0), ScrollBarThickness = 2, ScrollBarImageColor3 = AccentColor, BorderSizePixel = 0, ZIndex = 152})
    local InfoLayout = Create("UIListLayout", {Parent = InfoScroll, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10)})
    local InfoDesc = Create("TextLabel", {Parent = InfoScroll, Text = "", Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 152, TextTransparency = 1})
    local InfoExampleBox = Create("Frame", {Parent = InfoScroll, BackgroundColor3 = Color3.fromRGB(16, 4, 6), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 152})
    Create("UICorner", {Parent = InfoExampleBox, CornerRadius = UDim.new(0, 6)})
    Create("UIStroke", {Parent = InfoExampleBox, Color = Color3.fromRGB(110, 36, 36), Thickness = 1})
    local InfoExampleText = Create("TextLabel", {Parent = InfoExampleBox, Text = "", Font = Enum.Font.Code, TextSize = 12, TextColor3 = AccentColor, BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 0), Position = UDim2.new(0, 10, 0, 10), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 152, TextTransparency = 1})
    Create("UIPadding", {Parent = InfoExampleBox, PaddingBottom = UDim.new(0, 10)})

    InfoLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() InfoScroll.CanvasSize = UDim2.new(0, 0, 0, InfoLayout.AbsoluteContentSize.Y + 10) end)

    local function OpenInfoWindow(data)
        InfoTitle.Text = data.Title or "Information"
        InfoDesc.Text = data.Description or "No description provided."
        if data.Example then
            InfoExampleText.Text = data.Example
            InfoExampleBox.Visible = true
        else
            InfoExampleBox.Visible = false
        end
        InfoOverlay.Visible = true
        Tween(InfoOverlay, {BackgroundTransparency = 0.4}, 0.3)
        Tween(InfoCard, {BackgroundTransparency = 0}, 0.3)
        Tween(InfoCard:FindFirstChild("UIStroke"), {Transparency = 0.3}, 0.3)
        Tween(InfoScale, {Scale = 1}, 0.3)
        Tween(InfoTitle, {TextTransparency = 0}, 0.3)
        Tween(InfoCloseBtn, {TextTransparency = 0}, 0.3)
        Tween(InfoDesc, {TextTransparency = 0}, 0.3)
        if data.Example then Tween(InfoExampleText, {TextTransparency = 0}, 0.3) end
    end

    InfoCloseBtn.MouseButton1Click:Connect(function()
        Tween(InfoOverlay, {BackgroundTransparency = 1}, 0.3)
        Tween(InfoCard, {BackgroundTransparency = 1}, 0.3)
        Tween(InfoCard:FindFirstChild("UIStroke"), {Transparency = 1}, 0.3)
        Tween(InfoScale, {Scale = 0}, 0.3)
        Tween(InfoTitle, {TextTransparency = 1}, 0.3)
        Tween(InfoCloseBtn, {TextTransparency = 1}, 0.3)
        Tween(InfoDesc, {TextTransparency = 1}, 0.3)
        if InfoExampleBox.Visible then Tween(InfoExampleText, {TextTransparency = 1}, 0.3) end
        task.wait(0.3)
        InfoOverlay.Visible = false
    end)

    local function AddInfoIcon(parent, pos, data)
        if not data then return end
        local Btn = Create("TextButton", {Parent = parent, Text = "?", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = SubTextColor, BackgroundColor3 = Color3.fromRGB(74, 20, 22), Size = UDim2.new(0, 16, 0, 16), Position = pos, AutoButtonColor = false, ZIndex = 5})
        Create("UICorner", {Parent = Btn, CornerRadius = UDim.new(1, 0)})
        AddBounce(Btn)
        Btn.MouseEnter:Connect(function() Tween(Btn, {TextColor3 = TextColor, BackgroundColor3 = AccentColor}, 0.2) end)
        Btn.MouseLeave:Connect(function() Tween(Btn, {TextColor3 = SubTextColor, BackgroundColor3 = Color3.fromRGB(74, 20, 22)}, 0.2) end)
        Btn.MouseButton1Click:Connect(function() OpenInfoWindow(data) end)
    end

    local MainFrame = Create("Frame", {Parent = ScreenGui, BackgroundColor3 = BackgroundColor, Size = windowSize, Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), ClipsDescendants = true, BackgroundTransparency = 1, Active = true})
    local MainScale = Create("UIScale", {Parent = MainFrame, Scale = 0.8})
    Create("UICorner", {Parent = MainFrame, CornerRadius = UDim.new(0, 14)})
    local MainStroke = Create("UIStroke", {Parent = MainFrame, Color = Color3.new(1, 1, 1), Thickness = 2})
    Create("UIGradient", {Parent = MainStroke, Rotation = 45, Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 208, 96)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(200, 30, 36)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 208, 96)),
    })})
    Tween(MainScale, {Scale = 1}, 0.5)
    Tween(MainFrame, {BackgroundTransparency = 0}, 0.5)

    local BottomDragHitbox = Create("Frame", {
        Parent = ScreenGui,
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 350, 0, 30),
        AnchorPoint = Vector2.new(0.5, 0.5),
        ZIndex = 145,
        Active = true
    })

  
    local FloatingBottomBar = Create("Frame", {
        Parent = BottomDragHitbox,
        BackgroundColor3 = CardColor,
        BackgroundTransparency = 0,
        Size = UDim2.new(1, 0, 0, 6),
        Position = UDim2.new(0, 0, 0.5, -3),
        ZIndex = 146
    })
    Create("UICorner", {Parent = FloatingBottomBar, CornerRadius = UDim.new(1, 0)})
    local BottomBarStroke = Create("UIStroke", {
        Parent = FloatingBottomBar, 
        Color = Color3.fromRGB(50, 50, 55), 
        Thickness = 1.2, 
        Transparency = 0
    })

   
    MakeDraggable(BottomDragHitbox, MainFrame)

    RunService.RenderStepped:Connect(function()
        if MainFrame and MainFrame.Visible then
            BottomDragHitbox.Visible = true
            local currentScale = MainScale.Scale
            local frameHeight = windowSize.Y.Offset * currentScale
            local frameWidth = windowSize.X.Offset * currentScale
            
            BottomDragHitbox.Position = UDim2.new(
                MainFrame.Position.X.Scale,
                MainFrame.Position.X.Offset,
                MainFrame.Position.Y.Scale,
                MainFrame.Position.Y.Offset + (frameHeight / 2) + 20
            )
            BottomDragHitbox.Size = UDim2.new(0, frameWidth * 0.6, 0, 30 * currentScale)
            FloatingBottomBar.Size = UDim2.new(1, 0, 0, 6 * currentScale)
            FloatingBottomBar.Position = UDim2.new(0, 0, 0.5, -(3 * currentScale))
        else
            BottomDragHitbox.Visible = false
        end
    end)

    local TopBar = Create("Frame", {Parent = MainFrame, BackgroundColor3 = BackgroundColor, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 0), Active = true})
    MakeDraggable(TopBar, MainFrame)
    
    local titleOffsetX = 15
    if topbarLogo then
        local TopbarIcon = Create("ImageLabel", {
            Parent = TopBar,
            BackgroundTransparency = 1,
            Size = UDim2.new(0, logoSize, 0, logoSize),
            Position = UDim2.new(0, 8, 0.5, -(logoSize / 2)),
            Image = topbarLogo,
            ScaleType = Enum.ScaleType.Fit
        })
        Create("UICorner", {Parent = TopbarIcon, CornerRadius = UDim.new(1, 0)})
        titleOffsetX = 8 + logoSize + 8
    end

    local TitleContainer = Create("Frame", {Parent = TopBar, BackgroundTransparency = 1, Size = UDim2.new(0, 160, 1, 0), Position = UDim2.new(0, titleOffsetX, 0, 0)})
    local Title = Create("TextLabel", {Parent = TitleContainer, Text = hubName, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = TextColor, BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 5), Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Left})
    local Subtitle = Create("TextLabel", {Parent = TitleContainer, Text = subText, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = subColor, BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 22), Size = UDim2.new(1, 0, 0, 12), TextXAlignment = Enum.TextXAlignment.Left})

    local SearchBar = Create("Frame", {Parent = TopBar, BackgroundColor3 = CardColor, Size = UDim2.new(0, 250, 0, 26), Position = UDim2.new(0, 180, 0.5, -13)})
    Create("UICorner", {Parent = SearchBar, CornerRadius = UDim.new(0, 6)})
    local SearchIcon = Create("ImageLabel", {Parent = SearchBar, BackgroundTransparency = 1, Image = "rbxassetid://6031154871", ImageColor3 = SubTextColor, Size = UDim2.new(0, 14, 0, 14), Position = UDim2.new(0, 8, 0.5, -7)})
    local SearchInput = Create("TextBox", {Parent = SearchBar, BackgroundTransparency = 1, Size = UDim2.new(1, -30, 1, 0), Position = UDim2.new(0, 30, 0, 0), Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TextColor, PlaceholderText = "Search..", TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false})

    local CloseBtn = Create("TextButton", {Parent = TopBar, Text = "X", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(0, 30, 1, 0), Position = UDim2.new(1, -35, 0, 0)})
    local MinBtn = Create("TextButton", {Parent = TopBar, Text = "—", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(0, 30, 1, 0), Position = UDim2.new(1, -65, 0, 0)})

    local Sidebar = Create("Frame", {Parent = MainFrame, BackgroundColor3 = BackgroundColor, BackgroundTransparency = 1, Size = UDim2.new(0, sideBarWidth, 1, -40), Position = UDim2.new(0, 0, 0, 40), Active = true})
    local TabSearchBox = Create("TextBox", {Parent = Sidebar, BackgroundColor3 = CardColor, Size = UDim2.new(1, -20, 0, 26), Position = UDim2.new(0, 10, 0, 5), Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TextColor, PlaceholderText = "Search tabs...", TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false})
    Create("UIPadding", {Parent = TabSearchBox, PaddingLeft = UDim.new(0, 8)})
    Create("UICorner", {Parent = TabSearchBox, CornerRadius = UDim.new(0, 4)})
    local TabSearchStroke = Create("UIStroke", {Parent = TabSearchBox, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})
    
    local TabContainer = Create("ScrollingFrame", {Parent = Sidebar, BackgroundTransparency = 1, Size = UDim2.new(1, -15, 1, -40), Position = UDim2.new(0, 10, 0, 40), ScrollBarThickness = 0})
    Create("UIListLayout", {Parent = TabContainer, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5)})
    local Divider = Create("Frame", {Parent = MainFrame, BackgroundColor3 = Color3.fromRGB(110, 36, 36), BorderSizePixel = 0, Size = UDim2.new(0, 1, 1, -40), Position = UDim2.new(0, sideBarWidth, 0, 40)})

    local ContentArea = Create("Frame", {Parent = MainFrame, BackgroundTransparency = 1, Size = UDim2.new(1, -(sideBarWidth + 5), 1, -40), Position = UDim2.new(0, sideBarWidth + 5, 0, 40), Active = true})

    local Sphere = Create("ImageButton", {Parent = ScreenGui, BackgroundColor3 = BackgroundColor, BackgroundTransparency = 0.2, Size = UDim2.new(0, 50, 0, 50), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, AutoButtonColor = false, ImageTransparency = 1, ClipsDescendants = true})
    Create("UICorner", {Parent = Sphere, CornerRadius = UDim.new(1, 0)})
    Create("UIStroke", {Parent = Sphere, Color = Color3.fromRGB(200,0,0), Thickness = 2})
    
   
    local SphereImageLabel = Create("ImageLabel", {Parent = Sphere, BackgroundTransparency = 1, Size = UDim2.new(0, sphIconSize, 0, sphIconSize), ScaleType = Enum.ScaleType.Crop, Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), Image = sphImage or "", ImageTransparency = 1, Visible = (not sphTextToggle and sphImage ~= nil)})
    Create("UICorner", {Parent = SphereImageLabel, CornerRadius = UDim.new(1, 0)})
    local SphereTextLabel = Create("TextLabel", {Parent = Sphere, Text = sphWords, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = AccentColor, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), TextTransparency = 1, Visible = sphTextToggle})
    MakeDraggable(Sphere, Sphere)

    local Window = {CurrentTab = nil, Tabs = {}, Title = Title, AllCards = {}, MainFrame = MainFrame, CurrentTransparency = 0, ConfigElements = {}, MapId = options and (type(options) == "table") and (options.Map or options.MapId) or nil}

    function Window:SetTransparency(val)
        Window.CurrentTransparency = val
        if MainFrame.Visible then
            Tween(MainFrame, {BackgroundTransparency = val}, 0.3)
            Tween(FloatingBottomBar, {BackgroundTransparency = val > 0 and 0.2 or 0}, 0.3)
        end
    end

    function Window:SetMap(mapOption)
        Window.MapId = mapOption
        SaveManager:SetMap(mapOption)
    end

    MinBtn.MouseButton1Click:Connect(function()
        Tween(MainScale, {Scale = 0}, 0.4)
        Tween(MainFrame, {BackgroundTransparency = 1}, 0.4)
        Tween(FloatingBottomBar, {BackgroundTransparency = 1}, 0.4)
        Tween(BottomBarStroke, {Transparency = 1}, 0.4)
        task.wait(0.3)
        MainFrame.Visible = false
        BottomDragHitbox.Visible = false
        Sphere.Visible = true
        Tween(Sphere, {Size = UDim2.new(0, 50, 0, 50)}, 0.4)
        
       
        if not sphTextToggle and sphImage then
            Tween(SphereImageLabel, {ImageTransparency = 0}, 0.4)
        elseif sphTextToggle then
            Tween(SphereTextLabel, {TextTransparency = 0}, 0.4)
        end
    end)

    Sphere.MouseButton1Click:Connect(function()
        Tween(Sphere, {Size = UDim2.new(0, 0, 0, 0)}, 0.3)
        
        if not sphTextToggle and sphImage then Tween(SphereImageLabel, {ImageTransparency = 1}, 0.3) end
        if sphTextToggle then Tween(SphereTextLabel, {TextTransparency = 1}, 0.3) end
        
        task.wait(0.2)
        Sphere.Visible = false
        MainFrame.Visible = true
        BottomDragHitbox.Visible = true
        Tween(MainScale, {Scale = Window.MenuScale or 1}, 0.4)
        Tween(MainFrame, {BackgroundTransparency = Window.CurrentTransparency}, 0.4)
        Tween(FloatingBottomBar, {BackgroundTransparency = Window.CurrentTransparency > 0 and 0.2 or 0}, 0.4)
        Tween(BottomBarStroke, {Transparency = 0}, 0.4)
    end)

    local Popup = Create("Frame", {Parent = ScreenGui, BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 100, Visible = false, Active = true})
    local PopupCard = Create("Frame", {Parent = Popup, BackgroundColor3 = Color3.fromRGB(34, 10, 12), Size = UDim2.new(0, 320, 0, 160), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 101, BackgroundTransparency = 1, ClipsDescendants = false})
    Create("UICorner", {Parent = PopupCard, CornerRadius = UDim.new(0, 12)})
    local PopupScale = Create("UIScale", {Parent = PopupCard, Scale = 0.8})
    local PopupStroke = Create("UIStroke", {Parent = PopupCard, Color = Color3.fromRGB(50, 50, 55), Thickness = 1, Transparency = 1})
    local PopupTitle = Create("TextLabel", {Parent = PopupCard, Text = "Exit Application", Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = TextColor, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 0, 25), ZIndex = 102, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center})
    local PopupText = Create("TextLabel", {Parent = PopupCard, Text = "Are you sure you want to close MarvenRiz Hub? Unsaved configurations might be lost.", Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(1, -40, 0, 40), Position = UDim2.new(0, 20, 0, 55), ZIndex = 102, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true})
    local YesBtn = Create("TextButton", {Parent = PopupCard, Text = "Confirm", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(255, 255, 255), BackgroundColor3 = AccentColor, Size = UDim2.new(0, 125, 0, 36), Position = UDim2.new(0.5, 10, 0, 105), ZIndex = 102, BackgroundTransparency = 1, TextTransparency = 1, AutoButtonColor = false})
    Create("UICorner", {Parent = YesBtn, CornerRadius = UDim.new(0, 6)})
    AddBounce(YesBtn)
    local NoBtn = Create("TextButton", {Parent = PopupCard, Text = "Cancel", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = TextColor, BackgroundColor3 = Color3.fromRGB(110, 36, 36), Size = UDim2.new(0, 125, 0, 36), Position = UDim2.new(0.5, -135, 0, 105), ZIndex = 102, BackgroundTransparency = 1, TextTransparency = 1, AutoButtonColor = false})
    Create("UICorner", {Parent = NoBtn, CornerRadius = UDim.new(0, 6)})
    AddBounce(NoBtn)

    CloseBtn.MouseButton1Click:Connect(function()
        Popup.Visible = true
        Tween(Popup, {BackgroundTransparency = 0.5}, 0.3)
        Tween(PopupCard, {BackgroundTransparency = 0}, 0.3)
        Tween(PopupScale, {Scale = 1}, 0.3)
        Tween(PopupStroke, {Transparency = 0}, 0.3)
        Tween(PopupTitle, {TextTransparency = 0}, 0.3)
        Tween(PopupText, {TextTransparency = 0}, 0.3)
        Tween(YesBtn, {BackgroundTransparency = 0, TextTransparency = 0}, 0.3)
        Tween(NoBtn, {BackgroundTransparency = 0, TextTransparency = 0}, 0.3)
    end)

    YesBtn.MouseButton1Click:Connect(function()
        Tween(Popup, {BackgroundTransparency = 1}, 0.3)
        Tween(PopupCard, {BackgroundTransparency = 1}, 0.3)
        Tween(PopupStroke, {Transparency = 1}, 0.3)
        Tween(PopupTitle, {TextTransparency = 1}, 0.3)
        Tween(PopupText, {TextTransparency = 1}, 0.3)
        Tween(YesBtn, {BackgroundTransparency = 1, TextTransparency = 1}, 0.3)
        Tween(NoBtn, {BackgroundTransparency = 1, TextTransparency = 1}, 0.3)
        Tween(MainScale, {Scale = 0.8}, 0.3)
        Tween(MainFrame, {BackgroundTransparency = 1}, 0.3)
        Tween(FloatingBottomBar, {BackgroundTransparency = 1}, 0.3)
        Tween(BottomBarStroke, {Transparency = 1}, 0.3)

        for _, desc in ipairs(MainFrame:GetDescendants()) do
            if desc:IsA("TextLabel") or desc:IsA("TextButton") or desc:IsA("TextBox") then Tween(desc, {TextTransparency = 1}, 0.3) if desc.BackgroundTransparency < 1 then Tween(desc, {BackgroundTransparency = 1}, 0.3) end
            elseif desc:IsA("ImageLabel") or desc:IsA("ImageButton") then Tween(desc, {ImageTransparency = 1}, 0.3)
            elseif desc:IsA("Frame") or desc:IsA("ScrollingFrame") then if desc.BackgroundTransparency < 1 then Tween(desc, {BackgroundTransparency = 1}, 0.3) end
            elseif desc:IsA("UIStroke") then Tween(desc, {Transparency = 1}, 0.3) end
        end
        task.wait(0.35)
        ScreenGui:Destroy()
    end)

    NoBtn.MouseButton1Click:Connect(function()
        Tween(Popup, {BackgroundTransparency = 1}, 0.3)
        Tween(PopupCard, {BackgroundTransparency = 1}, 0.3)
        Tween(PopupScale, {Scale = 0.8}, 0.3)
        Tween(PopupStroke, {Transparency = 1}, 0.3)
        Tween(PopupTitle, {TextTransparency = 1}, 0.3)
        Tween(PopupText, {TextTransparency = 1}, 0.3)
        Tween(YesBtn, {BackgroundTransparency = 1, TextTransparency = 1}, 0.3)
        Tween(NoBtn, {BackgroundTransparency = 1, TextTransparency = 1}, 0.3)
        task.wait(0.3)
        Popup.Visible = false
    end)

    TabSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local query = TabSearchBox.Text:lower()
        for _, tabInfo in ipairs(Window.Tabs) do
            if query == "" or string.find(tabInfo.Txt.Text:lower(), query) then
                tabInfo.Button.Visible = true
            else
                tabInfo.Button.Visible = false
            end
        end
    end)

    SearchInput:GetPropertyChangedSignal("Text"):Connect(function()
        local query = SearchInput.Text:lower()
        if query == "" then
            for _, data in ipairs(Window.AllCards) do
                data.Card.Parent = data.OrigParent
                data.Card.Visible = true
            end
        else
            if not Window.CurrentTab or not Window.CurrentTab.CurrentPage then return end
            local activeLeft = Window.CurrentTab.CurrentPage.LeftCol
            local activeRight = Window.CurrentTab.CurrentPage.RightCol
            local placeLeft = true
            
            for _, data in ipairs(Window.AllCards) do
                local card = data.Card
                if data.Tab == Window.CurrentTab then
                    if not data.SearchIndex then
                        data.SearchIndex = BuildSearchIndex(card)
                    end
                    local match = string.find(data.SearchIndex, query, 1, true)
                    if match then
                        card.Parent = placeLeft and activeLeft or activeRight
                        placeLeft = not placeLeft
                        card.Visible = true
                    else
                        card.Visible = false
                    end
                else
                    card.Parent = data.OrigParent
                    card.Visible = true
                end
            end
        end
    end)

    function Window:AddCategory(text)
        TabContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
        TabContainer.CanvasSize = UDim2.new()
        Create("TextLabel", {Parent = TabContainer, Text = text, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = AccentColor, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Left})
    end

    function Window:CreateTab(tabName, isDefault, isLocked)
        local isWhitelisted = false
        local player = game:GetService("Players").LocalPlayer
        if player then
            for _, allowedUser in ipairs(Library.WhitelistedUsers) do
                if player.Name == allowedUser or player.DisplayName == allowedUser then
                    isWhitelisted = true
                    break
                end
            end
        end

        local TabBtn = Create("TextButton", {Parent = TabContainer, Text = "", BackgroundColor3 = HoverColor, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 35), AutoButtonColor = false})
        Create("UICorner", {Parent = TabBtn, CornerRadius = UDim.new(0, 6)})
        AddBounce(TabBtn, 0.98)
        local Indicator = Create("Frame", {Name = "Indicator", Parent = TabBtn, BackgroundColor3 = isLocked and Color3.fromRGB(255, 215, 0) or AccentColor, Size = UDim2.new(0, 3, 0, 0), Position = UDim2.new(0, 0, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5)})
        Create("UICorner", {Parent = Indicator, CornerRadius = UDim.new(1, 0)})
        local Txt = Create("TextLabel", {Parent = TabBtn, Text = tabName, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(1, -40, 1, 0), Position = UDim2.new(0, 15, 0, 0), TextXAlignment = Enum.TextXAlignment.Left})

        if isLocked then
            Create("ImageLabel", {Parent = TabBtn, Image = "rbxassetid://6031082533", ImageColor3 = Color3.fromRGB(255, 215, 0), BackgroundTransparency = 1, Size = UDim2.new(0, 14, 0, 14), Position = UDim2.new(1, -22, 0.5, -7)})
        end

        local TabContent = Create("Frame", {Parent = ContentArea, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Visible = false})
        local PageNav = Create("ScrollingFrame", {
            Parent = TabContent,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 35),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.X,
            ScrollingDirection = Enum.ScrollingDirection.X,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = Color3.fromRGB(60, 60, 65),
            ElasticBehavior = Enum.ElasticBehavior.Never,
            ScrollingEnabled = true
        })
        local PageNavList = Create("UIListLayout", {Parent = PageNav, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 15), VerticalAlignment = Enum.VerticalAlignment.Center})
        PageNav.Visible = false
        local PageContainer = Create("Frame", {Parent = TabContent, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0)})

        local navDragging, navDragged, navStartX, navStartCanvas = false, false, 0, 0

        local function navMaxX()
            return math.max(PageNav.AbsoluteCanvasSize.X - PageNav.AbsoluteWindowSize.X, 0)
        end

        local function navPress(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                navDragging = true
                navDragged = false
                navStartX = input.Position.X
                navStartCanvas = PageNav.CanvasPosition.X
            end
        end

        PageNav.InputBegan:Connect(navPress)

        UserInputService.InputChanged:Connect(function(input)
            if navDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                local delta = input.Position.X - navStartX
                if math.abs(delta) > 5 then navDragged = true end
                if navDragged then
                    PageNav.CanvasPosition = Vector2.new(math.clamp(navStartCanvas - delta, 0, navMaxX()), 0)
                end
            end
        end)

        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                navDragging = false
            end
        end)

        PageNav.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseWheel then
                local target = math.clamp(PageNav.CanvasPosition.X - input.Position.Z * 60, 0, navMaxX())
                Tween(PageNav, {CanvasPosition = Vector2.new(target, 0)}, 0.15)
            end
        end)

        local function navReveal(btn)
            task.defer(function()
                if not btn or not btn.Parent then return end
                local viewW = PageNav.AbsoluteWindowSize.X
                local cur = PageNav.CanvasPosition.X
                local left = btn.AbsolutePosition.X - PageNav.AbsolutePosition.X + cur
                local right = left + btn.AbsoluteSize.X
                local target = cur
                if left < cur + 10 then
                    target = left - 10
                elseif right > cur + viewW - 10 then
                    target = right - viewW + 10
                end
                target = math.clamp(target, 0, navMaxX())
                if math.abs(target - cur) > 1 then
                    Tween(PageNav, {CanvasPosition = Vector2.new(target, 0)}, 0.25)
                end
            end)
        end

        local TabConfig = {Button = TabBtn, Content = TabContent, Indicator = Indicator, Txt = Txt, Pages = {}, CurrentPage = nil}
        table.insert(Window.Tabs, TabConfig)

        TabBtn.MouseButton1Click:Connect(function()
            if isLocked and not isWhitelisted then
                SendPremiumNotification()
                return
            end

            if Window.CurrentTab == TabConfig then return end
            
            if Window.CurrentTab then
                Tween(Window.CurrentTab.Button, {BackgroundTransparency = 1}, 0.2)
                Tween(Window.CurrentTab.Indicator, {Size = UDim2.new(0, 3, 0, 0)}, 0.2)
                Tween(Window.CurrentTab.Txt, {TextColor3 = SubTextColor}, 0.2)
                Window.CurrentTab.Content.Visible = false
            end
            
            Window.CurrentTab = TabConfig
            TabConfig.Content.Visible = true
            
            TabConfig.Content.Position = UDim2.new(0, 0, 0, 15)
            Tween(TabConfig.Content, {Position = UDim2.new(0, 0, 0, 0)}, 0.35)

            Tween(TabBtn, {BackgroundTransparency = 0}, 0.2)
            Tween(Indicator, {Size = UDim2.new(0, 3, 0, 18)}, 0.3)
            Tween(Txt, {TextColor3 = TextColor}, 0.2)

            PageNav.CanvasPosition = Vector2.new(0, 0)

            if #TabConfig.Pages > 0 then
                local firstPage = TabConfig.Pages[1]
                if TabConfig.CurrentPage ~= firstPage then
                    if TabConfig.CurrentPage then
                        Tween(TabConfig.CurrentPage.Btn, {TextColor3 = SubTextColor}, 0)
                        Tween(TabConfig.CurrentPage.Highlight, {Size = UDim2.new(0, 0, 0, 2), BackgroundTransparency = 1}, 0)
                        TabConfig.CurrentPage.Scroll.Visible = false
                    end
                    TabConfig.CurrentPage = firstPage
                    firstPage.Scroll.Visible = true
                    
                    firstPage.Scroll.Position = UDim2.new(0, 5, 0, 15)
                    Tween(firstPage.Scroll, {Position = UDim2.new(0, 5, 0, 5)}, 0.35)

                    Tween(firstPage.Btn, {TextColor3 = TextColor}, 0)
                    Tween(firstPage.Highlight, {Size = UDim2.new(1, 0, 0, 2), BackgroundTransparency = 0}, 0)
                end
            end
        end)

        function TabConfig:CreatePage(pageName)
            local PageBtn = Create("TextButton", {Parent = PageNav, Text = pageName, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X})
            local PageHighlight = Create("Frame", {Parent = PageBtn, BackgroundColor3 = AccentColor, Size = UDim2.new(0, 0, 0, 2), Position = UDim2.new(0.5, 0, 1, -5), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1})
            local PageScroll = Create("ScrollingFrame", {Parent = PageContainer, BackgroundTransparency = 1, Size = UDim2.new(1, -10, 1, -10), Position = UDim2.new(0, 5, 0, 5), ScrollBarThickness = 2, ScrollBarImageColor3 = Color3.fromRGB(60, 60, 65), Visible = false, BorderSizePixel = 0})

            local LeftColumn = Create("Frame", {Parent = PageScroll, BackgroundTransparency = 1, Size = UDim2.new(0.5, -5, 1, 0)})
            local RightColumn = Create("Frame", {Parent = PageScroll, BackgroundTransparency = 1, Size = UDim2.new(0.5, -5, 1, 0), Position = UDim2.new(0.5, 5, 0, 0)})
            
            local L_Layout = Create("UIListLayout", {Parent = LeftColumn, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10)})
            local R_Layout = Create("UIListLayout", {Parent = RightColumn, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10)})
            
            L_Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() PageScroll.CanvasSize = UDim2.new(0, 0, 0, math.max(L_Layout.AbsoluteContentSize.Y, R_Layout.AbsoluteContentSize.Y) + 20) end)
            R_Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() PageScroll.CanvasSize = UDim2.new(0, 0, 0, math.max(L_Layout.AbsoluteContentSize.Y, R_Layout.AbsoluteContentSize.Y) + 20) end)

            local PageObj = {Scroll = PageScroll, Btn = PageBtn, Highlight = PageHighlight, Left = true, LeftCol = LeftColumn, RightCol = RightColumn}
            table.insert(TabConfig.Pages, PageObj)
            if #TabConfig.Pages > 1 then
                PageNav.Visible = true
                PageContainer.Size = UDim2.new(1, 0, 1, -35)
                PageContainer.Position = UDim2.new(0, 0, 0, 35)
            end

            PageBtn.InputBegan:Connect(navPress)

            PageBtn.MouseButton1Click:Connect(function()
                if navDragged then return end
                navReveal(PageBtn)
                if TabConfig.CurrentPage == PageObj then return end
                if TabConfig.CurrentPage then
                    Tween(TabConfig.CurrentPage.Btn, {TextColor3 = SubTextColor}, 0.2)
                    Tween(TabConfig.CurrentPage.Highlight, {Size = UDim2.new(0, 0, 0, 2), BackgroundTransparency = 1}, 0.2)
                    TabConfig.CurrentPage.Scroll.Visible = false
                end
                TabConfig.CurrentPage = PageObj
                PageObj.Scroll.Visible = true
                
                PageObj.Scroll.Position = UDim2.new(0, 5, 0, 20)
                Tween(PageObj.Scroll, {Position = UDim2.new(0, 5, 0, 5)}, 0.35)

                Tween(PageBtn, {TextColor3 = TextColor}, 0.2)
                Tween(PageHighlight, {Size = UDim2.new(1, 0, 0, 2), BackgroundTransparency = 0}, 0.3)
            end)

            if #TabConfig.Pages == 1 and not isLocked then
                TabConfig.CurrentPage = PageObj
                PageObj.Scroll.Visible = true
                PageBtn.TextColor3 = TextColor
                PageHighlight.Size = UDim2.new(1, 0, 0, 2)
                PageHighlight.BackgroundTransparency = 0
            end

            function PageObj:CreateSection(sectionName, side, header)
                local targetColumn
                if side == "Left" or side == "left" then
                    targetColumn = LeftColumn
                elseif side == "Right" or side == "right" then
                    targetColumn = RightColumn
                else
                    targetColumn = PageObj.Left and LeftColumn or RightColumn
                    PageObj.Left = not PageObj.Left
                end
                local SectionContainer = Create("Frame", {Parent = targetColumn, BackgroundColor3 = CardColor, Size = UDim2.new(1, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.Y, ClipsDescendants = true})
                Create("UICorner", {Parent = SectionContainer, CornerRadius = UDim.new(0, 10)})
                Create("UIStroke", {Parent = SectionContainer, Color = Color3.fromRGB(120, 40, 36), Thickness = 1})
                
                if header then
                    local list = targetColumn:FindFirstChildOfClass("UIListLayout")
                    if list then list.SortOrder = Enum.SortOrder.LayoutOrder end
                    PageObj.Order = (PageObj.Order or 0) + 2
                    Create("TextLabel", {Parent = targetColumn, Text = header, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = AccentColor, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = PageObj.Order - 1})
                    SectionContainer.LayoutOrder = PageObj.Order
                end

                table.insert(Window.AllCards, {
                    Card = SectionContainer,
                    OrigParent = targetColumn,
                    Tab = TabConfig,
                    Page = PageObj,
                    SearchIndex = nil 
                })
                
                local Title = Create("TextLabel", {Parent = SectionContainer, Text = sectionName, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = AccentColor, BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 30), Position = UDim2.new(0, 10, 0, 0), TextXAlignment = Enum.TextXAlignment.Center})
                local ItemContainer = Create("Frame", {Parent = SectionContainer, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), Position = UDim2.new(0, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.Y})
                local Pad = Create("UIPadding", {Parent = ItemContainer, PaddingBottom = UDim.new(0, 10), PaddingTop = UDim.new(0, 5)})
                local SList = Create("UIListLayout", {Parent = ItemContainer, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8)})
                -- mỗi chức năng một ô riêng, có vạch ngăn dưới tiêu đề
                Pad.PaddingLeft, Pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
                local Line = Create("Frame", {Parent = SectionContainer, BackgroundColor3 = AccentColor, BorderSizePixel = 0, Size = UDim2.new(1, -16, 0, 2), Position = UDim2.new(0, 8, 0, 29)})
                Create("UIGradient", {Parent = Line, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})})
                ItemContainer.ChildAdded:Connect(function(row)
                    if not row:IsA("Frame") then return end
                    task.defer(function()
                        row.BackgroundColor3 = BackgroundColor
                        row.BackgroundTransparency = 0
                        row.BorderSizePixel = 0
                        Create("UICorner", {Parent = row, CornerRadius = UDim.new(0, 8)})
                        Create("UIStroke", {Parent = row, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})
                    end)
                end)

                local Elements = { Card = SectionContainer, Items = ItemContainer }

                function Elements:AddCopyButton(name, copyText, infoData)
                    local BtnFrame = Create("Frame", {Parent = ItemContainer, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30)})
                    local Btn = Create("TextButton", {Parent = BtnFrame, Text = name, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TextColor, BackgroundColor3 = BackgroundColor, Size = UDim2.new(1, -20, 1, 0), Position = UDim2.new(0, 10, 0, 0), AutoButtonColor = false})
                    Create("UICorner", {Parent = Btn, CornerRadius = UDim.new(0, 4)})
                    Create("UIStroke", {Parent = Btn, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})

                    AddBounce(Btn)
                    Btn.MouseEnter:Connect(function() Tween(Btn, {BackgroundColor3 = HoverColor}, 0.2) end)
                    Btn.MouseLeave:Connect(function() Tween(Btn, {BackgroundColor3 = BackgroundColor}, 0.2) end)
                    
                    Btn.MouseButton1Click:Connect(function()
                        SafeCopyToClipboard(copyText)
                        local oldText = Btn.Text
                        Btn.Text = "Copied to Clipboard!"
                        Tween(Btn, {TextColor3 = AccentColor, BackgroundColor3 = HoverColor}, 0.2)
                        task.wait(1.5)
                        if Btn.Parent then
                            Btn.Text = oldText
                            Tween(Btn, {TextColor3 = TextColor, BackgroundColor3 = BackgroundColor}, 0.2)
                        end
                    end)
                    AddInfoIcon(BtnFrame, UDim2.new(1, -40, 0.5, -8), infoData)
                end

                function Elements:AddButton(name, callback, infoData)
                    local BtnFrame = Create("Frame", {Parent = ItemContainer, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30)})
                    local Btn = Create("TextButton", {Parent = BtnFrame, Text = name, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TextColor, BackgroundColor3 = BackgroundColor, Size = UDim2.new(1, -20, 1, 0), Position = UDim2.new(0, 10, 0, 0), AutoButtonColor = false})
                    Create("UICorner", {Parent = Btn, CornerRadius = UDim.new(0, 4)})
                    Create("UIStroke", {Parent = Btn, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})

                    AddBounce(Btn)
                    Btn.MouseEnter:Connect(function() Tween(Btn, {BackgroundColor3 = HoverColor}, 0.2) end)
                    Btn.MouseLeave:Connect(function() Tween(Btn, {BackgroundColor3 = BackgroundColor}, 0.2) end)
                    Btn.MouseButton1Click:Connect(function() if callback then callback() end end)

                    AddInfoIcon(BtnFrame, UDim2.new(1, -40, 0.5, -8), infoData)
                end

                function Elements:AddParagraph(title, content, infoData)
                    local hasTitle = title ~= nil and title ~= ""

                    local ParaWrap = Create("Frame", {
                        Parent = ItemContainer,
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y
                    })

                    local ParaFrame = Create("Frame", {
                        Parent = ParaWrap,
                        BackgroundColor3 = BackgroundColor,
                        Position = UDim2.new(0, 10, 0, 0),
                        Size = UDim2.new(1, -20, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y
                    })
                    Create("UICorner", {Parent = ParaFrame, CornerRadius = UDim.new(0, 6)})
                    Create("UIStroke", {Parent = ParaFrame, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})
                    Create("UIPadding", {Parent = ParaFrame, PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 32), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10)})

                    local TitleLbl = Create("TextLabel", {
                        Parent = ParaFrame, Text = title or "", Font = Enum.Font.GothamBold, TextSize =14,
                        TextColor3 = TextColor, BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, hasTitle and 16 or 0), Position = UDim2.new(0, 0, 0, 0),
                        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
                        Visible = hasTitle, ClipsDescendants = true
                    })

                    local ContentLbl = Create("TextLabel", {
                        Parent = ParaFrame, Text = content or "", Font = Enum.Font.Gotham, TextSize = 8.5,
                        TextColor3 = SubTextColor, BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, 0),
                        Position = hasTitle and UDim2.new(0, 0, 0, 22) or UDim2.new(0, 0, 0, 0),
                        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
                        TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, LineHeight = 1.15
                    })

                    AddInfoIcon(ParaFrame, UDim2.new(1, -24, 0, 8), infoData)

                    local function SetTitle(_self, t)
                        if t == nil and _self ~= nil and type(_self) ~= "table" then
                            t = _self
                        end
                        local show = t ~= nil and t ~= ""
                        TitleLbl.Text = t or ""
                        TitleLbl.Visible = show
                        Tween(TitleLbl, {Size = UDim2.new(1, 0, 0, show and 16 or 0)}, 0.2)
                        Tween(ContentLbl, {Position = show and UDim2.new(0, 0, 0, 22) or UDim2.new(0, 0, 0, 0)}, 0.2)
                    end

                    local function SetContent(_self, c)
                        if c == nil and _self ~= nil and type(_self) ~= "table" then
                            c = _self
                        end
                        ContentLbl.Text = c or ""
                    end

                    local ParaHandle = {}
                    ParaHandle.SetTitle = SetTitle
                    ParaHandle.SetContent = SetContent

                    return ParaHandle
                end

                function Elements:AddToggle(name, default, callback, infoData)
                    local state = default or false
                    local TogFrame = Create("Frame", {Parent = ItemContainer, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24)})
                    
                    Create("TextLabel", {Parent = TogFrame, Text = name, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(1, -60, 1, 0), Position = UDim2.new(0, 10, 0, 0), TextXAlignment = Enum.TextXAlignment.Left})
                    
                    local Lever = Create("TextButton", {Parent = TogFrame, Text = "", BackgroundColor3 = state and AccentColor or Color3.fromRGB(92, 32, 32), Size = UDim2.new(0, 36, 0, 18), Position = UDim2.new(1, -46, 0.5, -9), AutoButtonColor = false})
                    Create("UICorner", {Parent = Lever, CornerRadius = UDim.new(1, 0)})
                    AddBounce(Lever)
                    
                    local Knob = Create("Frame", {Parent = Lever, BackgroundColor3 = Color3.fromRGB(255, 255, 255), Size = UDim2.new(0, 14, 0, 14), Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)})
                    Create("UICorner", {Parent = Knob, CornerRadius = UDim.new(1, 0)})

                    local function internalSet(val)
                        state = val
                        Tween(Lever, {BackgroundColor3 = state and AccentColor or Color3.fromRGB(92, 32, 32)}, 0.3)
                        Tween(Knob, {Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)}, 0.3)
                        if callback then callback(state) end
                    end

                    Lever.MouseButton1Click:Connect(function() internalSet(not state) end)
                    AddInfoIcon(TogFrame, UDim2.new(1, -70, 0.5, -8), infoData)

                    if callback then callback(state) end

                    Window.ConfigElements[name] = { Set = internalSet, Get = function() return state end }
                    return TogFrame
                end

                function Elements:AddCustom(height)
                    return Create("Frame", {Parent = ItemContainer, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height)})
                end

                function Elements:AddSlider(name, min, max, default, callback, infoData)
                    local val = default or min
                    local SliFrame = Create("Frame", {Parent = ItemContainer, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 45)})
                    
                    Create("TextLabel", {Parent = SliFrame, Text = name, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 15), Position = UDim2.new(0, 10, 0, 0), TextXAlignment = Enum.TextXAlignment.Left})
                    local ValTxt = Create("TextLabel", {Parent = SliFrame, Text = tostring(val), Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TextColor, BackgroundTransparency = 1, Size = UDim2.new(0, 30, 0, 15), Position = UDim2.new(1, -40, 0, 0), TextXAlignment = Enum.TextXAlignment.Right})
                    
                    local TrackBase = Create("Frame", {Parent = SliFrame, BackgroundColor3 = BackgroundColor, Size = UDim2.new(1, -20, 0, 6), Position = UDim2.new(0, 10, 0, 25)})
                    Create("UICorner", {Parent = TrackBase, CornerRadius = UDim.new(1, 0)})
                    Create("UIStroke", {Parent = TrackBase, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})

                    local Fill = Create("Frame", {Parent = TrackBase, BackgroundColor3 = AccentColor, Size = UDim2.new((val-min)/(max-min), 0, 1, 0)})
                    Create("UICorner", {Parent = Fill, CornerRadius = UDim.new(1, 0)})
                    local Knob = Create("Frame", {Parent = Fill, BackgroundColor3 = Color3.fromRGB(255, 255, 255), Size = UDim2.new(0, 12, 0, 12), Position = UDim2.new(1, -6, 0.5, -6)})
                    Create("UICorner", {Parent = Knob, CornerRadius = UDim.new(1, 0)})

                    local function internalSet(v)
                        val = math.clamp(v, min, max)
                        ValTxt.Text = tostring(val)
                        Tween(Fill, {Size = UDim2.new((val-min)/(max-min), 0, 1, 0)}, 0.1)
                        if callback then callback(val) end
                    end

                    local dragging = false
                    local function Update(input)
                        local pos = math.clamp((input.Position.X - TrackBase.AbsolutePosition.X) / TrackBase.AbsoluteSize.X, 0, 1)
                        internalSet(math.floor(min + ((max - min) * pos)))
                    end

                    Knob.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true end end)
                    UserInputService.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end end)
                    UserInputService.InputChanged:Connect(function(input) if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then Update(input) end end)
                    AddInfoIcon(SliFrame, UDim2.new(1, -65, 0, 0), infoData)

                    if callback then callback(val) end

                    Window.ConfigElements[name] = { Set = internalSet, Get = function() return val end }
                end

                function Elements:AddDropdown(name, options, isMulti, default, callback, infoData)
                    local selected
                    if isMulti then
                        selected = (type(default) == "table") and default or {}
                    else
                        selected = (default ~= nil) and default or (options[1] or nil)
                    end
                    local dropped = false
                    local optionButtons = {}
                    local optionValues = {} 
                    local maxVisible = math.min(#options, 6)
                    local listHeight = math.max(maxVisible, 1) * 25
                    local dropOpenHeight = 50 + 32 + listHeight
                    
                    local DropFrame = Create("Frame", {Parent = ItemContainer, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50), ClipsDescendants = true})
                    Create("TextLabel", {Parent = DropFrame, Text = name, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 15), Position = UDim2.new(0, 10, 0, 0), TextXAlignment = Enum.TextXAlignment.Left})
                    
                    local MainBtn = Create("TextButton", {Parent = DropFrame, Text = isMulti and "Select Options..." or "Select...", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TextColor, BackgroundColor3 = BackgroundColor, Size = UDim2.new(1, -20, 0, 26), Position = UDim2.new(0, 10, 0, 20), AutoButtonColor = false, TextXAlignment = Enum.TextXAlignment.Left})
                    Create("UIPadding", {Parent = MainBtn, PaddingLeft = UDim.new(0, 8)})
                    Create("UICorner", {Parent = MainBtn, CornerRadius = UDim.new(0, 4)})
                    Create("UIStroke", {Parent = MainBtn, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})
                    AddBounce(MainBtn, 0.98)
                    local Arrow = Create("TextLabel", {Parent = MainBtn, Text = "▼", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(0, 20, 1, 0), Position = UDim2.new(1, -28, 0, 0)})

                    local SearchBox = Create("TextBox", {Parent = DropFrame, PlaceholderText = "Search...", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TextColor, BackgroundColor3 = Color3.fromRGB(24, 8, 10), Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0, 10, 0, 50), TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, Visible = false})
                    Create("UIPadding", {Parent = SearchBox, PaddingLeft = UDim.new(0, 8)})
                    Create("UICorner", {Parent = SearchBox, CornerRadius = UDim.new(0, 4)})
                    local SearchStroke = Create("UIStroke", {Parent = SearchBox, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})

                    local ListFrame = Create("ScrollingFrame", {Parent = DropFrame, BackgroundColor3 = BackgroundColor, Size = UDim2.new(1, -20, 0, listHeight), Position = UDim2.new(0, 10, 0, 78), CanvasSize = UDim2.new(0, 0, 0, #options * 25), ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.fromRGB(80, 80, 85), BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.Always})
                    Create("UICorner", {Parent = ListFrame, CornerRadius = UDim.new(0, 4)})
                    local DList = Create("UIListLayout", {Parent = ListFrame, SortOrder = Enum.SortOrder.LayoutOrder})

                    local function ToDisplay(v)
                        if v == nil then return "" end
                        return tostring(v)
                    end

                    local function ValuesEqual(a, b)
                        return a == b
                    end

                    local function UpdateText()
                        if isMulti then
                            local txt = ""
                            for _, v in pairs(selected) do txt = txt .. ToDisplay(v) .. ", " end
                            MainBtn.Text = txt == "" and "Select Options..." or txt:sub(1, -3)
                        else
                            MainBtn.Text = (selected ~= nil) and ToDisplay(selected) or "Select..."
                        end
                    end

                    local function internalSet(v)
                        selected = v
                        UpdateText()
                        for _, btn in ipairs(optionButtons) do
                            local optVal = optionValues[btn]
                            local isSel = false
                            if isMulti then
                                isSel = type(selected) == "table" and table.find(selected, optVal) ~= nil
                            else
                                isSel = ValuesEqual(selected, optVal)
                            end
                            Tween(btn, {TextColor3 = isSel and TextColor or SubTextColor}, 0.2)
                            Tween(btn:FindFirstChild("Frame"), {Size = isSel and UDim2.new(1, 0, 1, 0) or UDim2.new(0, 0, 1, 0)}, 0.2)
                        end
                        if callback then callback(selected) end
                    end

                    local function RenderOptions(newOptions)
                        options = newOptions or options

                        for _, btn in ipairs(optionButtons) do
                            btn:Destroy()
                        end
                        optionButtons = {}
                        optionValues = {}

                        for _, opt in pairs(options) do
                            local isInitialSelected = (not isMulti and ValuesEqual(selected, opt))
                                or (isMulti and type(selected) == "table" and table.find(selected, opt) ~= nil)
                            local OptBtn = Create("TextButton", {Parent = ListFrame, Text = ToDisplay(opt), Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = isInitialSelected and TextColor or SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 25), AutoButtonColor = false})
                            local Check = Create("Frame", {Parent = OptBtn, BackgroundColor3 = AccentColor, Size = isInitialSelected and UDim2.new(1, 0, 1, 0) or UDim2.new(0, 0, 1, 0), BackgroundTransparency = 0.8})
                            table.insert(optionButtons, OptBtn)
                            optionValues[OptBtn] = opt

                            OptBtn.MouseButton1Click:Connect(function()
                                if isMulti then
                                    local idx = table.find(selected, opt)
                                    if idx then
                                        table.remove(selected, idx)
                                    else
                                        table.insert(selected, opt)
                                    end
                                    internalSet(selected)
                                else
                                    internalSet(opt)
                                    dropped = false
                                    Tween(Arrow, {Rotation = 0}, 0.3)
                                    Tween(DropFrame, {Size = UDim2.new(1, 0, 0, 50)}, 0.3)
                                    SearchBox.Visible = false
                                end
                            end)
                        end

                        maxVisible = math.min(#options, 6)
                        listHeight = math.max(maxVisible, 1) * 25

                        ListFrame.CanvasSize = UDim2.new(0, 0, 0, DList.AbsoluteContentSize.Y)

                        if dropped then
                            local dynamicHeight = math.min(DList.AbsoluteContentSize.Y, listHeight)
                            local newOpenHeight = 50 + 32 + dynamicHeight
                            ListFrame.Size = UDim2.new(1, -20, 0, dynamicHeight)
                            Tween(DropFrame, {Size = UDim2.new(1, 0, 0, newOpenHeight)}, 0.1)
                        end
                    end

                    local function RefreshOptions(newOptions, preserveSelection)
                        newOptions = newOptions or options
                        preserveSelection = (preserveSelection == nil) and true or preserveSelection

                        if isMulti then
                            if preserveSelection and type(selected) == "table" then
                                local kept = {}
                                for _, v in ipairs(selected) do
                                    if table.find(newOptions, v) then table.insert(kept, v) end
                                end
                                selected = kept
                            else
                                selected = {}
                            end
                        else
                            if not (preserveSelection and table.find(newOptions, selected)) then
                                selected = newOptions[1]
                            end
                        end

                        RenderOptions(newOptions)
                        UpdateText()
                        if callback then callback(selected) end
                    end

                    RenderOptions(options)
                    UpdateText()

                    SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
                        local q = SearchBox.Text:lower()
                        for _, btn in ipairs(optionButtons) do
                            if q == "" or string.find(btn.Text:lower(), q, 1, true) then btn.Visible = true else btn.Visible = false end
                        end
                    end)

                    DList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                        ListFrame.CanvasSize = UDim2.new(0, 0, 0, DList.AbsoluteContentSize.Y)
                        if dropped then
                            local dynamicHeight = math.min(DList.AbsoluteContentSize.Y, listHeight)
                            local newOpenHeight = 50 + 32 + dynamicHeight
                            ListFrame.Size = UDim2.new(1, -20, 0, dynamicHeight)
                            Tween(DropFrame, {Size = UDim2.new(1, 0, 0, newOpenHeight)}, 0.1)
                        end
                    end)

                    MainBtn.MouseButton1Click:Connect(function()
                        dropped = not dropped
                        if dropped then
                            SearchBox.Visible = true
                            SearchBox.Text = ""
                            Tween(Arrow, {Rotation = 180}, 0.3)
                            local dynamicHeight = math.min(DList.AbsoluteContentSize.Y, listHeight)
                            local newOpenHeight = 50 + 32 + dynamicHeight
                            ListFrame.Size = UDim2.new(1, -20, 0, dynamicHeight)
                            Tween(DropFrame, {Size = UDim2.new(1, 0, 0, newOpenHeight)}, 0.3)
                        else
                            SearchBox.Visible = false
                            Tween(Arrow, {Rotation = 0}, 0.3)
                            Tween(DropFrame, {Size = UDim2.new(1, 0, 0, 50)}, 0.3)
                        end
                    end)
                    AddInfoIcon(DropFrame, UDim2.new(1, -25, 0, 0), infoData)

                    if callback then callback(selected) end

                    Window.ConfigElements[name] = { Set = internalSet, Get = function() return selected end }

                    local DropdownHandle = {}
                    DropdownHandle.Refresh = function(_self, newOptions, preserveSelection)
                        RefreshOptions(newOptions, preserveSelection)
                    end
                    DropdownHandle.RefreshOptions = DropdownHandle.Refresh
                    DropdownHandle.SetOptions = DropdownHandle.Refresh
                    DropdownHandle.Set = internalSet
                    DropdownHandle.Get = function() return selected end
                    return DropdownHandle
                end

                function Elements:AddTextbox(name, placeholder, default, callback, infoData)
                    local TxtFrame = Create("Frame", {Parent = ItemContainer, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50)})
                    Create("TextLabel", {Parent = TxtFrame, Text = name, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 15), Position = UDim2.new(0, 10, 0, 0), TextXAlignment = Enum.TextXAlignment.Left})
                    local Input = Create("TextBox", {Parent = TxtFrame, PlaceholderText = placeholder or "Type here...", Text = default ~= nil and tostring(default) or "", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TextColor, BackgroundColor3 = BackgroundColor, Size = UDim2.new(1, -20, 0, 26), Position = UDim2.new(0, 10, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false})
                    Create("UIPadding", {Parent = Input, PaddingLeft = UDim.new(0, 8)})
                    Create("UICorner", {Parent = Input, CornerRadius = UDim.new(0, 4)})
                    local Stroke = Create("UIStroke", {Parent = Input, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})

                    local function internalSet(v)
                        Input.Text = tostring(v)
                        if callback then callback(v) end
                    end

                    Input.FocusLost:Connect(function(enterPressed) internalSet(Input.Text) end)
                    AddInfoIcon(TxtFrame, UDim2.new(1, -25, 0, 0), infoData)

                    if callback then callback(Input.Text) end

                    Window.ConfigElements[name] = { Set = internalSet, Get = function() return Input.Text end }
                end

                function Elements:AddColorPicker(name, defaultColor, callback, infoData)
                    local color = Color3.fromRGB(255, 255, 255)
                    if typeof(defaultColor) == "Color3" then
                        color = defaultColor
                    elseif type(defaultColor) == "string" then
                        local okHex, cHex = pcall(function() return Color3.fromHex(defaultColor) end)
                        if okHex then color = cHex end
                    end
                    local h, s, v_hsv = color:ToHSV()
                    local dropped = false
                    
                    local CFrame = Create("Frame", {Parent = ItemContainer, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), ClipsDescendants = true})
                    Create("TextLabel", {Parent = CFrame, Text = name, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(1, -60, 0, 30), Position = UDim2.new(0, 10, 0, 0), TextXAlignment = Enum.TextXAlignment.Left})
                    local DisplayBtn = Create("TextButton", {Parent = CFrame, Text = "", BackgroundColor3 = color, Size = UDim2.new(0, 30, 0, 16), Position = UDim2.new(1, -40, 0.5, -8), AutoButtonColor = false})
                    Create("UICorner", {Parent = DisplayBtn, CornerRadius = UDim.new(0, 4)})
                    Create("UIStroke", {Parent = DisplayBtn, Color = Color3.fromRGB(255,255,255), Transparency = 0.8, Thickness = 1})
                    AddBounce(DisplayBtn)

                    local PickerArea = Create("Frame", {Parent = CFrame, BackgroundColor3 = BackgroundColor, Size = UDim2.new(1, -20, 0, 140), Position = UDim2.new(0, 10, 0, 35)})
                    Create("UICorner", {Parent = PickerArea, CornerRadius = UDim.new(0, 4)})

                    local PickerClose = Create("TextButton", {Parent = PickerArea, Text = "X", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = SubTextColor, BackgroundColor3 = Color3.fromRGB(30, 20, 20), Size = UDim2.new(0, 18, 0, 18), Position = UDim2.new(1, -22, 0, 4), ZIndex = 50, AutoButtonColor = false})
                    Create("UICorner", {Parent = PickerClose, CornerRadius = UDim.new(0, 4)})
                    AddBounce(PickerClose)
                    
                    PickerClose.MouseEnter:Connect(function() Tween(PickerClose, {TextColor3 = Color3.fromRGB(255, 60, 60)}, 0.2) end)
                    PickerClose.MouseLeave:Connect(function() Tween(PickerClose, {TextColor3 = SubTextColor}, 0.2) end)
                    PickerClose.MouseButton1Click:Connect(function() dropped = false Tween(CFrame, {Size = UDim2.new(1, 0, 0, 30)}, 0.3) end)

                    local SVMap = Create("TextButton", {Parent = PickerArea, Text = "", BackgroundColor3 = Color3.fromHSV(h, 1, 1), Size = UDim2.new(1, -45, 0, 90), Position = UDim2.new(0, 10, 0, 10), AutoButtonColor = false, Active = true})
                    Create("UICorner", {Parent = SVMap, CornerRadius = UDim.new(0, 4)})
                    
                    local WhiteGrad = Create("Frame", {Parent = SVMap, Size = UDim2.new(1,0,1,0), BackgroundColor3 = Color3.new(1,1,1), ZIndex = 2})
                    Create("UIGradient", {Parent = WhiteGrad, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)}), Rotation = 0})
                    Create("UICorner", {Parent = WhiteGrad, CornerRadius = UDim.new(0, 4)})

                    local BlackGrad = Create("Frame", {Parent = SVMap, Size = UDim2.new(1,0,1,0), BackgroundColor3 = Color3.new(0,0,0), ZIndex = 3})
                    Create("UIGradient", {Parent = BlackGrad, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)}), Rotation = 90})
                    Create("UICorner", {Parent = BlackGrad, CornerRadius = UDim.new(0, 4)})

                    local SVRing = Create("Frame", {Parent = BlackGrad, Size = UDim2.new(0, 10, 0, 10), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(s, 0, 1-v_hsv, 0), BackgroundColor3 = Color3.new(1,1,1), ZIndex = 4})
                    Create("UICorner", {Parent = SVRing, CornerRadius = UDim.new(1, 0)})
                    Create("UIStroke", {Parent = SVRing, Color = Color3.new(0,0,0), Thickness = 1})

                    local HueSlider = Create("TextButton", {Parent = PickerArea, Text = "", Size = UDim2.new(1, -20, 0, 15), Position = UDim2.new(0, 10, 0, 110), AutoButtonColor = false, BackgroundColor3 = Color3.new(1,1,1), Active = true})
                    Create("UICorner", {Parent = HueSlider, CornerRadius = UDim.new(0, 4)})
                    local HueGradient = Create("UIGradient", {Parent = HueSlider, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)), ColorSequenceKeypoint.new(0.167, Color3.fromRGB(255, 255, 0)), ColorSequenceKeypoint.new(0.333, Color3.fromRGB(0, 255, 0)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)), ColorSequenceKeypoint.new(0.667, Color3.fromRGB(0, 0, 255)), ColorSequenceKeypoint.new(0.833, Color3.fromRGB(255, 0, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0))})})
                    local HueRing = Create("Frame", {Parent = HueSlider, Size = UDim2.new(0, 6, 0, 15), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(h, 0, 0.5, 0), BackgroundColor3 = Color3.new(1,1,1)})
                    Create("UICorner", {Parent = HueRing, CornerRadius = UDim.new(0, 2)})
                    Create("UIStroke", {Parent = HueRing, Color = Color3.new(0,0,0), Thickness = 1})

                    local function internalSet(hexString)
                        local s_check, c = pcall(function() return Color3.fromHex(hexString) end)
                        if s_check then
                            color = c
                            h, s, v_hsv = color:ToHSV()
                            DisplayBtn.BackgroundColor3 = color
                            SVMap.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                            SVRing.Position = UDim2.new(s, 0, 1-v_hsv, 0)
                            HueRing.Position = UDim2.new(h, 0, 0.5, 0)
                            if callback then callback(color) end
                        end
                    end

                    local function UpdateColor()
                        color = Color3.fromHSV(h, s, v_hsv)
                        DisplayBtn.BackgroundColor3 = color
                        SVMap.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                        if callback then callback(color) end
                    end

                    local draggingSV = false
                    local draggingHue = false
                    
                    SVMap.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingSV = true if PageObj and PageObj.Scroll then PageObj.Scroll.ScrollingEnabled = false end end end)
                    HueSlider.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingHue = true if PageObj and PageObj.Scroll then PageObj.Scroll.ScrollingEnabled = false end end end)
                    UserInputService.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingSV = false draggingHue = false if PageObj and PageObj.Scroll then PageObj.Scroll.ScrollingEnabled = true end end end)

                    UserInputService.InputChanged:Connect(function(input)
                        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                            if draggingSV then
                                local relX = math.clamp((input.Position.X - SVMap.AbsolutePosition.X) / SVMap.AbsoluteSize.X, 0, 1)
                                local relY = math.clamp((input.Position.Y - SVMap.AbsolutePosition.Y) / SVMap.AbsoluteSize.Y, 0, 1)
                                s = relX
                                v_hsv = 1 - relY
                                SVRing.Position = UDim2.new(s, 0, 1-v_hsv, 0)
                                UpdateColor()
                            elseif draggingHue then
                                local relX = math.clamp((input.Position.X - HueSlider.AbsolutePosition.X) / HueSlider.AbsoluteSize.X, 0, 1)
                                h = relX
                                HueRing.Position = UDim2.new(h, 0, 0.5, 0)
                                UpdateColor()
                            end
                        end
                    end)

                    DisplayBtn.MouseButton1Click:Connect(function() dropped = not dropped Tween(CFrame, {Size = UDim2.new(1, 0, 0, dropped and 185 or 30)}, 0.3) end)
                    AddInfoIcon(CFrame, UDim2.new(1, -65, 0, 7), infoData)

                    if callback then callback(color) end

                    Window.ConfigElements[name] = { Set = internalSet, Get = function() return color:ToHex() end }
                end

                function Elements:AddConfigManager(folderName)
                    folderName = folderName or "MarvenRizSave"
                    if not _isfolder(folderName) then _makefolder(folderName) end

                    local function ReadAutoloadData()
                        local ok, raw = pcall(function() return _readfile(folderName .. "/autoload.json") end)
                        if ok and raw and raw ~= "" then
                            local okDecode, data = pcall(function() return HttpService:JSONDecode(raw) end)
                            if okDecode and type(data) == "table" then return data end
                        end
                        return {Enabled = false, Path = nil}
                    end

                    local function WriteAutoloadData(data)
                        if not _isfolder(folderName) then _makefolder(folderName) end
                        local okEncode, encoded = pcall(function() return HttpService:JSONEncode(data) end)
                        if okEncode then _writefile(folderName .. "/autoload.json", encoded) end
                    end

                    local ManagerFrame = Create("Frame", {Parent = ItemContainer, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 280)})
                    
                    local ManagerSearch = Create("TextBox", {Parent = ManagerFrame, PlaceholderText = "Search Saves Loader...", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TextColor, BackgroundColor3 = BackgroundColor, Size = UDim2.new(1, -20, 0, 26), Position = UDim2.new(0, 10, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false})
                    Create("UIPadding", {Parent = ManagerSearch, PaddingLeft = UDim.new(0, 8)})
                    Create("UICorner", {Parent = ManagerSearch, CornerRadius = UDim.new(0, 4)})
                    Create("UIStroke", {Parent = ManagerSearch, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})

                    local Monitor = Create("ScrollingFrame", {Parent = ManagerFrame, BackgroundColor3 = Color3.fromRGB(24, 8, 10), Size = UDim2.new(1, -20, 0, 110), Position = UDim2.new(0, 10, 0, 35), ScrollBarThickness = 2, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0)})
                    Create("UICorner", {Parent = Monitor, CornerRadius = UDim.new(0, 4)})
                    Create("UIStroke", {Parent = Monitor, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})
                    local MonitorLayout = Create("UIListLayout", {Parent = Monitor, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5)})
                    Create("UIPadding", {Parent = Monitor, PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5)})

                    MonitorLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                        Monitor.CanvasSize = UDim2.new(0, 0, 0, MonitorLayout.AbsoluteContentSize.Y + 10)
                    end)

                    local deleteMode = false
                    local editMode = false
                    local selectedForDelete = {}
                    local editTargetFile = ""

                    local AutoloadRow = Create("Frame", {Parent = ManagerFrame, BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 26), Position = UDim2.new(0, 10, 0, 150)})
                    Create("TextLabel", {Parent = AutoloadRow, Text = "Auto Load", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(1, -60, 1, 0), Position = UDim2.new(0, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Left})

                    local autoloadState = ReadAutoloadData().Enabled == true
                    local AutoloadLever = Create("TextButton", {Parent = AutoloadRow, Text = "", BackgroundColor3 = autoloadState and AccentColor or Color3.fromRGB(92, 32, 32), Size = UDim2.new(0, 36, 0, 18), Position = UDim2.new(1, -36, 0.5, -9), AutoButtonColor = false})
                    Create("UICorner", {Parent = AutoloadLever, CornerRadius = UDim.new(1, 0)})
                    AddBounce(AutoloadLever)
                    local AutoloadKnob = Create("Frame", {Parent = AutoloadLever, BackgroundColor3 = Color3.fromRGB(255, 255, 255), Size = UDim2.new(0, 14, 0, 14), Position = autoloadState and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)})
                    Create("UICorner", {Parent = AutoloadKnob, CornerRadius = UDim.new(1, 0)})

                    AutoloadLever.MouseButton1Click:Connect(function()
                        local data = ReadAutoloadData()
                        if not autoloadState and not data.Path then
                            Library:Notify({Title = "Auto Load", Description = "Pick a saved config with the star (☆) first, then enable Auto Load.", Duration = 3})
                            return
                        end
                        autoloadState = not autoloadState
                        data.Enabled = autoloadState
                        WriteAutoloadData(data)
                        Tween(AutoloadLever, {BackgroundColor3 = autoloadState and AccentColor or Color3.fromRGB(92, 32, 32)}, 0.3)
                        Tween(AutoloadKnob, {Position = autoloadState and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)}, 0.3)
                        Library:Notify({
                            Title = "Auto Load " .. (autoloadState and "Enabled" or "Disabled"),
                            Description = autoloadState and "Your remembered config will now load automatically on startup." or "Auto Load turned off. Your remembered config is still saved.",
                            Duration = 3
                        })
                    end)

                    local Controls = Create("Frame", {Parent = ManagerFrame, BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 80), Position = UDim2.new(0, 10, 0, 185)})

                    local NameBox = Create("TextBox", {Parent = Controls, PlaceholderText = "Enter save name...", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TextColor, BackgroundColor3 = BackgroundColor, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false})
                    Create("UIPadding", {Parent = NameBox, PaddingLeft = UDim.new(0, 8)})
                    Create("UICorner", {Parent = NameBox, CornerRadius = UDim.new(0, 4)})
                    Create("UIStroke", {Parent = NameBox, Color = Color3.fromRGB(92, 32, 32), Thickness = 1})

                    local CreateBtn = Create("TextButton", {Parent = Controls, Text = "Create Save", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.fromRGB(255,255,255), BackgroundColor3 = Color3.fromRGB(190, 140, 255), Size = UDim2.new(0.5, -5, 0, 26), Position = UDim2.new(0, 0, 0, 35), AutoButtonColor = false})
                    Create("UICorner", {Parent = CreateBtn, CornerRadius = UDim.new(0, 4)})
                    AddBounce(CreateBtn)

                    local DeleteTogBtn = Create("TextButton", {Parent = Controls, Text = "Delete Mode: OFF", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TextColor, BackgroundColor3 = Color3.fromRGB(92, 32, 32), Size = UDim2.new(0.5, -5, 0, 26), Position = UDim2.new(0.5, 5, 0, 35), AutoButtonColor = false})
                    Create("UICorner", {Parent = DeleteTogBtn, CornerRadius = UDim.new(0, 4)})
                    AddBounce(DeleteTogBtn)

                    local ActionArea = Create("Frame", {Parent = Controls, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 0, 35), Visible = false})
                    
                    local ConfirmActionBtn = Create("TextButton", {Parent = ActionArea, Text = "Confirm", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.fromRGB(255,255,255), BackgroundColor3 = Color3.fromRGB(200, 50, 50), Size = UDim2.new(0.5, -5, 0, 26), Position = UDim2.new(0, 0, 0, 0), AutoButtonColor = false})
                    Create("UICorner", {Parent = ConfirmActionBtn, CornerRadius = UDim.new(0, 4)})
                    AddBounce(ConfirmActionBtn)

                    local CancelActionBtn = Create("TextButton", {Parent = ActionArea, Text = "Cancel", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TextColor, BackgroundColor3 = Color3.fromRGB(60, 60, 65), Size = UDim2.new(0.5, -5, 0, 26), Position = UDim2.new(0.5, 5, 0, 0), AutoButtonColor = false})
                    Create("UICorner", {Parent = CancelActionBtn, CornerRadius = UDim.new(0, 4)})
                    AddBounce(CancelActionBtn)

                    AddInfoIcon(ManagerFrame, UDim2.new(1, -20, 0, -22), {
                        Title = "Saves Loader Config Protocol",
                        Description = "Welcome to the Saves System. Here are your instructions:\n\n" ..
                        "1. Create a Save: Type a name in the text box below and click 'Create Save'. This executes the configuration saving.\n" ..
                        "2. Create a Name: Any string is valid. Naming it the exact same as an existing save will not overwrite the old one; it inherently creates a new duplicate file seamlessly.\n" ..
                        "3. Delete a Save Loader: Click 'Delete Mode: OFF' to toggle it ON. Click the file you want deleted (it turns red). Click 'Delete Selected'. A prompt will appear; click Yes to permanently erase.\n" ..
                        "4. Saves Loader Functionality: The system pulls all modified user data (Toggles, Sliders, Colors) and exports it securely as JSON to your workspace. Clicking 'Load' pulls it back in.\n" ..
                        "5. Edit / Overwrite: Click 'Edit' on a save. Change the name inside the input box, then click 'Save Edit'. This effectively edits the target.\n" ..
                        "6. Unedit Saves Loader: If you mistakenly clicked 'Edit' or 'Delete Mode', simply click the 'Cancel' button to back out without causing changes."
                    })

                    local InternalConfirmPopup = Create("Frame", {Parent = ManagerFrame, BackgroundColor3 = Color3.fromRGB(34, 10, 12), Size = UDim2.new(1, -20, 1, -20), Position = UDim2.new(0, 10, 0, 10), ZIndex = 60, BackgroundTransparency = 1, Visible = false})
                    Create("UICorner", {Parent = InternalConfirmPopup, CornerRadius = UDim.new(0, 8)})
                    Create("UIStroke", {Parent = InternalConfirmPopup, Color = Color3.fromRGB(180, 50, 50), Thickness = 1, Transparency = 1})
                    
                    local P_Title = Create("TextLabel", {Parent = InternalConfirmPopup, Text = "Confirm Deletion?", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.fromRGB(255, 60, 60), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 0, 40), TextTransparency = 1, ZIndex = 61})
                    local P_Desc = Create("TextLabel", {Parent = InternalConfirmPopup, Text = "You are about to delete these specific saves loaders permanently.", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = SubTextColor, BackgroundTransparency = 1, Size = UDim2.new(1, -40, 0, 40), Position = UDim2.new(0, 20, 0, 70), TextWrapped = true, TextTransparency = 1, ZIndex = 61})
                    
                    local P_Yes = Create("TextButton", {Parent = InternalConfirmPopup, Text = "Yes", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(255, 255, 255), BackgroundColor3 = Color3.fromRGB(180, 50, 50), Size = UDim2.new(0.5, -30, 0, 30), Position = UDim2.new(0, 20, 0, 130), AutoButtonColor = false, BackgroundTransparency = 1, TextTransparency = 1, ZIndex = 61})
                    Create("UICorner", {Parent = P_Yes, CornerRadius = UDim.new(0, 4)})
                    AddBounce(P_Yes)
                    
                    local P_No = Create("TextButton", {Parent = InternalConfirmPopup, Text = "No", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = TextColor, BackgroundColor3 = Color3.fromRGB(92, 32, 32), Size = UDim2.new(0.5, -30, 0, 30), Position = UDim2.new(0.5, 10, 0, 130), AutoButtonColor = false, BackgroundTransparency = 1, TextTransparency = 1, ZIndex = 61})
                    Create("UICorner", {Parent = P_No, CornerRadius = UDim.new(0, 4)})
                    AddBounce(P_No)

                    local function HideInternalPopup()
                        Tween(InternalConfirmPopup, {BackgroundTransparency = 1}, 0.3)
                        Tween(InternalConfirmPopup:FindFirstChild("UIStroke"), {Transparency = 1}, 0.3)
                        Tween(P_Title, {TextTransparency = 1}, 0.3)
                        Tween(P_Desc, {TextTransparency = 1}, 0.3)
                        Tween(P_Yes, {BackgroundTransparency = 1, TextTransparency = 1}, 0.3)
                        Tween(P_No, {BackgroundTransparency = 1, TextTransparency = 1}, 0.3)
                        task.wait(0.3)
                        InternalConfirmPopup.Visible = false
                    end

                    local function RefreshMonitor()
                        for _, v in ipairs(Monitor:GetChildren()) do if v:IsA("Frame") then v:Destroy() end end
                        selectedForDelete = {}

                        local currentAutoload = ReadAutoloadData().Path

                        local files = _listfiles(folderName)
                        for _, filepath in ipairs(files) do
                            local rawName = filepath:match("([^/\\]+)%.json$")
                            if rawName and not IsAutoloadFile(filepath) then
                                local displayFName = rawName:gsub("_%d+%.%d+$", ""):gsub("_%d+$", "")
                                local isAutoload = (currentAutoload == filepath)

                                local Row = Create("Frame", {Parent = Monitor, BackgroundColor3 = BackgroundColor, Size = UDim2.new(1, 0, 0, 30)})
                                Create("UICorner", {Parent = Row, CornerRadius = UDim.new(0, 4)})
                                
                                local Title = Create("TextLabel", {Parent = Row, Text = displayFName, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TextColor, BackgroundTransparency = 1, Size = UDim2.new(1, -84, 1, 0), Position = UDim2.new(0, 10, 0, 0), TextXAlignment = Enum.TextXAlignment.Left})
                                
                                local StarBtn = Create("TextButton", {Parent = Row, Text = isAutoload and "★" or "☆", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = isAutoload and Color3.fromRGB(255, 215, 0) or SubTextColor, BackgroundColor3 = Color3.fromRGB(92, 32, 32), Size = UDim2.new(0, 22, 0, 20), Position = UDim2.new(1, -103, 0.5, -10), AutoButtonColor = false})
                                Create("UICorner", {Parent = StarBtn, CornerRadius = UDim.new(0, 4)})
                                AddBounce(StarBtn)

                                local LoadBtn = Create("TextButton", {Parent = Row, Text = "Load", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = TextColor, BackgroundColor3 = Color3.fromRGB(45, 120, 60), Size = UDim2.new(0, 32, 0, 20), Position = UDim2.new(1, -77, 0.5, -10), AutoButtonColor = false})
                                Create("UICorner", {Parent = LoadBtn, CornerRadius = UDim.new(0, 4)})
                                AddBounce(LoadBtn)

                                local EditBtn = Create("TextButton", {Parent = Row, Text = "Edit", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = TextColor, BackgroundColor3 = Color3.fromRGB(150, 100, 45), Size = UDim2.new(0, 30, 0, 20), Position = UDim2.new(1, -40, 0.5, -10), AutoButtonColor = false})
                                Create("UICorner", {Parent = EditBtn, CornerRadius = UDim.new(0, 4)})
                                AddBounce(EditBtn)

                                local SelectionMask = Create("TextButton", {Parent = Row, Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, -110, 1, 0), ZIndex = 2})
                                
                                SelectionMask.MouseButton1Click:Connect(function()
                                    if deleteMode then
                                        if selectedForDelete[filepath] then
                                            selectedForDelete[filepath] = nil
                                            Tween(Row, {BackgroundColor3 = BackgroundColor}, 0.2)
                                        else
                                            selectedForDelete[filepath] = true
                                            Tween(Row, {BackgroundColor3 = Color3.fromRGB(180, 50, 50)}, 0.2)
                                        end
                                    end
                                end)

                                StarBtn.MouseButton1Click:Connect(function()
                                    if deleteMode or editMode then return end
                                    local data = ReadAutoloadData()
                                    if isAutoload then
                                        data.Path = nil
                                        WriteAutoloadData(data)
                                        Library:Notify({Title = "Autoload Target Cleared", Description = displayFName .. " is no longer the remembered Auto Load config."})
                                    else
                                        data.Path = filepath
                                        WriteAutoloadData(data)
                                        Library:Notify({Title = "Autoload Target Set", Description = displayFName .. " will be used when Auto Load is enabled."})
                                    end
                                    RefreshMonitor()
                                end)

                                LoadBtn.MouseButton1Click:Connect(function()
                                    if deleteMode or editMode then return end
                                    local s, data = pcall(function() return HttpService:JSONDecode(_readfile(filepath)) end)
                                    if s and type(data) == "table" then
                                        for k, v in pairs(data) do
                                            if Window.ConfigElements[k] and Window.ConfigElements[k].Set then
                                                local setOk, setErr = pcall(function() Window.ConfigElements[k].Set(v) end)
                                                if not setOk then
                                                    warn("[Saves Loader] Skipped key '" .. tostring(k) .. "': " .. tostring(setErr))
                                                end
                                            end
                                        end
                                        Library:Notify({Title = "Saves Loader", Description = "Successfully loaded " .. displayFName})
                                    end
                                end)

                                EditBtn.MouseButton1Click:Connect(function()
                                    if deleteMode then return end
                                    editMode = true
                                    editTargetFile = filepath
                                    NameBox.Text = displayFName
                                    CreateBtn.Visible = false
                                    DeleteTogBtn.Visible = false
                                    ActionArea.Visible = true
                                    ConfirmActionBtn.Text = "Save Edit"
                                    ConfirmActionBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 200)
                                end)
                            end
                        end
                    end

                    local function ExecuteSave(saveName)
                        local payload = {}
                        for k, el in pairs(Window.ConfigElements) do
                            if el.Get then payload[k] = el.Get() end
                        end
                        local encoded = HttpService:JSONEncode(payload)
                        local uniqueKey = tostring(math.floor(tick()))
                        local finalPath = folderName .. "/" .. saveName .. "_" .. uniqueKey .. ".json"
                        _writefile(finalPath, encoded)
                        RefreshMonitor()
                        Library:Notify({Title = "Saved Successfully", Description = "Config [" .. saveName .. "] secured."})
                    end

                    CreateBtn.MouseButton1Click:Connect(function()
                        if NameBox.Text ~= "" then ExecuteSave(NameBox.Text) end
                    end)

                    DeleteTogBtn.MouseButton1Click:Connect(function()
                        if editMode then return end
                        deleteMode = not deleteMode
                        DeleteTogBtn.Text = deleteMode and "Delete Mode: ON" or "Delete Mode: OFF"
                        Tween(DeleteTogBtn, {BackgroundColor3 = deleteMode and Color3.fromRGB(180, 50, 50) or Color3.fromRGB(92, 32, 32)}, 0.2)
                        
                        ActionArea.Visible = deleteMode
                        CreateBtn.Visible = not deleteMode
                        if deleteMode then
                            ConfirmActionBtn.Text = "Delete Selected"
                            ConfirmActionBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
                        else
                            RefreshMonitor()
                        end
                    end)

                    ConfirmActionBtn.MouseButton1Click:Connect(function()
                        if deleteMode then
                            InternalConfirmPopup.Visible = true
                            Tween(InternalConfirmPopup, {BackgroundTransparency = 0.1}, 0.3)
                            Tween(InternalConfirmPopup:FindFirstChild("UIStroke"), {Transparency = 0.5}, 0.3)
                            Tween(P_Title, {TextTransparency = 0}, 0.3)
                            Tween(P_Desc, {TextTransparency = 0}, 0.3)
                            Tween(P_Yes, {BackgroundTransparency = 0, TextTransparency = 0}, 0.3)
                            Tween(P_No, {BackgroundTransparency = 0, TextTransparency = 0}, 0.3)
                        elseif editMode then
                            local newName = NameBox.Text
                            if newName ~= "" then
                                pcall(function() _delfile(editTargetFile) end)
                                ExecuteSave(newName)
                            end
                            editMode = false
                            ActionArea.Visible = false
                            CreateBtn.Visible = true
                            DeleteTogBtn.Visible = true
                            RefreshMonitor()
                        end
                    end)

                    P_Yes.MouseButton1Click:Connect(function()
                        local autoData = ReadAutoloadData()
                        local autoCleared = false
                        for file, _ in pairs(selectedForDelete) do
                            pcall(function() _delfile(file) end)
                            if autoData.Path == file then
                                autoData.Path = nil
                                autoData.Enabled = false
                                autoCleared = true
                            end
                        end
                        if autoCleared then
                            WriteAutoloadData(autoData)
                            autoloadState = false
                            Tween(AutoloadLever, {BackgroundColor3 = Color3.fromRGB(92, 32, 32)}, 0.3)
                            Tween(AutoloadKnob, {Position = UDim2.new(0, 2, 0.5, -7)}, 0.3)
                        end
                        deleteMode = false
                        DeleteTogBtn.Text = "Delete Mode: OFF"
                        DeleteTogBtn.BackgroundColor3 = Color3.fromRGB(92, 32, 32)
                        ActionArea.Visible = false
                        CreateBtn.Visible = true
                        RefreshMonitor()
                        Library:Notify({Title = "Deletions Complete", Description = "Selected saves erased from system."})
                        HideInternalPopup()
                    end)

                    P_No.MouseButton1Click:Connect(function()
                        HideInternalPopup()
                    end)

                    CancelActionBtn.MouseButton1Click:Connect(function()
                        editMode = false
                        deleteMode = false
                        DeleteTogBtn.Text = "Delete Mode: OFF"
                        DeleteTogBtn.BackgroundColor3 = Color3.fromRGB(92, 32, 32)
                        ActionArea.Visible = false
                        CreateBtn.Visible = true
                        DeleteTogBtn.Visible = true
                        NameBox.Text = ""
                        RefreshMonitor()
                    end)

                    ManagerSearch:GetPropertyChangedSignal("Text"):Connect(function()
                        local q = ManagerSearch.Text:lower()
                        for _, v in ipairs(Monitor:GetChildren()) do
                            if v:IsA("Frame") then
                                local lbl = v:FindFirstChildOfClass("TextLabel")
                                if lbl then v.Visible = (q == "" or string.find(lbl.Text:lower(), q) ~= nil) end
                            end
                        end
                    end)

                    RefreshMonitor()
                end

                local function BuildInfo(config)
                    if config.Desc then
                        return {Title = config.Title, Description = config.Desc, Example = config.Example}
                    end
                    return nil
                end

                function Elements:Button(config)
                    config = config or {}
                    return self:AddButton(config.Title, config.Callback, BuildInfo(config))
                end

                function Elements:CopyButton(config)
                    config = config or {}
                    return self:AddCopyButton(config.Title, config.Text or config.Content, BuildInfo(config))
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
                    return self:AddSlider(config.Title, config.Min, config.Max, config.Value, config.Callback, BuildInfo(config))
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
            end
            return PageObj
        end

        if isDefault then
            TabBtn.BackgroundTransparency = 0
            Indicator.Size = UDim2.new(0, 3, 0, 18)
            Txt.TextColor3 = TextColor
            TabContent.Visible = true
            Window.CurrentTab = TabConfig
        end
        return TabConfig
    end
    Window.Gui = ScreenGui
    Library.SaveManager.Window = Window
    return Window
end

return Library
end)()

-- adapter: keeps this script's control API (Set / Get / Refresh, Flag)
local UI = (function()
	local UI = { Controls = {} }
	-- background artwork behind the menu (upload the picture to Roblox, paste its link)
	local HUB_BACKGROUND = ""
	-- paste the icon link here, e.g. "rbxassetid://123456" (title bar + minimized button)
	local HUB_ICON = "rbxassetid://101272699294629"
	local window

	function UI:Notify(title, text)
		Library:Notify({ Title = title, Description = text })
	end

	function UI:GetWindow()
		return window
	end

	function UI:Destroy()
		if window and window.Gui then window.Gui:Destroy() end
	end

	function UI:CreateWindow(title, subtitle)
		window = Library:CreateWindow({ Logo = HUB_ICON ~= "" and HUB_ICON or nil, SphereImage = HUB_ICON ~= "" and HUB_ICON or nil, SphereText = HUB_ICON == "", SphereWords = "N", SphereIconSize = 50, Title = title, Subtitle = subtitle, Size = UDim2.fromOffset(560, 390), SideBarWidth = 130, AccentColor = Color3.fromRGB(255, 188, 66) })
		if HUB_BACKGROUND ~= "" then
			local art = Instance.new("ImageLabel")
			art.Size = UDim2.fromScale(1, 1)
			art.BackgroundTransparency = 1
			art.Image = HUB_BACKGROUND
			art.ImageTransparency = 0.82
			art.ScaleType = Enum.ScaleType.Crop
			art.ZIndex = 0
			art.Parent = window.MainFrame
			Instance.new("UICorner", art).CornerRadius = UDim.new(0, 14)
		end
		local first = true
		local api = { Gui = window.Gui }
		function api:Layout() end
		function api:AddCategory(text) window:AddCategory(text) end
		function api:AddTab(name)
			local holder = window:CreateTab(name, first)
			local page = holder:CreatePage(name)
			first = false
			local tab, pages = {}, {}
			-- cho 2 khung trái/phải cao bằng nhau để các hàng thẳng nhau
			function tab:Pair(a, b)
				local limits = {}
				for i, group in ipairs({ a, b }) do
					limits[i] = Instance.new("UISizeConstraint")
					limits[i].Parent = group.Card
				end
				local function fit()
					local scale, node = 1, a.Card
					while node do
						local ui = node:FindFirstChildOfClass("UIScale")
						if ui then scale *= ui.Scale end
						node = node.Parent
					end
					local height = 30 + math.max(a.Items.AbsoluteSize.Y, b.Items.AbsoluteSize.Y) / math.max(scale, 0.01)
					for _, limit in ipairs(limits) do limit.MinSize = Vector2.new(0, math.ceil(height)) end
				end
				a.Items:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
				b.Items:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
				fit()
			end
			function tab:Section(sectionName, side, pageName, header)
				local target = page
				if pageName then
					pages[pageName] = pages[pageName] or holder:CreatePage(pageName)
					target = pages[pageName]
				end
				local section = target:CreateSection(sectionName, side, header)
				local group = { Card = section.Card, Items = section.Items }
				local function register(o, control)
					if o.Flag then UI.Controls[o.Flag] = control end
					return control
				end
				-- the library fires callbacks while building and refreshing; "ready" mutes those
				function group:Toggle(o)
					local ready, state = false, false
					local row = section:AddToggle(o.Name, false, function(v)
						state = v
						if ready and o.Callback then o.Callback(v) end
					end)
					ready = true
					local element = window.ConfigElements[o.Name]
					return register(o, {
						Row = row,
						Get = function() return state end,
						Set = function(_, v) element.Set(v) end,
					})
				end
				function group:Dropdown(o)
					local ready, value = false, nil
					local function copy(v)
						return type(v) == "table" and table.clone(v) or v
					end
					local default = o.Default
					if o.MultiSelect then default = table.clone(default or {}) end
					local handle = section:AddDropdown(o.Name, o.Options, o.MultiSelect, default, function(v)
						value = v
						if ready and o.Callback then o.Callback(copy(v)) end
					end)
					ready = true
					return register(o, {
						Get = function() return copy(value) end,
						Set = function(_, v) handle.Set(copy(v)) end,
						Refresh = function(_, options)
							local list = table.clone(options)
							local current = type(value) == "table" and value or { value }
							for _, v in ipairs(current) do
								if not table.find(list, v) then table.insert(list, v) end
							end
							ready = false
							handle:Refresh(list, true)
							ready = true
						end,
					})
				end
				function group:Slider(o)
					local ready, value = false, o.Default
					section:AddSlider(o.Name, o.Min, o.Max, o.Default, function(v)
						value = v
						if ready and o.Callback then o.Callback(v) end
					end)
					ready = true
					local element = window.ConfigElements[o.Name]
					return register(o, {
						Get = function() return value end,
						Set = function(_, v) element.Set(v) end,
					})
				end
				function group:Textbox(o)
					local ready, value = false, tostring(o.Default or "")
					section:AddTextbox(o.Name, o.Placeholder, value, function(v)
						value = v
						if ready and o.Callback then o.Callback(v) end
					end)
					ready = true
					local element = window.ConfigElements[o.Name]
					return register(o, {
						Get = function() return value end,
						Set = function(_, v) element.Set(v) end,
					})
				end
				function group:Custom(height)
					return section:AddCustom(height)
				end
				function group:Button(o)
					section:AddButton(o.Name, o.Callback)
				end
				return group
			end
			return tab
		end
		return api
	end
	return UI
end)()

---------------------------------------------------------------- Rise Piece
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local LP = Players.LocalPlayer

local CONFIG = {
	-- đường dẫn trong Workspace có thể chứa đảo (lấy cái đầu tiên tìm thấy)
	IslandPaths = { "Mapa.Ilhas" },
	NpcFolders = { "Dealers", "Sellers", "Quests", "Mastery" }, -- nằm trong Workspace.Mapa
	MaxHighlights = 30, -- Roblox giới hạn khoảng 31 Highlight
}

local running = true
local enabled = { mob = false, npc = false, island = false }
local maxDistance = 0 -- 0 = không giới hạn (không áp dụng cho đảo)
local humanoids, labels, connections = {}, {}, {} -- labels: object -> { kind, board, text, point, highlight }
local COLORS = {
	mob = Color3.fromRGB(255, 80, 80),
	npc = Color3.fromRGB(255, 220, 80),
	island = Color3.fromRGB(80, 220, 255),
}

local holder = Instance.new("Folder")
holder.Name = "RiseESP"
holder.Parent = (gethui and gethui()) or CoreGui

local function origin()
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	return hrp and hrp.Position or workspace.CurrentCamera.CFrame.Position
end

---------------- Phân loại mob / NPC ----------------
local function isNpc(model)
	local node = model.Parent
	while node and node ~= workspace do
		if node.Name == "Enemies" then return false end
		if table.find(CONFIG.NpcFolders, node.Name) then return true end
		node = node.Parent
	end
	return model:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
		or model:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
end

---------------- Label ----------------
local function remove(object)
	local label = labels[object]
	if not label then return end
	label.board:Destroy()
	if label.point then label.point:Destroy() end
	if label.highlight then label.highlight:Destroy() end
	labels[object] = nil
end

local function getLabel(object, kind, adornee)
	local label = labels[object]
	if label and label.kind ~= kind then
		remove(object)
		label = nil
	end
	if not label then
		local board = Instance.new("BillboardGui")
		board.AlwaysOnTop = true
		board.Size = UDim2.fromOffset(200, 36)
		board.StudsOffset = Vector3.new(0, 3, 0)
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.TextColor3 = COLORS[kind]
		text.TextStrokeTransparency = 0
		text.Font = Enum.Font.GothamBold
		text.TextSize = 13
		text.Parent = board
		board.Parent = holder
		label = { kind = kind, board = board, text = text }
		labels[object] = label
	end
	if typeof(adornee) == "Vector3" then
		if not label.point then
			label.point = Instance.new("Attachment")
			label.point.Parent = workspace.Terrain
		end
		label.point.WorldPosition = adornee
		label.board.Adornee = label.point
	else
		label.board.Adornee = adornee
	end
	return label
end

---------------- Đảo ----------------
local function findIslandFolder()
	for _, path in ipairs(CONFIG.IslandPaths) do
		local node = workspace
		for _, name in ipairs(string.split(path, ".")) do
			node = node and node:FindFirstChild(name)
		end
		if node then return node end
	end
end

local function getPosition(object)
	if object:IsA("Model") then return object:GetPivot().Position end
	if object:IsA("BasePart") then return object.Position end
	local part = object:FindFirstChildWhichIsA("BasePart", true)
	return part and part.Position
end

---------------- Cập nhật ----------------
local function update()
	local from, seen, mobList = origin(), {}, {}

	for hum, data in pairs(humanoids) do
		local model = hum.Parent
		if not hum:IsDescendantOf(workspace) then
			humanoids[hum] = nil
		elseif model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then
			if data.npc == nil then data.npc = isNpc(model) end
			local kind = data.npc and "npc" or "mob"
			local part = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
				or model:FindFirstChildWhichIsA("BasePart")
			if enabled[kind] and part and (kind == "npc" or hum.Health > 0) then
				local dist = (part.Position - from).Magnitude
				if maxDistance == 0 or dist <= maxDistance then
					local label = getLabel(model, kind, part)
					seen[model] = true
					if kind == "mob" then
						label.text.Text = string.format("%s\nHP %d/%d | %dm", model.Name,
							math.floor(hum.Health), math.floor(hum.MaxHealth), math.floor(dist))
						table.insert(mobList, { model = model, label = label, dist = dist })
					else
						label.text.Text = string.format("%s\n%dm", model.Name, math.floor(dist))
					end
				end
			end
		end
	end

	-- NPC không có Humanoid: quét thẳng các folder NPC
	local map = enabled.npc and workspace:FindFirstChild("Mapa")
	local function scan(parent)
		for _, child in ipairs(parent:GetChildren()) do
			if child:IsA("Folder") then
				scan(child)
			elseif child:IsA("Model") and not seen[child] then
				local pos = child:GetPivot().Position
				local dist = (pos - from).Magnitude
				if maxDistance == 0 or dist <= maxDistance then
					local label = getLabel(child, "npc", pos)
					label.text.Text = string.format("%s\n%dm", child.Name, math.floor(dist))
					seen[child] = true
				end
			end
		end
	end
	for _, name in ipairs(map and CONFIG.NpcFolders or {}) do
		local folder = map:FindFirstChild(name)
		if folder then scan(folder) end
	end

	table.sort(mobList, function(a, b) return a.dist < b.dist end)
	for i, mob in ipairs(mobList) do
		local label = mob.label
		if i <= CONFIG.MaxHighlights then
			if not label.highlight then
				label.highlight = Instance.new("Highlight")
				label.highlight.FillColor = COLORS.mob
				label.highlight.FillTransparency = 0.7
				label.highlight.Adornee = mob.model
				label.highlight.Parent = holder
			end
		elseif label.highlight then
			label.highlight:Destroy()
			label.highlight = nil
		end
	end

	local folder = enabled.island and findIslandFolder()
	for _, island in ipairs(folder and folder:GetChildren() or {}) do
		local pos = getPosition(island)
		if pos then
			local label = getLabel(island, "island", pos)
			label.text.Text = string.format("%s\n%dm", island.Name, math.floor((pos - from).Magnitude))
			seen[island] = true
		end
	end

	for object in pairs(labels) do
		if not seen[object] then remove(object) end
	end
end

local function track(object)
	if object:IsA("Humanoid") then
		humanoids[object] = humanoids[object] or {}
	elseif object:IsA("ProximityPrompt") or object:IsA("ClickDetector") then
		-- prompt tải sau: phân loại lại NPC
		local node = object.Parent
		while node and node ~= workspace do
			local hum = node:FindFirstChildOfClass("Humanoid")
			if hum and humanoids[hum] then humanoids[hum].npc = nil end
			node = node.Parent
		end
	end
end
table.insert(connections, workspace.DescendantAdded:Connect(track))
for _, object in ipairs(workspace:GetDescendants()) do track(object) end

---------------- UI ----------------
local window = UI:CreateWindow("NeoHub", "Rise Piece")

window:AddCategory("CHÍNH")
local farmPage = window:AddTab("🌾 Farm")
local stopFarm

do ---------------- Auto Farm Level ----------------
	local RS = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	local farming, target, hold = false, nil, nil
	local weapon, height = nil, 7
	local noclipped = {}

	local section = farmPage:Section("🌾 Auto Farm Level", "Left")
	local setup = farmPage:Section("⚔️ Cài đặt", "Right")
	local box = section:Custom(54)
	local status = Instance.new("TextLabel")
	status.BackgroundTransparency = 1
	status.Position = UDim2.fromOffset(10, 0)
	status.Size = UDim2.new(1, -20, 1, 0)
	status.Font = Enum.Font.Gotham
	status.TextSize = 12
	status.TextColor3 = Color3.fromRGB(255, 240, 214)
	status.TextWrapped = true
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.Text = "Đang tắt"
	status.Parent = box

	local function character()
		local char = LP.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hum and hrp and hum.Health > 0 then return char, hum, hrp end
	end

	local function data(...)
		local node = LP:FindFirstChild("Data")
		for _, name in ipairs({ ... }) do
			node = node and node:FindFirstChild(name)
		end
		return node and node.Value
	end

	-- giống cách game chọn: nhiệm vụ có MinLevel cao nhất mà level hiện tại đạt được
	local function bestQuest(quests, level)
		local best, bestLevel = nil, -1
		for key, quest in pairs(quests) do
			if level >= quest.MinLevel and quest.MinLevel > bestLevel then
				best, bestLevel = key, quest.MinLevel
			end
		end
		return best
	end

	local function cached(name)
		local runtime = RS:FindFirstChild("Runtime")
		local cache = runtime and runtime:FindFirstChild("NPC_CacheClient")
		return cache and cache:FindFirstChild(name)
	end

	local function alive(model)
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		local map = workspace:FindFirstChild("Mapa")
		local enemies = map and map:FindFirstChild("Enemies")
		return hum and hum.Health > 0 and enemies and model:IsDescendantOf(enemies)
			and model:FindFirstChild("HumanoidRootPart") ~= nil
	end

	local function findMob(name, from)
		local map = workspace:FindFirstChild("Mapa")
		local enemies = map and map:FindFirstChild("Enemies")
		local best, bestDist = nil, math.huge
		for _, model in ipairs(enemies and enemies:GetDescendants() or {}) do
			if model:IsA("Model") and (model.Name == name or model.Name:gsub("%s*%d+$", "") == name) and alive(model) then
				local dist = (model.HumanoidRootPart.Position - from).Magnitude
				if dist < bestDist then best, bestDist = model, dist end
			end
		end
		return best
	end

	local function goTo(position)
		local char, _, hrp = character()
		if not char then return end
		hold = CFrame.new(position)
		if (hrp.Position - position).Magnitude > 100 then
			pcall(function() LP:RequestStreamAroundAsync(position, 5) end)
			if not farming or not char.Parent then return end
		end
		char:PivotTo(hold)
	end

	local function equip()
		local char, hum = character()
		local backpack = LP:FindFirstChildOfClass("Backpack")
		if not char or not backpack then return end
		local tool = char:FindFirstChildOfClass("Tool")
		if tool and (not weapon or tool.Name == weapon) then return tool end
		if weapon then
			tool = backpack:FindFirstChild(weapon)
		else
			tool = backpack:FindFirstChild("Combat") or backpack:FindFirstChildOfClass("Tool")
		end
		if tool then hum:EquipTool(tool) end
		return tool
	end

	local function step()
		local modules = RS:FindFirstChild("Modules")
		local info = modules and modules:FindFirstChild("Information")
		local module = info and info:FindFirstChild("QuestConfig")
		local remotes = RS:FindFirstChild("Remotes")
		local events = remotes and remotes:FindFirstChild("Events")
		local remote = events and events:FindFirstChild("QuestEvent")
		local level = data("Level")
		if not (module and remote and level) then
			status.Text = "Không tìm thấy dữ liệu nhiệm vụ."
			return
		end
		local quests = require(module).Quests
		local key = bestQuest(quests, level)
		if not key then return end
		local quest = quests[key]
		local current = data("Quest", "CurrentQuest")

		if current ~= key then
			target = nil
			status.Text = "Đang nhận " .. quest.Title
			if current and current ~= "" then
				remote:FireServer("AbandonQuest")
				task.wait(0.5)
			end
			if not farming then return end
			remote:FireServer("AcceptQuest", key)
			task.wait(1)
			if not farming or data("Quest", "CurrentQuest") == key then return end
			-- server không nhận từ xa: tới NPC và bấm prompt
			local map = workspace:FindFirstChild("Mapa")
			local folder = map and map:FindFirstChild("Quests")
			local npc = (folder and folder:FindFirstChild(key)) or cached(key)
			if not npc then return end
			goTo(npc:GetPivot().Position + Vector3.new(0, 0, 4))
			task.wait(1)
			local prompt = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
			if farming and prompt and fireproximityprompt then fireproximityprompt(prompt) end
			task.wait(1)
			return
		end

		status.Text = string.format("Level %d | %s\n%s: %d/%d", level, quest.Title, quest.TargetNPC,
			data("Quest", "QuestProgress") or 0, quest.RequiredAmount)

		local _, _, hrp = character()
		if not hrp then return end
		if not (alive(target) and target.Name:gsub("%s*%d+$", "") == quest.TargetNPC) then
			target = findMob(quest.TargetNPC, hrp.Position)
		end
		if not target then
			-- mob chưa tải hoặc đang hồi sinh: tới chỗ mob trong cache, không thì NPC nhiệm vụ
			local map = workspace:FindFirstChild("Mapa")
			local folder = map and map:FindFirstChild("Quests")
			local spot = cached(quest.TargetNPC) or (folder and folder:FindFirstChild(key)) or cached(key)
			if spot then
				local position = spot:GetPivot().Position + Vector3.new(0, height, 0)
				if (hrp.Position - position).Magnitude > 150 then goTo(position) end
			end
		end
	end

	local function setFarm(state)
		if farming == state then return end
		farming, target, hold = state, nil, nil
		if not state then
			for part in pairs(noclipped) do part.CanCollide = true end
			table.clear(noclipped)
			status.Text = "Đang tắt"
			return
		end
	end
	stopFarm = function() setFarm(false) end

	section:Toggle({ Name = "Auto Farm Level", Flag = "farmLevel", Callback = setFarm })

	local cards, shown = {}, nil
	local head = Instance.new("TextButton")
	head.BackgroundTransparency = 1
	head.Size = UDim2.fromScale(1, 1)
	head.Text = ""
	head.Parent = setup:Custom(44)
	local headIcon = Instance.new("ImageLabel")
	headIcon.BackgroundTransparency = 1
	headIcon.Position = UDim2.fromOffset(8, 6)
	headIcon.Size = UDim2.fromOffset(32, 32)
	headIcon.Parent = head
	local headText = Instance.new("TextLabel")
	headText.BackgroundTransparency = 1
	headText.Position = UDim2.fromOffset(48, 0)
	headText.Size = UDim2.new(1, -56, 1, 0)
	headText.Font = Enum.Font.Gotham
	headText.TextSize = 12
	headText.TextColor3 = Color3.fromRGB(255, 240, 214)
	headText.TextXAlignment = Enum.TextXAlignment.Left
	headText.TextTruncate = Enum.TextTruncate.AtEnd
	headText.Parent = head

	local panel = setup:Custom(132)
	panel.Visible = false
	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(6, 6)
	list.Size = UDim2.new(1, -12, 1, -12)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 3
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.Name
	layout.Padding = UDim.new(0, 4)
	layout.Parent = list

	local function showHead()
		local card = cards[weapon]
		local icon = card and card:FindFirstChildOfClass("ImageLabel")
		headIcon.Image = icon and icon.Image or ""
		headText.Text = "Vũ khí: " .. (weapon or "chưa có") .. (panel.Visible and "  ▲" or "  ▼")
	end


	local function highlight()
		for name, card in pairs(cards) do
			card.BackgroundColor3 = name == weapon and Color3.fromRGB(255, 188, 66) or Color3.fromRGB(50, 14, 18)
		end
		showHead()
	end

	local function render()
		local tools, names = {}, {}
		for _, container in ipairs({ LP.Character, LP:FindFirstChildOfClass("Backpack") }) do
			for _, tool in ipairs(container:GetChildren()) do
				if tool:IsA("Tool") and not tools[tool.Name] then
					tools[tool.Name] = tool
					table.insert(names, tool.Name)
				end
			end
		end
		table.sort(names)
		local signature = ""
		for _, name in ipairs(names) do
			signature ..= name .. "|" .. tools[name].TextureId .. "|"
		end
		if signature == shown then return end
		shown = signature
		for _, card in pairs(cards) do card:Destroy() end
		table.clear(cards)
		for _, name in ipairs(names) do
			local card = Instance.new("TextButton")
			card.Name = name
			card.Text = ""
			card.Size = UDim2.new(1, -6, 0, 40)
			card.Parent = list
			Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
			local texture = tools[name].TextureId
			local icon = Instance.new(texture ~= "" and "ImageLabel" or "TextLabel")
			icon.BackgroundTransparency = 1
			icon.Position = UDim2.fromOffset(4, 4)
			icon.Size = UDim2.fromOffset(32, 32)
			if texture ~= "" then
				icon.Image = texture
			else
				icon.Text = "⚔️"
				icon.TextSize = 20
			end
			icon.Parent = card
			local label = Instance.new("TextLabel")
			label.BackgroundColor3 = Color3.new(0, 0, 0)
			label.BackgroundTransparency = 0.4
			label.Position = UDim2.fromOffset(42, 4)
			label.Size = UDim2.new(1, -46, 1, -8)
			label.Font = Enum.Font.GothamBold
			label.TextSize = 11
			label.TextColor3 = Color3.fromRGB(255, 240, 214)
			label.TextTruncate = Enum.TextTruncate.AtEnd
			label.Text = name
			label.Parent = card
			card.MouseButton1Click:Connect(function()
				weapon = name
				panel.Visible = false
				highlight()
			end)
			cards[name] = card
		end
		-- chưa chọn lần nào thì lấy Combat, không có thì vũ khí đầu tiên
		weapon = weapon or (tools.Combat and "Combat") or names[1]
		highlight()
	end

	head.MouseButton1Click:Connect(function()
		panel.Visible = not panel.Visible
		showHead()
	end)

	-- cho Auto Load nhớ vũ khí đã chọn
	UI.Controls.weapon = {
		Get = function() return weapon end,
		Set = function(_, name)
			weapon = name
			highlight()
		end,
	}

	task.spawn(function()
		while running do
			local ok, err = pcall(render)
			if not ok then warn("[Rise Weapon]", err) end
			task.wait(1)
		end
	end)
	setup:Slider({ Name = "Độ cao trên mob", Flag = "height", Min = 3, Max = 20, Default = height,
		Callback = function(v) height = v end })

	local parts, owner, refreshAt = {}, nil, 0
	table.insert(connections, RunService.Stepped:Connect(function()
		local char = farming and LP.Character
		if not char then return end
		if char ~= owner or os.clock() >= refreshAt then
			owner, refreshAt = char, os.clock() + 1
			table.clear(parts)
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") then table.insert(parts, part) end
			end
		end
		for _, part in ipairs(parts) do
			if part.CanCollide then
				noclipped[part] = true
				part.CanCollide = false
			end
		end
	end))

	table.insert(connections, RunService.Heartbeat:Connect(function()
		if not farming then return end
		local _, _, hrp = character()
		if not hrp then
			hold = nil
			return
		end
		if alive(target) then
			hrp.CFrame = CFrame.new(target.HumanoidRootPart.Position + Vector3.new(0, height, 0))
				* CFrame.Angles(-math.pi / 2, 0, 0)
			hold = CFrame.new(hrp.Position)
		else
			hold = hold or hrp.CFrame
			hrp.CFrame = hold
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
	end))

	task.spawn(function()
		while running do
			if farming then
				local ok, err = pcall(step)
				if not ok then warn("[Rise Farm]", err) end
			end
			task.wait(0.25)
		end
	end)

	---------------- Auto Đánh + Skill (gửi lệnh trực tiếp) ----------------
	local autoAttack, autoSkill = false, false
	local keys = { "Z", "X", "C", "V" }
	local delayM1 = 0.15
	local readyAt, tries = {}, {} -- theo "tên vũ khí.phím"
	local keyIndex, holdUntil, pause = 0, 0, 0.3

	local remotes = RS:WaitForChild("Remotes", 10)
	local events = remotes and remotes:WaitForChild("Events", 10)
	local useSkill = events and events:WaitForChild("UseSkill", 10)
	local okData, skillData = pcall(function() return require(RS.Modules.Skills.SkillData) end)
	if not useSkill then warn("[Rise Combat] Không tìm thấy remote UseSkill") end

	local combat = farmPage:Section("✨ Auto Đánh & Skill", "Left")
	combat:Toggle({ Name = "Auto Đánh (M1)", Flag = "autoM1", Callback = function(v) autoAttack = v end })
	combat:Toggle({ Name = "Auto Skill", Flag = "autoSkill", Callback = function(v) autoSkill = v end })
	combat:Dropdown({ Name = "Phím skill", Flag = "skillKeys", MultiSelect = true,
		Options = { "Z", "X", "C", "V", "F", "B" }, Default = keys,
		Callback = function(list) keys = list end })
	if useSkill then
		-- server báo hồi chiêu thật: (ok, _, thời gian, tên vũ khí, phím)
		table.insert(connections, useSkill.OnClientEvent:Connect(function(ok, _, duration, toolName, key)
			if ok and key ~= "M1" and type(duration) == "number" and toolName and key then
				local id = toolName .. "." .. key
				readyAt[id], tries[id] = os.clock() + duration, 0
				holdUntil = os.clock() + pause -- chờ chiêu ra xong rồi mới M1 tiếp
			end
		end))
	end

	-- xoay vòng các chiêu đã hồi, gửi lại liên tục tới khi server nhận
	local function cast(tool, now)
		local info = okData and skillData.AllSkillsData[tool.Name]
		for _ = 1, #keys do
			keyIndex = keyIndex % #keys + 1
			local key = keys[keyIndex]
			local id = tool.Name .. "." .. key
			if (not info or (info.Cooldowns and info.Cooldowns[key])) and now >= (readyAt[id] or 0)
				and not (okData and skillData.IsSkillLocked(LP, tool.Name, key)) then
				useSkill:FireServer(tool.Name, key)
				tries[id] = (tries[id] or 0) + 1
				holdUntil = math.max(holdUntil, now + 0.1)
				-- 10 lần không được nhận thì nghỉ 1 giây, để M1 không bị chặn
				if tries[id] >= 10 then readyAt[id], tries[id] = now + 1, 0 end
				return
			end
		end
	end

	-- một vòng duy nhất; chỉ chạy khi bật Auto Farm và đã có mob
	task.spawn(function()
		local nextM1, nextSkill = 0, 0
		while running do
			local active = farming and useSkill and (autoAttack or autoSkill) and character()
				and alive(target)
			if active then
				local ok, err = pcall(function()
					local tool = equip()
					if not tool then return end
					local now = os.clock()
					if autoSkill and farming and now >= nextSkill then
						nextSkill = now + 0.1
						cast(tool, now)
					end
					if autoAttack and farming and now >= nextM1 and (not autoSkill or now >= holdUntil) then
						nextM1 = now + delayM1
						useSkill:FireServer(tool.Name, "M1")
					end
				end)
				if not ok then
					warn("[Rise Combat]", err)
					task.wait(1)
				end
			end
			task.wait(active and 0.03 or 0.2)
		end
	end)
end

do ---------------- Auto Stats ----------------
	local enabled, chosen, amount = false, { "Melee" }, 100
	local statsPage = window:AddTab("📊 Stats")
	local section = statsPage:Section("📊 Auto Stats", "Left")
	section:Toggle({ Name = "Auto Stats", Flag = "autoStats", Callback = function(v) enabled = v end })
	section:Dropdown({ Name = "Chỉ số (Melee = Close Combat)", Flag = "statNames", MultiSelect = true,
		Options = { "Melee", "Defense", "Sword", "Special" }, Default = chosen,
		Callback = function(list) chosen = list end })

	task.spawn(function()
		while running do
			if enabled then
				local ok, err = pcall(function()
					local remote = game:GetService("ReplicatedStorage").Remotes.Events.StatsEvent
					local data = LP.Data
					-- chia lần lượt cho các chỉ số đã chọn, bỏ qua chỉ số đã MAX
					local points = math.floor(data.Points.Value)
					for _, name in ipairs(chosen) do
						local add = math.min(amount, points, 500000 - data[name].Value)
						if add >= 1 then
							remote:FireServer("Add", name, add)
							points -= add
						end
					end
				end)
				if not ok then warn("[Rise Stats]", err) end
			end
			task.wait(0.5)
		end
	end)
end

window:AddCategory("KHÁC")
local worldPage = window:AddTab("🌍 World")
local configPage = window:AddTab("⚙️ Config")

local esp = worldPage:Section("👁️ ESP", "Left")
local config = configPage:Section("💾 Unload", "Right")

local function toggle(name, kind)
	esp:Toggle({ Name = name, Flag = kind .. "Esp", Callback = function(v)
		enabled[kind] = v
		update()
		if v and kind == "island" and not findIslandFolder() then
			UI:Notify("Island ESP", "Không tìm thấy folder đảo.")
		end
	end })
end
toggle("Mob ESP", "mob")
toggle("NPC ESP", "npc")
toggle("Island ESP", "island")


local function stop()
	if not running then return end
	running = false
	stopFarm()
	for _, connection in ipairs(connections) do connection:Disconnect() end
	for object in pairs(labels) do remove(object) end
	holder:Destroy()
	UI:Destroy()
end
env.RiseStop = stop
config:Button({ Name = "Unload Script", Callback = stop })
window.Gui.Destroying:Connect(stop)

---------------- Menu Size ----------------
local fx = {}
do
	local TweenService = game:GetService("TweenService")
	function fx.tween(object, time, props, style, direction)
		local tween = TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out), props)
		tween:Play()
		return tween
	end
	-- viền vàng chạy vòng, phóng nhẹ khi rê chuột, trượt xuống lúc mở
	function fx.style(bar)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1.5
		stroke.Color = Color3.new(1, 1, 1)
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = bar
		local gradient = Instance.new("UIGradient")
		local gold, dark = Color3.fromRGB(255, 188, 66), Color3.fromRGB(120, 30, 20)
		gradient.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, gold), ColorSequenceKeypoint.new(0.5, dark), ColorSequenceKeypoint.new(1, gold) })
		gradient.Parent = stroke
		TweenService:Create(gradient, TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()

		local scale = Instance.new("UIScale")
		scale.Parent = bar
		bar.MouseEnter:Connect(function() fx.tween(scale, 0.2, { Scale = 1.06 }) end)
		bar.MouseLeave:Connect(function() fx.tween(scale, 0.2, { Scale = 1 }) end)
		local home = bar.Position
		bar.Position = home - UDim2.fromOffset(0, 80)
		fx.tween(bar, 0.6, { Position = home }, Enum.EasingStyle.Back)
		return scale
	end
end
do
	local host = UI:GetWindow()
	local SCALES = { ["Nhỏ"] = 0.8, ["Vừa"] = 1, ["To"] = 1.25 }
	local current, buttons = "Vừa", {}

	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 8)
	bar.Size = UDim2.fromOffset(186, 30)
	bar.BackgroundColor3 = Color3.new(0, 0, 0)
	bar.BackgroundTransparency = 0.15
	bar.ZIndex = 90
	bar.Parent = host.Gui
	Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 8)

	fx.style(bar)
	local pill = Instance.new("Frame")
	pill.Position = UDim2.fromOffset(64, 3)
	pill.Size = UDim2.fromOffset(58, 24)
	pill.BackgroundColor3 = Color3.fromRGB(255, 188, 66)
	pill.BorderSizePixel = 0
	pill.ZIndex = 91
	pill.Parent = bar
	Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 6)
	local X = { ["Nhỏ"] = 3, ["Vừa"] = 64, ["To"] = 125 }

	local control = {}
	function control:Get() return current end
	function control:Set(name)
		if not SCALES[name] then return end
		current, host.MenuScale = name, SCALES[name]
		for key, button in pairs(buttons) do
			fx.tween(button, 0.25, { TextColor3 = key == name and Color3.fromRGB(20, 6, 8) or Color3.fromRGB(255, 240, 214) })
		end
		fx.tween(pill, 0.35, { Position = UDim2.fromOffset(X[name], 3) }, Enum.EasingStyle.Back)
		local scale = host.MainFrame:FindFirstChildOfClass("UIScale")
		if scale and host.MainFrame.Visible then
			fx.tween(scale, 0.3, { Scale = SCALES[name] })
		end
	end

	for index, name in ipairs({ "Nhỏ", "Vừa", "To" }) do
		local button = Instance.new("TextButton")
		button.Position = UDim2.fromOffset(3 + (index - 1) * 61, 3)
		button.Size = UDim2.fromOffset(58, 24)
		button.BackgroundColor3 = Color3.fromRGB(255, 188, 66)
		button.BackgroundTransparency = 1
		button.AutoButtonColor = false
		button.Font = Enum.Font.GothamBold
		button.TextSize = 12
		button.Text = name
		button.ZIndex = 92
		button.Parent = bar
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
		button.MouseButton1Click:Connect(function() control:Set(name) end)
		buttons[name] = button
	end

	UI.Controls.menuSize = control
	control:Set(current)
end

task.spawn(function()
	while running do
		local ok, err = pcall(update)
		if not ok then warn("[Rise ESP]", err) end
		task.wait(0.25)
	end
end)

do ---------------- Auto Load ----------------
	local FILE = "RiseAutoLoad.json"
	local Http = game:GetService("HttpService")
	local auto, ready, last = false, false, nil

	local function save()
		if not ready or not writefile then return end
		local values = {}
		if auto then
			for flag, control in pairs(UI.Controls) do values[flag] = control:Get() end
		end
		local text = Http:JSONEncode({ enabled = auto, values = values })
		if text ~= last then
			writefile(FILE, text)
			last = text
		end
	end

	local toggle = configPage:Section("🔁 Auto Load", "Left"):Toggle({ Name = "Auto Load (nhớ chức năng)",
		Callback = function(v)
			auto = v
			pcall(save)
		end })

	task.spawn(function()
		task.wait(1) -- chờ menu dựng xong
		local ok, saved = pcall(function() return Http:JSONDecode(readfile(FILE)) end)
		if running and ok and type(saved) == "table" and saved.enabled and type(saved.values) == "table" then
			toggle:Set(true)
			-- chỉnh cài đặt trước, bật công tắc sau
			for _, switches in ipairs({ false, true }) do
				for flag, value in pairs(saved.values) do
					local control = UI.Controls[flag]
					if control and (type(value) == "boolean") == switches then
						local done, err = pcall(function() control:Set(value) end)
						if not done then warn("[Rise AutoLoad]", flag, err) end
					end
				end
			end
		end
		ready = true
		while running do
			local saveOk, err = pcall(save)
			if not saveOk then warn("[Rise AutoLoad]", err) end
			task.wait(1)
		end
	end)
end
