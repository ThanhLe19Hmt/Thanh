--// NeoHub UI Library | Đen + Xanh | 1 file, không phụ thuộc HTTP -> load tức thì
local TS = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")

local NeoHub = {}

local T = {
	BG = Color3.fromRGB(8, 9, 13),
	Panel = Color3.fromRGB(13, 15, 22),
	Item = Color3.fromRGB(19, 22, 32),
	Hover = Color3.fromRGB(27, 32, 48),
	Track = Color3.fromRGB(38, 44, 64),
	Accent = Color3.fromRGB(0, 140, 255),
	Accent2 = Color3.fromRGB(0, 220, 255),
	Text = Color3.fromRGB(236, 241, 255),
	Sub = Color3.fromRGB(130, 142, 170),
}

local FAST = TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local MED = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local DRAG = TweenInfo.new(0.06, Enum.EasingStyle.Linear)

local function tw(o, info, p)
	local t = TS:Create(o, info, p)
	t:Play()
	return t
end

local function make(class, props, kids)
	local o = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	if o:IsA("GuiButton") then o.AutoButtonColor = false end
	if o:IsA("TextLabel") then o.BackgroundTransparency = 1 end
	if o:IsA("TextButton") then o.Text = "" end
	if o:IsA("TextLabel") or o:IsA("TextButton") then
		o.Font = Enum.Font.GothamMedium
		o.TextColor3 = T.Text
		o.TextSize = 13
	end
	for k, v in pairs(props) do o[k] = v end
	if kids then for _, c in ipairs(kids) do c.Parent = o end end
	o.Parent = parent
	return o
end

local function corner(o, r) return make("UICorner", { CornerRadius = UDim.new(0, r), Parent = o }) end
local function stroke(o, c, th, tr)
	return make("UIStroke", { Color = c, Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = o })
end
local function grad(o, a, b, rot)
	return make("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rot or 0, Parent = o })
end

local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function isMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

function NeoHub:CreateWindow(cfg)
	cfg = cfg or {}
	local title = cfg.Title or "NeoHub"
	local icon = cfg.Icon or "rbxassetid://91752692737186"
	local toggleKey = cfg.Key or Enum.KeyCode.RightControl
	local conns = {}
	local function bind(sig, fn)
		local c = sig:Connect(fn)
		conns[#conns + 1] = c
		return c
	end

	local ok, parent = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
	if not ok or not parent then parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
	local old = parent:FindFirstChild("NeoHubUI")
	if old then old:Destroy() end

	local gui = make("ScreenGui", { Name = "NeoHubUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = parent })
	bind(gui.Destroying, function() for _, c in ipairs(conns) do c:Disconnect() end end)

	local mobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local size = mobile and UDim2.fromOffset(480, 300) or UDim2.fromOffset(590, 385)

	--// MAIN
	local main = make("CanvasGroup", { Name = "Main", Size = size, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.BG, GroupTransparency = 1, Visible = false, Parent = gui })
	corner(main, 12)
	local scale = make("UIScale", { Scale = 0.9, Parent = main })
	local mainStroke = stroke(main, T.Accent, 1.2, 0.35)
	grad(mainStroke, T.Accent2, T.Accent, 45)

	--// TOP BAR
	local top = make("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = T.Panel, Parent = main })
	local titleLbl = make("TextLabel", { Text = title, Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0, 120, 1, 0), Parent = top })
	grad(titleLbl, T.Accent2, T.Accent, 0)
	make("TextLabel", { Text = cfg.Subtitle or "v1.0", TextColor3 = T.Sub, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(92, 2), Size = UDim2.new(0, 60, 1, 0), Parent = top })
	local line = make("Frame", { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.Accent, Parent = main })
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) }), Parent = line })

	local function topBtn(txt, x, hoverCol)
		local b = make("TextButton", { Text = txt, TextSize = 16, Font = Enum.Font.GothamBold, TextColor3 = T.Sub, BackgroundColor3 = hoverCol, BackgroundTransparency = 1, Size = UDim2.fromOffset(30, 26), Position = UDim2.new(1, x, 0.5, -13), Parent = top })
		corner(b, 7)
		bind(b.MouseEnter, function() tw(b, FAST, { BackgroundTransparency = 0.1, TextColor3 = Color3.new(1, 1, 1) }) end)
		bind(b.MouseLeave, function() tw(b, FAST, { BackgroundTransparency = 1, TextColor3 = T.Sub }) end)
		return b
	end
	local minBtn = topBtn("–", -72, T.Hover)
	local closeBtn = topBtn("✕", -38, Color3.fromRGB(200, 40, 60))

	--// DRAG MAIN
	do
		local dragging, startI, startP
		bind(top.InputBegan, function(i)
			if isPress(i) then
				dragging, startI, startP = true, i.Position, main.Position
				i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end)
			end
		end)
		bind(UIS.InputChanged, function(i)
			if dragging and isMove(i) then
				local d = i.Position - startI
				tw(main, DRAG, { Position = UDim2.new(startP.X.Scale, startP.X.Offset + d.X, startP.Y.Scale, startP.Y.Offset + d.Y) })
			end
		end)
	end

	--// BODY
	local side = make("Frame", { Position = UDim2.fromOffset(0, 43), Size = UDim2.new(0, 140, 1, -43), BackgroundColor3 = T.Panel, Parent = main })
	local tabList = make("ScrollingFrame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -72), BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = side })
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabList })

	local plr = Players.LocalPlayer
	local mapName = cfg.Map or "Unknown"
	local foot = make("Frame", { Position = UDim2.new(0, 8, 1, -56), Size = UDim2.new(1, -16, 0, 48), BackgroundColor3 = T.Item, Parent = side })
	corner(foot, 10)
	stroke(foot, T.Hover, 1, 0.3)
	local footAv = make("ImageLabel", { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(7, 7), BackgroundColor3 = T.Hover, Parent = foot })
	corner(footAv, 17)
	stroke(footAv, T.Accent, 1.5, 0.2)
	make("TextLabel", { Text = plr.DisplayName, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(48, 8), Size = UDim2.new(1, -54, 0, 16), Parent = foot })
	make("TextLabel", { Text = mapName, TextColor3 = T.Accent, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(48, 25), Size = UDim2.new(1, -54, 0, 14), Parent = foot })
	local content = make("Frame", { Position = UDim2.fromOffset(148, 51), Size = UDim2.new(1, -156, 1, -59), BackgroundTransparency = 1, ClipsDescendants = true, Parent = main })

	--// ICON (khi ẩn menu)
	local icoBtn = make("ImageButton", { Name = "NeoIcon", Image = icon, Size = UDim2.fromOffset(56, 56), Position = UDim2.new(0, 24, 0.5, -28), BackgroundColor3 = T.BG, ImageTransparency = 1, BackgroundTransparency = 1, Visible = false, ScaleType = Enum.ScaleType.Fit, Parent = gui })
	corner(icoBtn, 16)
	local icoStroke = stroke(icoBtn, T.Accent, 1.5, 1)
	local icoScale = make("UIScale", { Parent = icoBtn })
	make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = icoBtn })

	local open = false
	local function setOpen(v)
		open = v
		if v then
			main.Visible = true
			tw(main, MED, { GroupTransparency = 0 })
			tw(scale, MED, { Scale = 1 })
			tw(icoBtn, FAST, { ImageTransparency = 1, BackgroundTransparency = 1 })
			tw(icoStroke, FAST, { Transparency = 1 })
			task.delay(0.18, function() if open then icoBtn.Visible = false end end)
		else
			tw(main, FAST, { GroupTransparency = 1 })
			tw(scale, FAST, { Scale = 0.9 })
			icoBtn.Visible = true
			tw(icoBtn, MED, { ImageTransparency = 0, BackgroundTransparency = 0.05 })
			tw(icoStroke, MED, { Transparency = 0.2 })
			task.delay(0.18, function() if not open then main.Visible = false end end)
		end
	end

	do -- kéo icon + bấm để mở
		local dragging, moved, startI, startP
		bind(icoBtn.InputBegan, function(i)
			if isPress(i) then
				dragging, moved, startI, startP = true, false, i.Position, icoBtn.Position
				tw(icoScale, FAST, { Scale = 0.9 })
			end
		end)
		bind(icoBtn.MouseEnter, function() tw(icoScale, FAST, { Scale = 1.08 }) end)
		bind(icoBtn.MouseLeave, function() if not dragging then tw(icoScale, FAST, { Scale = 1 }) end end)
		bind(UIS.InputChanged, function(i)
			if dragging and isMove(i) then
				local d = i.Position - startI
				if d.Magnitude > 6 then moved = true end
				if moved then
					tw(icoBtn, DRAG, { Position = UDim2.new(startP.X.Scale, startP.X.Offset + d.X, startP.Y.Scale, startP.Y.Offset + d.Y) })
				end
			end
		end)
		bind(UIS.InputEnded, function(i)
			if dragging and isPress(i) then
				dragging = false
				tw(icoScale, FAST, { Scale = 1 })
				if not moved then setOpen(true) end
			end
		end)
	end

	bind(minBtn.MouseButton1Click, function() setOpen(false) end)
	bind(closeBtn.MouseButton1Click, function() setOpen(false); task.delay(0.3, function() gui:Destroy() end) end)
	bind(UIS.InputBegan, function(i, gp)
		if not gp and i.KeyCode == toggleKey then setOpen(not open) end
	end)

	--// NOTIFY
	local holder = make("Frame", { Size = UDim2.new(0, 260, 1, -20), Position = UDim2.new(1, -272, 0, 0), BackgroundTransparency = 1, Parent = gui })
	make("UIListLayout", { Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom, Parent = holder })

	local Window = {}

	function Window:Notify(o)
		o = o or {}
		local slot = make("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, Parent = holder })
		local card = make("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.new(1.2, 0, 0, 0), BackgroundColor3 = T.Panel, Parent = slot })
		corner(card, 10)
		stroke(card, T.Accent, 1, 0.5)
		local bar = make("Frame", { Size = UDim2.new(0, 3, 1, -16), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = T.Accent, Parent = card })
		corner(bar, 2)
		make("TextLabel", { Text = o.Title or title, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(20, 8), Size = UDim2.new(1, -28, 0, 16), Parent = card })
		make("TextLabel", { Text = o.Text or "", TextColor3 = T.Sub, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Position = UDim2.fromOffset(20, 26), Size = UDim2.new(1, -28, 0, 26), Parent = card })
		tw(card, MED, { Position = UDim2.new() })
		task.delay(o.Time or 3, function()
			if not slot.Parent then return end
			local t = tw(card, FAST, { Position = UDim2.new(1.2, 0, 0, 0) })
			t.Completed:Wait()
			slot:Destroy()
		end)
	end

	--// TABS
	local tabs, current = {}, nil

	local function select(t)
		if current == t then return end
		if current then
			current.page.Visible = false
			tw(current.btn, FAST, { BackgroundTransparency = 1, TextColor3 = T.Sub })
			tw(current.ind, FAST, { Size = UDim2.fromOffset(3, 0) })
		end
		current = t
		t.page.Position = UDim2.fromOffset(0, 14)
		t.page.Visible = true
		tw(t.page, MED, { Position = UDim2.new() })
		tw(t.btn, FAST, { BackgroundTransparency = 0, TextColor3 = T.Text })
		tw(t.ind, MED, { Size = UDim2.fromOffset(3, 18) })
	end

	function Window:CreateTab(name)
		local btn = make("TextButton", { Text = name, TextColor3 = T.Sub, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBold, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Hover, BackgroundTransparency = 1, LayoutOrder = #tabs, Parent = tabList })
		corner(btn, 8)
		make("UIPadding", { PaddingLeft = UDim.new(0, 16), Parent = btn })
		local ind = make("Frame", { Size = UDim2.fromOffset(3, 0), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -12, 0.5, 0), BackgroundColor3 = T.Accent, Parent = btn })
		corner(ind, 2)

		local page = make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 2, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = content })
		make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
		make("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 4), Parent = page })

		local t = { btn = btn, ind = ind, page = page }
		tabs[#tabs + 1] = t
		bind(btn.MouseButton1Click, function() select(t) end)
		bind(btn.MouseEnter, function() if current ~= t then tw(btn, FAST, { BackgroundTransparency = 0.6 }) end end)
		bind(btn.MouseLeave, function() if current ~= t then tw(btn, FAST, { BackgroundTransparency = 1 }) end end)
		if #tabs == 1 then select(t) end

		local Tab = {}

		local function item(h)
			local f = make("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = T.Item, ClipsDescendants = true, Parent = page })
			corner(f, 8)
			stroke(f, T.Hover, 1, 0.3)
			return f
		end
		local function hoverFx(f, hit)
			bind(hit.MouseEnter, function() tw(f, FAST, { BackgroundColor3 = T.Hover }) end)
			bind(hit.MouseLeave, function() tw(f, FAST, { BackgroundColor3 = T.Item }) end)
		end
		local function label(parentF, txt, w)
			return make("TextLabel", { Text = txt, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -(w or 24), 0, 38), Parent = parentF })
		end

		function Tab:AddSection(txt)
			local l = make("TextLabel", { Text = string.upper(txt), TextColor3 = T.Accent, Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 20), Parent = page })
			make("UIPadding", { PaddingLeft = UDim.new(0, 4), Parent = l })
		end

		function Tab:AddLabel(txt)
			local f = item(32)
			local l = label(f, txt)
			l.Size = UDim2.new(1, -24, 1, 0)
			l.TextColor3 = T.Sub
			return { Set = function(_, s) l.Text = s end }
		end

		function Tab:AddButton(o)
			local f = item(38)
			label(f, o.Name or "Button")
			make("TextLabel", { Text = "›", TextSize = 20, TextColor3 = T.Accent, Position = UDim2.new(1, -28, 0, 0), Size = UDim2.fromOffset(20, 38), Parent = f })
			local hit = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
			hoverFx(f, hit)
			bind(hit.MouseButton1Click, function()
				f.BackgroundColor3 = T.Accent
				tw(f, MED, { BackgroundColor3 = T.Hover })
				if o.Callback then task.spawn(o.Callback) end
			end)
		end

		function Tab:AddToggle(o)
			local state = o.Default or false
			local f = item(38)
			label(f, o.Name or "Toggle", 70)
			local track = make("Frame", { Size = UDim2.fromOffset(38, 20), Position = UDim2.new(1, -50, 0.5, -10), BackgroundColor3 = T.Track, Parent = f })
			corner(track, 10)
			local knob = make("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.new(1, 1, 1), Parent = track })
			corner(knob, 7)
			local hit = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
			hoverFx(f, hit)
			local function set(v, silent)
				state = v
				tw(track, FAST, { BackgroundColor3 = v and T.Accent or T.Track })
				tw(knob, FAST, { Position = v and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3) })
				if not silent and o.Callback then task.spawn(o.Callback, v) end
			end
			bind(hit.MouseButton1Click, function() set(not state) end)
			set(state, not state)
			return { Set = function(_, v) set(v) end, Get = function() return state end }
		end

		function Tab:AddSlider(o)
			local min, max, inc = o.Min or 0, o.Max or 100, o.Increment or 1
			local val = o.Default or min
			local f = item(54)
			label(f, o.Name or "Slider", 90).Size = UDim2.new(1, -90, 0, 30)
			local vl = make("TextLabel", { Text = tostring(val), TextColor3 = T.Accent, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -72, 0, 0), Size = UDim2.fromOffset(60, 30), Parent = f })
			local bar = make("Frame", { Position = UDim2.new(0, 12, 0, 38), Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = T.Track, Parent = f })
			corner(bar, 3)
			local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = bar })
			corner(fill, 3)
			grad(fill, T.Accent, T.Accent2, 0)
			local hit = make("TextButton", { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -26), BackgroundTransparency = 1, Parent = f })
			local function set(v, silent)
				v = math.clamp(math.floor((v - min) / inc + 0.5) * inc + min, min, max)
				v = math.floor(v * 1000 + 0.5) / 1000
				if v == val and not silent then return end
				val = v
				vl.Text = tostring(v)
				tw(fill, DRAG, { Size = UDim2.fromScale((v - min) / (max - min), 1) })
				if not silent and o.Callback then task.spawn(o.Callback, v) end
			end
			local function fromX(x) set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)) end
			local dragging = false
			bind(hit.InputBegan, function(i) if isPress(i) then dragging = true; fromX(i.Position.X) end end)
			bind(UIS.InputChanged, function(i) if dragging and isMove(i) then fromX(i.Position.X) end end)
			bind(UIS.InputEnded, function(i) if isPress(i) then dragging = false end end)
			set(val, true)
			return { Set = function(_, v) set(v) end, Get = function() return val end }
		end

		function Tab:AddDropdown(o)
			local opts = o.Options or {}
			local sel = o.Default
			local isOpen = false
			local f = item(38)
			label(f, o.Name or "Dropdown", 130)
			local selLbl = make("TextLabel", { Text = tostring(sel or "..."), TextColor3 = T.Accent, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -128, 0, 0), Size = UDim2.fromOffset(100, 38), Parent = f })
			local arrow = make("TextLabel", { Text = "▾", TextSize = 14, TextColor3 = T.Sub, Position = UDim2.new(1, -26, 0, 0), Size = UDim2.fromOffset(18, 38), Rotation = 0, Parent = f })
			local hit = make("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Parent = f })
			hoverFx(f, hit)
			local list = make("Frame", { Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 1, -38), BackgroundTransparency = 1, Parent = f })
			make("UIListLayout", { Padding = UDim.new(0, 4), Parent = list })
			make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6), Parent = list })
			local btns = {}
			local function refresh()
				selLbl.Text = tostring(sel or "...")
				for name, b in pairs(btns) do tw(b, FAST, { TextColor3 = (name == sel) and T.Accent or T.Text }) end
			end
			for _, name in ipairs(opts) do
				local b = make("TextButton", { Text = tostring(name), BackgroundColor3 = T.Hover, BackgroundTransparency = 0.4, Size = UDim2.new(1, 0, 0, 26), Parent = list })
				corner(b, 6)
				btns[name] = b
				bind(b.MouseEnter, function() tw(b, FAST, { BackgroundTransparency = 0 }) end)
				bind(b.MouseLeave, function() tw(b, FAST, { BackgroundTransparency = 0.4 }) end)
				bind(b.MouseButton1Click, function()
					sel = name
					refresh()
					isOpen = false
					tw(f, MED, { Size = UDim2.new(1, 0, 0, 38) })
					tw(arrow, MED, { Rotation = 0 })
					if o.Callback then task.spawn(o.Callback, name) end
				end)
			end
			bind(hit.MouseButton1Click, function()
				isOpen = not isOpen
				tw(f, MED, { Size = UDim2.new(1, 0, 0, isOpen and (38 + #opts * 30 + 6) or 38) })
				tw(arrow, MED, { Rotation = isOpen and 180 or 0 })
			end)
			refresh()
			return { Set = function(_, v) sel = v; refresh(); if o.Callback then task.spawn(o.Callback, v) end end, Get = function() return sel end }
		end

		return Tab
	end

	function Window:Toggle() setOpen(not open) end
	function Window:Destroy() gui:Destroy() end

	--// SPLASH (màn hình load: icon, map, avatar, tên)
	local splash = make("CanvasGroup", { Size = UDim2.fromOffset(300, 232), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.BG, GroupTransparency = 1, Parent = gui })
	corner(splash, 14)
	local sScale = make("UIScale", { Scale = 0.9, Parent = splash })
	grad(stroke(splash, T.Accent, 1.2, 0.35), T.Accent2, T.Accent, 45)
	make("ImageLabel", { Image = icon, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromOffset(72, 72), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Parent = splash })
	local sTitle = make("TextLabel", { Text = title, Font = Enum.Font.GothamBlack, TextSize = 24, TextColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(0, 94), Size = UDim2.new(1, 0, 0, 28), Parent = splash })
	grad(sTitle, T.Accent2, T.Accent, 0)
	make("TextLabel", { Text = "Map: " .. mapName, TextColor3 = T.Sub, Position = UDim2.fromOffset(0, 122), Size = UDim2.new(1, 0, 0, 18), Parent = splash })
	local spAv = make("ImageLabel", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(24, 154), BackgroundColor3 = T.Hover, Parent = splash })
	corner(spAv, 20)
	stroke(spAv, T.Accent, 1.5, 0.2)
	make("TextLabel", { Text = plr.DisplayName, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(72, 156), Size = UDim2.new(1, -96, 0, 18), Parent = splash })
	local status = make("TextLabel", { Text = "Đang tải...", TextColor3 = T.Sub, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(72, 175), Size = UDim2.new(1, -96, 0, 14), Parent = splash })
	local spBar = make("Frame", { Position = UDim2.fromOffset(24, 208), Size = UDim2.new(1, -48, 0, 5), BackgroundColor3 = T.Track, Parent = splash })
	corner(spBar, 3)
	local spFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = spBar })
	corner(spFill, 3)
	grad(spFill, T.Accent, T.Accent2, 0)

	task.spawn(function()
		local okA, img = pcall(Players.GetUserThumbnailAsync, Players, plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		if okA and img then footAv.Image = img; spAv.Image = img end
	end)

	tw(splash, MED, { GroupTransparency = 0 })
	tw(sScale, MED, { Scale = 1 })
	tw(spFill, TweenInfo.new(1.3, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut), { Size = UDim2.fromScale(1, 1) })
	task.delay(1.4, function()
		if not gui.Parent then return end
		status.Text = "Sẵn sàng!"
		status.TextColor3 = T.Accent
	end)
	task.delay(1.8, function()
		if not gui.Parent then return end
		tw(splash, FAST, { GroupTransparency = 1 })
		tw(sScale, FAST, { Scale = 1.08 })
		task.delay(0.2, function()
			splash:Destroy()
			if gui.Parent then setOpen(true) end
		end)
	end)

	return Window
end

return NeoHub

--[[ VÍ DỤ:
local NeoHub = loadstring(game:HttpGet("LINK_RAW_NEOHUB"))()
local Win = NeoHub:CreateWindow({ Title = "NeoHub", Icon = "rbxassetid://91752692737186" })
local Main = Win:CreateTab("Main")
Main:AddSection("Farm")
Main:AddToggle({ Name = "Auto Farm", Default = false, Callback = function(v) print(v) end })
Main:AddSlider({ Name = "Speed", Min = 1, Max = 100, Default = 20, Callback = function(v) print(v) end })
Main:AddDropdown({ Name = "Mode", Options = { "Easy", "Normal", "Hard" }, Default = "Normal", Callback = print })
Main:AddButton({ Name = "Teleport", Callback = function() Win:Notify({ Title = "NeoHub", Text = "Đã teleport!" }) end })
]]
