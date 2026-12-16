local TS = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")

local NeoHub = {}

local T = {
	BG = Color3.fromRGB(11, 11, 12),
	Panel = Color3.fromRGB(16, 16, 18),
	Item = Color3.fromRGB(22, 22, 25),
	Hover = Color3.fromRGB(34, 34, 38),
	Track = Color3.fromRGB(50, 50, 56),
	Btn = Color3.fromRGB(28, 28, 32),
	BtnH = Color3.fromRGB(40, 40, 45),
	Accent = Color3.fromRGB(0, 140, 255),
	Accent2 = Color3.fromRGB(0, 220, 255),
	Text = Color3.fromRGB(236, 241, 255),
	Sub = Color3.fromRGB(128, 128, 138),
}

local ROLES = { "BG", "Panel", "Item", "Hover", "Track", "Btn", "BtnH", "Sub", "Text" }
local PAL = { BG = T.BG, Panel = T.Panel, Item = T.Item, Btn = T.Btn, Text = T.Text }

local function q(c) return Color3.fromRGB(math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
local function near(a, b) return math.abs(a.R - b.R) < 0.002 and math.abs(a.G - b.G) < 0.002 and math.abs(a.B - b.B) < 0.002 end
local function shade(c, a) return q(c:Lerp(lum(c) > 0.5 and Color3.new(0, 0, 0) or Color3.new(1, 1, 1), a)) end
local DARKTXT = Color3.fromRGB(14, 14, 16)
local function onColor(c) return lum(c) > 0.6 and DARKTXT or Color3.new(1, 1, 1) end
local function readable(a)
	local bl = lum(T.Item)
	if math.abs(lum(a) - bl) < 0.28 then return bl > 0.5 and DARKTXT or Color3.new(1, 1, 1) end
	return a
end
local function toHex(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
local function fromHex(s)
	if type(s) ~= "string" then return nil end
	local r, g, b = s:match("^#?(%x%x)(%x%x)(%x%x)$")
	if r then return Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)) end
end

local function uniq(n)
	local used = { Color3.new(0, 0, 0), Color3.new(1, 1, 1) }
	for _, r in ipairs(ROLES) do
		local c = q(n[r])
		for _ = 1, 8 do
			local clash = false
			for _, u in ipairs(used) do if near(c, u) then clash = true break end end
			if not clash then break end
			local R_ = math.floor(c.R * 255 + 0.5)
			c = Color3.fromRGB(R_ < 250 and R_ + 1 or R_ - 1, math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
		end
		n[r] = c
		used[#used + 1] = c
	end
end

local function computePalette(custom)
	local n = {}
	n.BG, n.Panel, n.Item, n.Btn, n.Text = custom.BG or PAL.BG, custom.Panel or PAL.Panel, custom.Item or PAL.Item, custom.Btn or PAL.Btn, custom.Text or PAL.Text
	n.Hover, n.Track, n.BtnH = shade(n.Item, 0.05), shade(n.Item, 0.12), shade(n.Btn, 0.07)
	n.Sub = q(n.Text:Lerp(n.BG, 0.5))
	uniq(n)
	return n
end

local palToken = 0

local function applyPalette(custom, gui, onDone)
	local n = computePalette(custom)
	if not gui then
		for _, r in ipairs(ROLES) do T[r] = n[r] end
		return
	end
	palToken += 1
	local my = palToken
	local list = gui:GetDescendants()
	task.spawn(function()
		local t0, cur, start = os.clock(), {}, {}
		for _, r in ipairs(ROLES) do cur[r] = T[r]; start[r] = T[r] end
		while true do
			if my ~= palToken or not gui.Parent then return end
			local a = math.min((os.clock() - t0) / 0.28, 1)
			local step
			if a >= 1 then
				step = n
			else
				local e = 1 - (1 - a) ^ 3
				step = {}
				for _, r in ipairs(ROLES) do step[r] = start[r]:Lerp(n[r], e) end
				uniq(step)
			end
			local function map(c)
				for _, r in ipairs(ROLES) do
					if near(c, cur[r]) then return step[r] end
				end
			end
			for _, d in ipairs(list) do
				if d.Parent then
					if d:IsA("GuiObject") then
						local m = map(d.BackgroundColor3)
						if m then d.BackgroundColor3 = m end
						if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
							m = map(d.TextColor3)
							if m then d.TextColor3 = m end
							if d:IsA("TextBox") then
								m = map(d.PlaceholderColor3)
								if m then d.PlaceholderColor3 = m end
							end
						end
					elseif d:IsA("UIStroke") then
						local m = map(d.Color)
						if m then d.Color = m end
					end
				end
			end
			for _, r in ipairs(ROLES) do T[r] = step[r] end
			cur = step
			if a >= 1 then break end
			task.wait()
		end
		if onDone then onDone() end
	end)
end

local FAST = TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local MED = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local DRAG = TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

local hasFS = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
	and type(makefolder) == "function" and type(isfolder) == "function"

local function tw(o, info, p)
	local t = TS:Create(o, info, p)
	t:Play()
	return t
end

local COLT = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local TGT = setmetatable({}, { __mode = "k" })
local function smooth(o, prop, c)
	local t = TGT[o]
	if not t then t = {}; TGT[o] = t end
	if t[prop] and near(t[prop], c) then return end
	t[prop] = c
	tw(o, COLT, { [prop] = c })
end
local function ctext(fg, bg)
	if math.abs(lum(fg) - lum(bg)) < 0.3 then return onColor(bg) end
	return fg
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
		if props.TextWrapped ~= true then o.TextTruncate = Enum.TextTruncate.AtEnd end
	end
	for k, v in pairs(props) do o[k] = v end
	if kids then for _, c in ipairs(kids) do c.Parent = o end end
	o.Parent = parent
	return o
end

local function corner(o, r) return make("UICorner", { CornerRadius = UDim.new(0, math.max(1, math.floor(r / 4))), Parent = o }) end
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
local function accent2Of(c)
	local h, s = c:ToHSV()
	return Color3.fromHSV((h - 0.065) % 1, s, 1)
end

function NeoHub:CreateWindow(cfg)
	cfg = cfg or {}
	local title = cfg.Title or "NeoHub"
	local icon = cfg.Icon or "rbxassetid://91752692737186"
	local toggleKey = cfg.Key or Enum.KeyCode.RightControl
	local mapName = cfg.Map or "Unknown"

	local conns = {}
	local function bind(sig, fn)
		local c = sig:Connect(fn)
		conns[#conns + 1] = c
		return c
	end

	local dir = "NeoHub"
	local fname = tostring(cfg.ConfigName or cfg.Map or "Default"):gsub("[^%w_%-]", "_")
	local path = dir .. "/" .. fname .. ".json"
	local pdir = dir .. "/" .. fname
	local canDel = type(delfile) == "function"
	local canList = type(listfiles) == "function"

	local function readJson(p)
		if not hasFS then return nil end
		local res
		pcall(function()
			if isfile(p) then
				local d = HttpService:JSONDecode(readfile(p))
				if type(d) == "table" then res = d end
			end
		end)
		return res
	end
	local function writeJson(p, tbl)
		if not hasFS then return false end
		return (pcall(function()
			if not isfolder(dir) then makefolder(dir) end
			if not isfolder(pdir) then makefolder(pdir) end
			writefile(p, HttpService:JSONEncode(tbl))
		end))
	end
	local function cleanName(s)
		s = tostring(s or "")
		s = s:gsub('[%c/\\:%*%?"<>|]', "_")
		s = s:gsub("^[%s_]+", "")
		s = s:gsub("%s+$", "")
		s = s:sub(1, 32)
		if s == "" then return nil end
		return s
	end
	local meta = readJson(pdir .. "/_meta.json") or {}
	local function writeMeta() return writeJson(pdir .. "/_meta.json", meta) end
	if type(meta.toggleKey) == "string" then
		local okK, kc = pcall(function() return Enum.KeyCode[meta.toggleKey] end)
		if okK and kc then toggleKey = kc end
	end
	local function listProfiles()
		local out = {}
		if not (hasFS and canList) then return out end
		pcall(function()
			if not isfolder(pdir) then return end
			for _, p in ipairs(listfiles(pdir)) do
				local n = tostring(p):match("([^/\\]+)%.json$")
				if n and n:sub(1, 1) ~= "_" then out[#out + 1] = n end
			end
		end)
		table.sort(out)
		return out
	end

	local data = {}
	if meta.autoload and type(meta.selected) == "string" then
		local d = readJson(pdir .. "/" .. meta.selected .. ".json")
		if d then data = d end
	end
	local reg = {}

	local custom = {}
	for _, r in ipairs({ "BG", "Panel", "Item", "Btn", "Text" }) do custom[r] = fromHex(data["__c_" .. r]) end
	applyPalette(custom, nil)
	local repaint

	local manual = Color3.fromRGB(
		math.clamp(tonumber(data.__r) or 0, 0, 255),
		math.clamp(tonumber(data.__g) or 140, 0, 255),
		math.clamp(tonumber(data.__b) or 255, 0, 255)
	)
	local autoColor = data.__auto == true
	local syncPicker
	local alpha = math.clamp((tonumber(data.__trans) or 0) / 100, 0, 1)

	local function snapshot()
		for flag, comp in pairs(reg) do
			local v = comp:Get()
			if v ~= nil then data[flag] = v end
		end
		data.__r = math.floor(manual.R * 255 + 0.5)
		data.__g = math.floor(manual.G * 255 + 0.5)
		data.__b = math.floor(manual.B * 255 + 0.5)
	end
	local function writeCfg() snapshot() end
	local function queueSave() end

	local accentVal = Instance.new("Color3Value")
	accentVal.Value = manual
	T.Accent, T.Accent2 = manual, accent2Of(manual)
	local themedFns = {}
	local function themed(fn) themedFns[#themedFns + 1] = fn; fn(T.Accent, T.Accent2) end
	local function tint(o, p)
		if p == "TextColor3" then
			themed(function(a)
				local c = readable(a)
				if c == a then
					local t = TGT[o]
					if t then t[p] = nil end
					o[p] = a
				else
					smooth(o, p, c)
				end
			end)
		else
			themed(function(a) o[p] = a end)
		end
	end
	local function tgrad(g, flip)
		themed(function(a, b) g.Color = flip and ColorSequence.new(b, a) or ColorSequence.new(a, b) end)
	end
	bind(accentVal.Changed, function(c)
		T.Accent, T.Accent2 = c, accent2Of(c)
		for i = 1, #themedFns do themedFns[i](T.Accent, T.Accent2) end
	end)

	local colorTween
	local function setColor(c)
		if colorTween then colorTween:Cancel() end
		manual = c
		accentVal.Value = c
		queueSave()
	end

	local bgObjs = {}
	local function bg(o)
		bgObjs[#bgObjs + 1] = o
		o.BackgroundTransparency = alpha
		return o
	end
	local function applyAlpha()
		for i = #bgObjs, 1, -1 do
			local o = bgObjs[i]
			if o.Parent then o.BackgroundTransparency = alpha else table.remove(bgObjs, i) end
		end
	end

	local ok, parent = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
	if not ok or not parent then parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
	local old = parent:FindFirstChild("NeoHubUI")
	if old then old:Destroy() end

	local gui = make("ScreenGui", { Name = "NeoHubUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = parent })
	repaint = function()
		applyPalette(custom, gui, function()
			for i = 1, #themedFns do themedFns[i](T.Accent, T.Accent2) end
		end)
	end
	bind(gui.Destroying, function()
		writeCfg()
		for _, c in ipairs(conns) do c:Disconnect() end
	end)

	local mobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local defW, defH = mobile and 480 or 590, mobile and 300 or 385
	local maxW, maxH = math.min(900, vp.X - 20), math.min(620, vp.Y - 20)
	local minW, minH = math.min(420, maxW), math.min(270, maxH)
	local curW = math.clamp(tonumber(data.__w) or defW, minW, maxW)
	local curH = math.clamp(tonumber(data.__h) or defH, minH, maxH)

	local main = make("CanvasGroup", { Name = "Main", Size = UDim2.fromOffset(curW, curH), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.BG, GroupTransparency = 1, Visible = false, Parent = gui })
	bg(main)
	corner(main, 12)
	local scale = make("UIScale", { Scale = 0.9, Parent = main })
	tint(stroke(main, T.Accent, 1, 0.55), "Color")
	make("ImageLabel", { Name = "MenuBG", Image = "rbxassetid://120217587003433", ScaleType = Enum.ScaleType.Crop, BackgroundTransparency = 1, ImageTransparency = 0.25, Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = main })

	local top = bg(make("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = T.Panel, Parent = main }))
	local titleLbl = make("TextLabel", { Text = title, Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0, 120, 1, 0), Parent = top })
	tgrad(grad(titleLbl, T.Accent2, T.Accent, 0), true)
	titleLbl.Position = UDim2.fromOffset(42, 0)
	local logo = make("ImageLabel", { Image = icon, BackgroundColor3 = T.Hover, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromOffset(26, 26), Position = UDim2.new(0, 12, 0.5, -13), Parent = top })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = logo })
	tint(stroke(logo, T.Accent, 1.2, 0.2), "Color")
	make("TextLabel", { Text = cfg.Subtitle or "Fina", TextColor3 = T.Sub, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(120, 2), Size = UDim2.new(0, 60, 1, 0), Parent = top })
	local line = make("Frame", { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.Accent, Parent = main })
	tint(line, "BackgroundColor3")
	line.BackgroundTransparency = 0.45

	local function topBtn(txt, x, hoverCol)
		local b = make("TextButton", { Text = txt, TextSize = 16, Font = Enum.Font.GothamBold, TextColor3 = T.Sub, BackgroundColor3 = hoverCol, BackgroundTransparency = 1, Size = UDim2.fromOffset(30, 26), Position = UDim2.new(1, x, 0.5, -13), Parent = top })
		corner(b, 7)
		bind(b.MouseEnter, function() tw(b, FAST, { BackgroundTransparency = 0.1, TextColor3 = Color3.new(1, 1, 1) }) end)
		bind(b.MouseLeave, function() tw(b, FAST, { BackgroundTransparency = 1, TextColor3 = T.Sub }) end)
		return b
	end
	local minBtn = topBtn("–", -72, T.Hover)
	local closeBtn = topBtn("✕", -38, Color3.fromRGB(200, 40, 60))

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

	local side = bg(make("Frame", { Position = UDim2.fromOffset(0, 43), Size = UDim2.new(0, 140, 1, -43), BackgroundColor3 = T.Panel, Parent = main }))
	make("Frame", { Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = T.Hover, Parent = side })
	local tabList = make("ScrollingFrame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -72), BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = side })
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabList })
	local content = make("Frame", { Position = UDim2.fromOffset(148, 51), Size = UDim2.new(1, -156, 1, -59), BackgroundTransparency = 1, ClipsDescendants = true, Parent = main })

	local plr = Players.LocalPlayer
	local foot = bg(make("Frame", { Position = UDim2.new(0, 8, 1, -56), Size = UDim2.new(1, -16, 0, 48), BackgroundColor3 = T.Item, Parent = side }))
	corner(foot, 10)
	stroke(foot, T.Hover, 1, 0.3)
	local footAv = make("ImageLabel", { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(7, 7), BackgroundColor3 = T.Hover, Parent = foot })
	corner(footAv, 17)
	tint(stroke(footAv, T.Accent, 1.5, 0.2), "Color")
	make("TextLabel", { Text = plr.DisplayName, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(48, 8), Size = UDim2.new(1, -54, 0, 16), Parent = foot })
	tint(make("TextLabel", { Text = mapName, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(48, 25), Size = UDim2.new(1, -54, 0, 14), Parent = foot }), "TextColor3")

	local grip = make("TextButton", { Text = "◢", TextSize = 16, BackgroundTransparency = 1, Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -24, 1, -24), ZIndex = 10, Parent = main })
	tint(grip, "TextColor3")
	do
		local rs, sMouse, sW, sH, sPos
		bind(grip.InputBegan, function(i)
			if isPress(i) then
				rs, sMouse, sW, sH, sPos = true, i.Position, curW, curH, main.Position
			end
		end)
		bind(UIS.InputChanged, function(i)
			if rs and isMove(i) then
				local d = (i.Position - sMouse) / math.max(scale.Scale, 0.1)
				curW = math.clamp(sW + d.X, minW, maxW)
				curH = math.clamp(sH + d.Y, minH, maxH)
				tw(main, DRAG, {
					Size = UDim2.fromOffset(curW, curH),
					Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + (curW - sW) / 2, sPos.Y.Scale, sPos.Y.Offset + (curH - sH) / 2),
				})
			end
		end)
		bind(UIS.InputEnded, function(i)
			if rs and isPress(i) then
				rs = false
				data.__w, data.__h = math.floor(curW), math.floor(curH)
				queueSave()
			end
		end)
	end

	local icoBtn = make("ImageButton", { Name = "NeoIcon", Image = icon, Size = UDim2.fromOffset(56, 56), AnchorPoint = Vector2.new(0.5, 0.5), Position = (tonumber(meta.icoX) and tonumber(meta.icoY)) and UDim2.fromScale(math.clamp(meta.icoX, 0.02, 0.98), math.clamp(meta.icoY, 0.03, 0.97)) or UDim2.new(0, 52, 0.5, 0), BackgroundColor3 = T.BG, ImageTransparency = 1, BackgroundTransparency = 1, Visible = false, ScaleType = Enum.ScaleType.Fit, Parent = gui })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = icoBtn })
	local icoStroke = stroke(icoBtn, T.Accent, 1.5, 1)
	tint(icoStroke, "Color")
	local icoScale = make("UIScale", { Parent = icoBtn })
	make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = icoBtn })

	local open = false
	local capturing = false

	local helpPop, helpOwner, qHover, helpConn = nil, nil, false, nil
	local function closeHelp()
		if helpConn then helpConn:Disconnect(); helpConn = nil end
		if helpPop then helpPop:Destroy() end
		helpPop, helpOwner = nil, nil
	end
	local function showHelp(btn, text)
		closeHelp()
		local sc = math.max(scale.Scale, 0.1)
		local pop = make("Frame", { Size = UDim2.fromOffset(230, 40), BackgroundColor3 = T.Panel, ZIndex = 40, Parent = main })
		corner(pop, 8)
		tint(stroke(pop, T.Accent, 1, 0.3), "Color")
		local lbl = make("TextLabel", { Text = text, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 10), ZIndex = 41, Parent = pop })
		local function place()
			local th = lbl.TextBounds.Y
			local okm, szm = pcall(function() return game:GetService("TextService"):GetTextSize(text, 12, lbl.Font, Vector2.new(210, 10000)) end)
			if okm then th = math.max(th, szm.Y) end
			th = math.max(th, 14)
			lbl.Size = UDim2.new(1, -20, 0, th)
			local h = th + 16
			pop.Size = UDim2.fromOffset(230, h)
			local rel = (btn.AbsolutePosition - main.AbsolutePosition) / sc
			local mw, mh = main.AbsoluteSize.X / sc, main.AbsoluteSize.Y / sc
			local x = math.clamp(rel.X - 8, 8, math.max(mw - 238, 8))
			local y = rel.Y + 24
			if y + h > mh - 8 then y = math.max(rel.Y - h - 6, 8) end
			pop.Position = UDim2.fromOffset(x, y)
		end
		place()
		lbl:GetPropertyChangedSignal("TextBounds"):Connect(place)
		helpPop, helpOwner = pop, btn

		helpConn = btn:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
			if helpOwner == btn then closeHelp() end
		end)
	end
	bind(UIS.InputBegan, function(i)
		if helpPop and isPress(i) and not qHover then closeHelp() end
	end)
	local function setOpen(v)
		open = v
		closeHelp()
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

	do
		local dragging, moved, startI, startP, target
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
					target = UDim2.new(startP.X.Scale, startP.X.Offset + d.X, startP.Y.Scale, startP.Y.Offset + d.Y)
					tw(icoBtn, DRAG, { Position = target })
				end
			end
		end)
		bind(UIS.InputEnded, function(i)
			if dragging and isPress(i) then
				dragging = false
				tw(icoScale, FAST, { Scale = 1 })
				if not moved then setOpen(true)
				else
					local t, g = target or icoBtn.Position, gui.AbsoluteSize
					meta.icoX = math.clamp(t.X.Scale + t.X.Offset / g.X, 0.02, 0.98)
					meta.icoY = math.clamp(t.Y.Scale + t.Y.Offset / g.Y, 0.03, 0.97)
					icoBtn.Position = UDim2.fromScale(meta.icoX, meta.icoY)
					writeMeta()
				end
			end
		end)
	end

	bind(minBtn.MouseButton1Click, function() setOpen(false) end)
	bind(closeBtn.MouseButton1Click, function() setOpen(false); task.delay(0.3, function() gui:Destroy() end) end)
	bind(UIS.InputBegan, function(i, gp)
		if not gp and not capturing and i.KeyCode == toggleKey then setOpen(not open) end
	end)

	task.spawn(function()
		local hue = manual:ToHSV()
		while gui.Parent do
			if autoColor and open then
				hue = (hue + 0.09) % 1
				if colorTween then colorTween:Cancel() end
				colorTween = tw(accentVal, TweenInfo.new(1, Enum.EasingStyle.Linear), { Value = Color3.fromHSV(hue, 0.85, 1) })
			end
			task.wait(1)
		end
	end)

	local holder = make("Frame", { Size = UDim2.new(0, 260, 1, -20), Position = UDim2.new(1, -272, 0, 0), BackgroundTransparency = 1, Parent = gui })
	make("UIListLayout", { Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom, Parent = holder })

	local Window = {}

	function Window:Notify(o)
		o = o or {}
		local slot = make("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, Parent = holder })
		local card = make("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.new(1.2, 0, 0, 0), BackgroundColor3 = T.Panel, ClipsDescendants = true, Parent = slot })
		corner(card, 10)
		stroke(card, T.Accent, 1, 0.5)
		tint(make("Frame", { Size = UDim2.new(0, 3, 1, 0), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = T.Accent, Parent = card }), "BackgroundColor3")
		make("TextLabel", { Text = o.Title or title, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -22, 0, 16), Parent = card })
		make("TextLabel", { Text = o.Text or "", TextColor3 = T.Sub, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Position = UDim2.fromOffset(14, 26), Size = UDim2.new(1, -22, 0, 26), Parent = card })
		tw(card, MED, { Position = UDim2.new() })
		task.delay(o.Time or 3, function()
			if not slot.Parent then return end
			local t = tw(card, FAST, { Position = UDim2.new(1.2, 0, 0, 0) })
			t.Completed:Wait()
			slot:Destroy()
		end)
	end

	function Window:Save() writeCfg() end
	function Window:RegisterFlag(flag, get, set)
		reg[flag] = { Get = get, Set = function(_, v) set(v) end }
		if data[flag] ~= nil then set(data[flag]) end
	end
	function Window:GetProfiles() return listProfiles() end

	function Window:SaveProfile(n)
		n = cleanName(n)
		if not n or not hasFS then return nil end
		snapshot()
		if not writeJson(pdir .. "/" .. n .. ".json", data) then return nil end
		meta.selected = n
		writeMeta()
		return n
	end

	function Window:LoadProfile(n)
		local d = n and readJson(pdir .. "/" .. n .. ".json")
		if not d then return false end
		for k in pairs(data) do data[k] = nil end
		for k, v in pairs(d) do data[k] = v end
		if colorTween then colorTween:Cancel() end
		manual = Color3.fromRGB(
			math.clamp(tonumber(d.__r) or 0, 0, 255),
			math.clamp(tonumber(d.__g) or 140, 0, 255),
			math.clamp(tonumber(d.__b) or 255, 0, 255)
		)
		autoColor = d.__auto == true
		accentVal.Value = manual
		if syncPicker then syncPicker(manual) end
		alpha = math.clamp((tonumber(d.__trans) or 0) / 100, 0, 1)
		applyAlpha()
		curW = math.clamp(tonumber(d.__w) or defW, minW, maxW)
		curH = math.clamp(tonumber(d.__h) or defH, minH, maxH)
		tw(main, MED, { Size = UDim2.fromOffset(curW, curH) })
		for flag, comp in pairs(reg) do
			local v = data[flag]
			if v ~= nil then
				if flag:sub(1, 2) == "__" then comp:Set(v, true) else comp:Set(v) end
			end
		end
		meta.selected = n
		writeMeta()
		queueSave()
		return true
	end

	function Window:DeleteProfile(n)
		if not (n and canDel and hasFS) then return false end
		local done = pcall(delfile, pdir .. "/" .. n .. ".json")
		if done and meta.selected == n then meta.selected = nil; writeMeta() end
		return done
	end

	local tabs, current = {}, nil
	local searchIndex = {}

	local function select(t)
		if current == t then return end
		closeHelp()
		if current then
			current.page.Visible = false
			tw(current.btn, FAST, { BackgroundTransparency = 1, TextColor3 = T.Sub })
			tw(current.ind, FAST, { Size = UDim2.fromOffset(2, 0) })
		end
		current = t
		t.page.Position = UDim2.fromOffset(0, 14)
		t.page.Visible = true
		tw(t.page, MED, { Position = UDim2.new() })
		tw(t.btn, FAST, { BackgroundTransparency = 0, TextColor3 = T.Text })
		tw(t.ind, MED, { Size = UDim2.fromOffset(2, 34) })
	end

	local function orderOf(saved, nm, fallback)
		if type(saved) == "table" then
			for i, v in ipairs(saved) do
				if v == nm then return i end
			end
		end
		return 1000 + fallback
	end

	local function enableReorder(it, list, vertical, onDone)
		local btn = it.btn
		local pressed, dragging, startPos, t0, ghost, baseAbs, sz = false, false, nil, 0, nil, nil, nil
		local lastLo, lastDir, lastSwap = nil, 0, 0
		bind(btn.InputBegan, function(i)
			if isPress(i) then pressed, dragging, startPos, t0 = true, false, i.Position, os.clock() end
		end)
		bind(UIS.InputChanged, function(i)
			if not (pressed and isMove(i)) then return end
			local d = i.Position - startPos
			if not dragging then
				if (vertical and math.abs(d.Y) or math.abs(d.X)) < 8 then return end
				if i.UserInputType == Enum.UserInputType.Touch and os.clock() - t0 < 0.25 then pressed = false; return end
				dragging = true
				table.sort(list, function(a, b) return a.btn.LayoutOrder < b.btn.LayoutOrder end)
				baseAbs, sz = btn.AbsolutePosition, btn.AbsoluteSize
				lastLo, lastDir, lastSwap = (vertical and baseAbs.Y or baseAbs.X), 0, 0
				ghost = btn:Clone()
				ghost.AutomaticSize = Enum.AutomaticSize.None
				ghost.Size = UDim2.fromOffset(sz.X, sz.Y)
				ghost.Position = UDim2.fromOffset(baseAbs.X, baseAbs.Y)
				ghost.BackgroundColor3 = T.Hover
				ghost.BackgroundTransparency = 0.05
				ghost.TextColor3 = T.Text
				ghost.ZIndex = 50
				stroke(ghost, T.Accent, 1.2, 0.2)
				ghost.Parent = gui
				btn.TextTransparency = 0.75
			end
			local nx = vertical and baseAbs.X or (baseAbs.X + d.X)
			local ny = vertical and (baseAbs.Y + d.Y) or baseAbs.Y
			tw(ghost, DRAG, { Position = UDim2.fromOffset(nx, ny) })

			local lo = vertical and ny or nx
			local hi = lo + (vertical and sz.Y or sz.X)
			if lo ~= lastLo then lastDir = lo > lastLo and 1 or -1; lastLo = lo end
			local cur = table.find(list, it)
			if cur and lastDir ~= 0 and os.clock() - lastSwap > 0.12 then
				local tgt
				local o = list[cur + lastDir]
				if o then
					local p, z = o.btn.AbsolutePosition, o.btn.AbsoluteSize
					local os0 = vertical and p.Y or p.X
					local oe = os0 + (vertical and z.Y or z.X)
					if lastDir > 0 then
						if hi > os0 + 3 then tgt = cur + 1 end
					elseif lo < oe - 3 then
						tgt = cur - 1
					end
				end
				if tgt then
					table.remove(list, cur)
					table.insert(list, tgt, it)
					for k, x in ipairs(list) do x.btn.LayoutOrder = k end
					lastSwap = os.clock()
				end
			end
		end)
		bind(UIS.InputEnded, function(i)
			if not (pressed and isPress(i)) then return end
			pressed = false
			if dragging then
				dragging = false
				if ghost then ghost:Destroy(); ghost = nil end
				btn.TextTransparency = 0
				it.suppress = true
				task.delay(0.2, function() it.suppress = false end)
				if onDone then onDone() end
			end
		end)
	end

	do
		local sBox = make("TextBox", {
			Text = "", PlaceholderText = "🔎 Tìm tính năng...", PlaceholderColor3 = T.Sub, ClearTextOnFocus = false,
			TextColor3 = T.Text, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundColor3 = T.Item, Position = UDim2.fromOffset(186, 8), Size = UDim2.new(1, -268, 0, 26), Parent = top,
		})
		corner(sBox, 8)
		make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = sBox })
		local sst = stroke(sBox, T.Accent, 1, 1)
		tint(sst, "Color")

		local sRes = bg(make("ScrollingFrame", {
			Position = UDim2.fromOffset(148, 48), Size = UDim2.new(1, -156, 0, 0), BackgroundColor3 = T.Panel,
			ScrollBarThickness = 2, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 20, ClipsDescendants = true, Parent = main,
		}))
		corner(sRes, 10)
		tint(stroke(sRes, T.Accent, 1, 0.4), "Color")
		tint(sRes, "ScrollBarImageColor3")
		make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sRes })
		make("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 7), Parent = sRes })

		local rows, firstHit = {}, nil
		local function hideRes()
			sRes.Visible = false
			sRes.Size = UDim2.new(1, -156, 0, 0)
		end

		local function goTo(e)
			sBox.Text = ""
			sBox:ReleaseFocus()
			hideRes()
			select(e.tab)
			if e.sub then e.sub.pick() end
			if e.frame then
				task.delay(0.12, function()
					local pg = e.frame:FindFirstAncestorWhichIsA("ScrollingFrame")
					if pg and pg:IsA("ScrollingFrame") then
						local y = e.frame.AbsolutePosition.Y - pg.AbsolutePosition.Y + pg.CanvasPosition.Y - 6
						tw(pg, MED, { CanvasPosition = Vector2.new(0, math.max(y, 0)) })
					end
					e.frame.BackgroundColor3 = T.Accent:Lerp(T.Item, 0.6)
					tw(e.frame, TweenInfo.new(0.9, Enum.EasingStyle.Quint), { BackgroundColor3 = T.Item })
				end)
			end
		end

		local function updateRes()
			for _, r in ipairs(rows) do r:Destroy() end
			rows, firstHit = {}, nil
			local q = string.lower(sBox.Text)
			q = q:gsub("^%s+", "")
			q = q:gsub("%s+$", "")
			if q == "" then hideRes(); return end
			local hits = {}
			for _, e in ipairs(searchIndex) do
				local pos = string.find(string.lower(e.name), q, 1, true)
				local inPath = (not pos) and string.find(string.lower(e.path), q, 1, true)
				if pos or inPath then hits[#hits + 1] = { e = e, rank = pos and (pos == 1 and 0 or 1) or 2 } end
			end
			table.sort(hits, function(a, b)
				if a.rank ~= b.rank then return a.rank < b.rank end
				return a.e.name < b.e.name
			end)
			local n = math.min(#hits, 40)
			if n == 0 then
				local r = make("TextLabel", { Text = "Không tìm thấy", TextColor3 = T.Sub, Size = UDim2.new(1, 0, 0, 32), Parent = sRes })
				rows[1] = r
				n = 1
			end
			for i = 1, #hits do
				if i > 40 then break end
				local e = hits[i].e
				if i == 1 then firstHit = e end
				local r = make("TextButton", { BackgroundColor3 = T.Item, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = i, Parent = sRes })
				corner(r, 7)
				make("TextLabel", { Text = e.name, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.6, -10, 1, 0), Parent = r })
				make("TextLabel", { Text = e.path, TextColor3 = T.Sub, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0.6, 0, 0, 0), Size = UDim2.new(0.4, -10, 1, 0), Parent = r })
				bind(r.MouseEnter, function() tw(r, FAST, { BackgroundColor3 = T.Hover }) end)
				bind(r.MouseLeave, function() tw(r, FAST, { BackgroundColor3 = T.Item }) end)
				bind(r.MouseButton1Click, function() goTo(e) end)
				rows[#rows + 1] = r
			end
			sRes.Visible = true
			sRes.CanvasPosition = Vector2.zero
			tw(sRes, FAST, { Size = UDim2.new(1, -156, 0, math.min(n * 34 + 10, 204)) })
		end

		bind(sBox:GetPropertyChangedSignal("Text"), updateRes)
		bind(sBox.Focused, function() tw(sst, FAST, { Transparency = 0.2 }); updateRes() end)
		bind(sBox.FocusLost, function(enter)
			tw(sst, FAST, { Transparency = 1 })
			if enter and firstHit then goTo(firstHit); return end
			task.delay(0.25, function()
				if sBox.Parent and not sBox:IsFocused() then hideRes() end
			end)
		end)
	end

	function Window:CreateTab(name)
		local btn = make("TextButton", { Text = string.upper(name), TextSize = 12, TextColor3 = T.Sub, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBold, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Hover, BackgroundTransparency = 1, LayoutOrder = orderOf(data.__tabOrder, name, #tabs), Parent = tabList })
		corner(btn, 8)
		make("UIPadding", { PaddingLeft = UDim.new(0, 14), Parent = btn })
		local ind = make("Frame", { Size = UDim2.fromOffset(2, 0), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -14, 0.5, 0), BackgroundColor3 = T.Accent, Parent = btn })
		corner(ind, 2)
		tint(ind, "BackgroundColor3")

		local root = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = content })
		local page = make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 2, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = root })
		tint(page, "ScrollBarImageColor3")
		make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
		make("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 24), Parent = page })

		local t = { btn = btn, ind = ind, page = root, name = name, subs = {} }
		tabs[#tabs + 1] = t
		bind(btn.MouseButton1Click, function() if not t.suppress then select(t) end end)
		enableReorder(t, tabs, true, function()
			local names = {}
			for _, o in ipairs(tabs) do names[#names + 1] = o.name end
			data.__tabOrder = names
			queueSave()
		end)
		searchIndex[#searchIndex + 1] = { name = name, path = "Mục chính", tab = t }
		bind(btn.MouseEnter, function() if current ~= t then tw(btn, FAST, { BackgroundTransparency = 0.6 }) end end)
		bind(btn.MouseLeave, function() if current ~= t then tw(btn, FAST, { BackgroundTransparency = 1 }) end end)
		if #tabs == 1 then select(t) end

		local Tab = {}
		function Tab:Select() select(t) end
		local curPage, curPrefix = page, name
		local ctxSub, ctxPath = nil, name

		local function addHelp(f, o)
			local info = o.Info or o.Desc or o.Description
			if type(info) ~= "string" or info == "" or not f.Parent then return end
			local lbl = f:FindFirstChildWhichIsA("TextLabel")
			local qb = make("TextButton", { Text = "?", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = T.Sub, BackgroundColor3 = T.Btn, Size = UDim2.fromOffset(18, 18), ZIndex = 6, Parent = f })
			make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = qb })
			tint(stroke(qb, T.Accent, 1, 0.5), "Color")
			if lbl then lbl.Size = UDim2.new(lbl.Size.X.Scale, lbl.Size.X.Offset - 26, lbl.Size.Y.Scale, lbl.Size.Y.Offset) end
			local function pos()
				local lx = lbl and (lbl.Position.X.Offset + math.min(lbl.TextBounds.X, lbl.AbsoluteSize.X)) or 12
				local cy = lbl and (lbl.Position.Y.Offset + lbl.Size.Y.Offset / 2) or 19
				qb.Position = UDim2.fromOffset(lx + 8, cy - 9)
			end
			pos()
			if lbl then
				bind(lbl:GetPropertyChangedSignal("TextBounds"), pos)
				bind(lbl:GetPropertyChangedSignal("AbsoluteSize"), pos)
			end
			bind(qb.MouseEnter, function() qHover = true; tw(qb, FAST, { BackgroundColor3 = T.BtnH }) end)
			bind(qb.MouseLeave, function() qHover = false; tw(qb, FAST, { BackgroundColor3 = T.Btn }) end)
			bind(qb.MouseButton1Click, function()
				if helpOwner == qb then closeHelp() else showHelp(qb, info) end
			end)
		end
		local function item(h, nm, o)
			local f = bg(make("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = T.Item, ClipsDescendants = true, Parent = curPage }))
			corner(f, 8)
			stroke(f, T.Hover, 1, 0.3)
			tint(make("Frame", { Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = T.Accent, BackgroundTransparency = 0.5, ZIndex = 2, Parent = f }), "BackgroundColor3")
			if nm then searchIndex[#searchIndex + 1] = { name = tostring(nm), path = ctxPath, tab = t, sub = ctxSub, frame = f } end
			if o and (o.Info or o.Desc or o.Description) then task.defer(addHelp, f, o) end
			return f
		end
		local function hoverFx(f, hit)
			bind(hit.MouseEnter, function() tw(f, FAST, { BackgroundColor3 = T.Hover }) end)
			bind(hit.MouseLeave, function() tw(f, FAST, { BackgroundColor3 = T.Item }) end)
		end
		local function label(parentF, txt, w)
			return make("TextLabel", { Text = txt, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -(w or 24), 0, 38), TextTruncate = Enum.TextTruncate.AtEnd, Parent = parentF })
		end
		local function flagOf(o) return o.Flag or (curPrefix .. ":" .. tostring(o.Name or "?")) end

		function Tab:AddSection(txt)
			local l = make("TextLabel", { Text = string.upper(txt), Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 20), Parent = curPage })
			tint(l, "TextColor3")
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
			local f = item(38, o.Name or "Button", o)
			label(f, o.Name or "Button")
			tint(make("TextLabel", { Text = "›", TextSize = 20, Position = UDim2.new(1, -28, 0, 0), Size = UDim2.fromOffset(20, 38), Parent = f }), "TextColor3")
			local hit = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
			hoverFx(f, hit)
			bind(hit.MouseButton1Click, function()
				f.BackgroundColor3 = T.Accent:Lerp(T.Item, 0.6)
				tw(f, MED, { BackgroundColor3 = T.Hover })
				if o.Callback then task.spawn(o.Callback) end
			end)
		end

		function Tab:AddButtonRow(o)
			local list = o.Buttons or {}
			local n = math.max(#list, 1)
			local row = make("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Parent = curPage })
			make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = row })
			local out = {}
			for i, bo in ipairs(list) do
				local style = bo.Style
				searchIndex[#searchIndex + 1] = { name = tostring(bo.Name or "Button"), path = ctxPath, tab = t, sub = ctxSub, frame = row }
				local b = make("TextButton", {
					Text = bo.Name or "Button", Font = Enum.Font.GothamBold, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd,
					BackgroundColor3 = style == "Danger" and Color3.fromRGB(200, 40, 60) or (style == "Accent" and T.Accent or T.Btn),
					Size = UDim2.new(1 / n, -(6 * (n - 1)) / n, 1, 0), Parent = row,
				})
				corner(b, 8)
				if style == "Accent" then
					themed(function(a) b.BackgroundColor3 = a; smooth(b, "TextColor3", onColor(a)) end)
				elseif style ~= "Danger" then
					themed(function() smooth(b, "TextColor3", ctext(T.Text, T.Btn)) end)
					stroke(b, T.BtnH, 1, 0.3)
				end
				local colored = style == "Accent" or style == "Danger"
				bind(b.MouseEnter, function()
					if colored then tw(b, FAST, { BackgroundTransparency = 0.2 }) else tw(b, FAST, { BackgroundColor3 = T.BtnH }) end
				end)
				bind(b.MouseLeave, function()
					if colored then tw(b, FAST, { BackgroundTransparency = 0 }) else tw(b, FAST, { BackgroundColor3 = T.Btn }) end
				end)
				bind(b.MouseButton1Click, function()
					local sc = b:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = b })
					sc.Scale = 0.94
					tw(sc, MED, { Scale = 1 })
					if bo.Callback then task.spawn(bo.Callback, b) end
				end)
				out[i] = b
			end
			return out
		end

		function Tab:AddToggle(o)
			local flag = flagOf(o)
			local state
			if not o.NoSave then state = data[flag] end
			if state == nil then state = o.Default or false end
			state = state == true
			local f = item(38, o.Name or "Toggle", o)
			label(f, o.Name or "Toggle", 70)
			local track = make("Frame", { Size = UDim2.fromOffset(38, 20), Position = UDim2.new(1, -50, 0.5, -10), BackgroundColor3 = T.Track, Parent = f })
			corner(track, 10)
			local knob = make("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = onColor(T.Track), Parent = track })
			corner(knob, 7)
			local hit = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
			hoverFx(f, hit)
			local function set(v, silent)
				state = v
				tw(track, FAST, { BackgroundColor3 = v and T.Accent or T.Track })
				tw(knob, FAST, { Position = v and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3), BackgroundColor3 = v and onColor(T.Accent) or onColor(T.Track) })
				if not silent then
					if not o.NoSave then data[flag] = v; queueSave() end
					if o.Callback then task.spawn(o.Callback, v) end
				end
			end
			themed(function(a)
				if state then track.BackgroundColor3 = a end
				smooth(knob, "BackgroundColor3", state and onColor(a) or onColor(T.Track))
			end)
			bind(hit.MouseButton1Click, function() set(not state) end)
			set(state, true)
			if o.Callback and not o.NoSave then task.spawn(o.Callback, state) end
			local comp = { Set = function(_, v, silent) set(v, silent) end, Get = function() return state end }
			if not o.NoSave then reg[flag] = comp end
			return comp
		end

		function Tab:AddSlider(o)
			local flag = flagOf(o)
			local min, max, inc = o.Min or 0, o.Max or 100, o.Increment or 1
			local val = (not o.NoSave) and tonumber(data[flag]) or nil
			if val == nil then val = o.Default or min end
			val = math.clamp(val, min, max)
			local f = item(54, o.Name or "Slider", o)
			label(f, o.Name or "Slider", 90).Size = UDim2.new(1, -90, 0, 30)
			local vl = make("TextLabel", { Text = tostring(val), Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -72, 0, 0), Size = UDim2.fromOffset(60, 30), Parent = f })
			tint(vl, "TextColor3")
			local bar = make("Frame", { Position = UDim2.new(0, 12, 0, 38), Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = T.Track, Parent = f })
			corner(bar, 3)
			local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = bar })
			corner(fill, 3)
			tgrad(grad(fill, T.Accent, T.Accent2, 0))
			local hit = make("TextButton", { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -26), BackgroundTransparency = 1, Parent = f })
			local function set(v, silent)
				v = math.clamp(math.floor((v - min) / inc + 0.5) * inc + min, min, max)
				v = math.floor(v * 1000 + 0.5) / 1000
				if v == val and not silent then return end
				val = v
				vl.Text = tostring(v)
				tw(fill, DRAG, { Size = UDim2.fromScale((v - min) / (max - min), 1) })
				if not silent then
					if not o.NoSave then data[flag] = v; queueSave() end
					if o.Callback then task.spawn(o.Callback, v) end
				end
			end
			local function fromX(x) set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)) end
			local dragging = false
			bind(hit.InputBegan, function(i) if isPress(i) then dragging = true; fromX(i.Position.X) end end)
			bind(UIS.InputChanged, function(i) if dragging and isMove(i) then fromX(i.Position.X) end end)
			bind(UIS.InputEnded, function(i) if isPress(i) then dragging = false end end)
			set(val, true)
			if o.Callback and not o.NoSave then task.spawn(o.Callback, val) end
			local comp = { Set = function(_, v, silent) set(v, silent) end, Get = function() return val end }
			if not o.NoSave then reg[flag] = comp end
			return comp
		end

		function Tab:AddDropdown(o)
			local flag = flagOf(o)
			local opts = o.Options or {}
			local sel
			if not o.NoSave then sel = data[flag] end
			local multi = o.Multi == true
			if multi then
				if type(sel) ~= "table" then sel = type(o.Default) == "table" and table.clone(o.Default) or {} end
				local kept = {}
				for _, v in ipairs(sel) do if table.find(opts, v) then kept[#kept + 1] = v end end
				sel = kept
			else
				if sel == nil then sel = o.Default end
				if sel ~= nil and not table.find(opts, sel) then sel = nil end
			end
			local isOpen = false
			local visCount = #opts
			local f = item(38, o.Name or "Dropdown", o)
			f.ClipsDescendants = true
			local ddLbl = label(f, o.Name or "Dropdown", 130)
			ddLbl.Size = UDim2.new(0.42, -12, 0, 38)
			ddLbl.TextTruncate = Enum.TextTruncate.AtEnd
			local selLbl = make("TextLabel", { Text = tostring(sel or "..."), TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0.42, 0, 0, 0), Size = UDim2.new(0.58, -34, 0, 38), Parent = f })
			tint(selLbl, "TextColor3")
			local arrow = make("TextLabel", { Text = "v", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = T.Sub, Position = UDim2.new(1, -26, 0, 0), Size = UDim2.fromOffset(18, 38), Parent = f })
			local hit = make("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Parent = f })
			local head = make("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = T.Hover, BackgroundTransparency = 1, ZIndex = 0, Parent = f })
			corner(head, 8)
			bind(hit.MouseEnter, function() tw(head, FAST, { BackgroundTransparency = 0 }) end)
			bind(hit.MouseLeave, function() tw(head, FAST, { BackgroundTransparency = 1 }) end)

			local box = make("TextBox", {
				Text = "", PlaceholderText = "🔎 Tìm...", PlaceholderColor3 = T.Sub, ClearTextOnFocus = false,
				TextColor3 = T.Text, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
				BackgroundColor3 = T.Hover, Position = UDim2.fromOffset(8, 42), Size = UDim2.new(1, -16, 0, 26), Parent = f,
			})
			corner(box, 6)
			make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = box })
			local bst = stroke(box, T.Accent, 1, 1)
			tint(bst, "Color")
			bind(box.Focused, function() tw(bst, FAST, { Transparency = 0.2 }) end)
			bind(box.FocusLost, function() tw(bst, FAST, { Transparency = 1 }) end)

			local list = make("ScrollingFrame", { Position = UDim2.fromOffset(0, 74), Size = UDim2.new(1, 0, 1, -74), BackgroundTransparency = 1, ScrollBarThickness = 2, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = f })
			tint(list, "ScrollBarImageColor3")
			make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
			make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4), Parent = list })
			local noRes = make("TextLabel", { Text = "Không tìm thấy", TextColor3 = T.Sub, TextSize = 12, Position = UDim2.fromOffset(0, 74), Size = UDim2.new(1, 0, 0, 26), Visible = false, Parent = f })

			local btns = {}
			local function isSel(n) if multi then return table.find(sel, n) ~= nil end return n == sel end
			local function refresh()
				if multi then selLbl.Text = #sel > 0 and table.concat(sel, ", ") or "..." else selLbl.Text = tostring(sel or "...") end
				for n, b in pairs(btns) do
					local on = isSel(n)
					b.Text = (on and "✓ " or "") .. tostring(n)
					b.Font = on and Enum.Font.GothamBold or Enum.Font.GothamMedium
					b.BackgroundColor3 = on and T.Accent or T.Hover
					b.BackgroundTransparency = on and 0 or 0.4
					b.TextColor3 = on and onColor(T.Accent) or T.Text
				end
			end
			themed(function() refresh() end)
			local function openH()
				return isOpen and (74 + math.max(math.min(visCount, 6), 1) * 30 + 4) or 38
			end
			local function applyFilter()
				local q = string.lower(box.Text)
				visCount = 0
				for n, b in pairs(btns) do
					local show = q == "" or string.find(string.lower(tostring(n)), q, 1, true) ~= nil
					b.Visible = show
					if show then visCount += 1 end
				end
				noRes.Visible = visCount == 0
				list.CanvasPosition = Vector2.zero
				if isOpen then tw(f, MED, { Size = UDim2.new(1, 0, 0, openH()) }) end
			end
			bind(box:GetPropertyChangedSignal("Text"), applyFilter)
			local function build()
				for _, b in pairs(btns) do b:Destroy() end
				btns = {}
				for idx, n in ipairs(opts) do
					local b = make("TextButton", { Text = tostring(n), LayoutOrder = idx, BackgroundColor3 = T.Hover, BackgroundTransparency = 0.4, Size = UDim2.new(1, 0, 0, 26), Parent = list })
					corner(b, 6)
					btns[n] = b
					bind(b.MouseEnter, function() tw(b, FAST, { BackgroundTransparency = isSel(n) and 0.15 or 0 }) end)
					bind(b.MouseLeave, function() tw(b, FAST, { BackgroundTransparency = isSel(n) and 0 or 0.4 }) end)
					bind(b.MouseButton1Click, function()
						if multi then
							local at = table.find(sel, n)
							if at then table.remove(sel, at) else table.insert(sel, n) end
							refresh()
							local copy = table.clone(sel)
							if not o.NoSave then data[flag] = copy; queueSave() end
							if o.Callback then task.spawn(o.Callback, copy) end
							return
						end
						sel = n
						refresh()
						isOpen = false
						tw(f, MED, { Size = UDim2.new(1, 0, 0, 38) })
						tw(arrow, MED, { Rotation = 0 })
						box.Text = ""
						if not o.NoSave then data[flag] = n; queueSave() end
						if o.Callback then task.spawn(o.Callback, n) end
					end)
				end
				refresh()
				applyFilter()
			end
			bind(hit.MouseButton1Click, function()
				isOpen = not isOpen
				tw(f, MED, { Size = UDim2.new(1, 0, 0, openH()) })
				tw(arrow, MED, { Rotation = isOpen and 180 or 0 })
			end)
			build()
			if sel ~= nil and o.Callback and not o.NoSave then task.spawn(o.Callback, sel) end
			local comp = {
				Set = function(_, v, silent)
					if multi then sel = type(v) == "table" and table.clone(v) or {} else sel = v end
					refresh()
					if not silent then
						if not o.NoSave then data[flag] = v; queueSave() end
						if o.Callback then task.spawn(o.Callback, v) end
					end
				end,
				Get = function() return sel end,
				Refresh = function(_, newOpts, newSel)
					opts = newOpts or {}
					if multi then
						local kept = {}
						for _, v in ipairs(type(newSel) == "table" and newSel or sel) do if table.find(opts, v) then kept[#kept + 1] = v end end
						sel = kept
						build()
						return
					end
					if newSel == nil and sel ~= nil and table.find(opts, sel) then newSel = sel end
					sel = newSel
					build()
				end,
			}
			if not o.NoSave then reg[flag] = comp end
			return comp
		end

		function Tab:AddList(o)
			local function auto(props)
				props.Size, props.AutomaticSize, props.BackgroundTransparency = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y, 1
				return make("Frame", props)
			end
			local holder = auto({ Parent = curPage })
			make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })

			local head = make("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = 1, Parent = holder })
			tint(make("TextLabel", { Text = o.Title or "", Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0.36, -4, 1, 0), Parent = head }), "TextColor3")
			local right = { Position = UDim2.fromScale(0.36, 0), Size = UDim2.new(0.64, -1, 1, 0), BackgroundColor3 = T.Btn, Font = Enum.Font.GothamBold, TextSize = 12, Parent = head }
			local pick, box
			if o.Search then
				right.Text, right.PlaceholderText, right.PlaceholderColor3 = "", o.Search, T.Sub
				right.ClearTextOnFocus, right.TextColor3, right.TextXAlignment = false, T.Text, Enum.TextXAlignment.Left
				box = make("TextBox", right)
				make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = box })
				bind(box.Focused, function() if o.OnFocus then o.OnFocus() end end)
				bind(box:GetPropertyChangedSignal("Text"), function() if o.OnSearch then o.OnSearch(box.Text) end end)
			else
				pick = make("TextButton", right)
				bind(pick.MouseButton1Click, function() if o.OnButton then o.OnButton() end end)
			end
			corner(box or pick, 8)
			tint(stroke(box or pick, T.Accent, 1, 0.4), "Color")

			local grid = make("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, LayoutOrder = 2, Parent = holder })
			tint(grid, "ScrollBarImageColor3")
			make("UIGridLayout", { CellSize = o.Columns == 1 and UDim2.new(1, -6, 0, 32) or UDim2.new(0.5, -6, 0, 32), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })

			local btns, items = {}, {}
			local cols = o.Columns == 1 and 1 or 2
			local limitRows = math.max(1, math.ceil((tonumber(o.Limit) or 2 * cols) / cols))
			local expanded, rowsN, gTw = false, 0, nil
			local arrow = make("TextLabel", { Text = "›", Font = Enum.Font.GothamBold, TextSize = 18, Rotation = 90, Visible = false, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 1, Parent = nil })
			tint(arrow, "TextColor3")
			local tog = make("TextButton", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 3, Visible = false, Parent = holder })
			arrow.Size, arrow.Position, arrow.LayoutOrder, arrow.Parent = UDim2.fromScale(1, 1), UDim2.new(), 1, tog
			local function applyGrid(animate)
				local shown = expanded and math.min(rowsN, 6) or math.min(rowsN, limitRows)
				local h = math.max(shown * 38 - 6, 0)
				if gTw then gTw:Cancel() gTw = nil end
				grid.ScrollingEnabled = expanded
				if not expanded then grid.CanvasPosition = Vector2.zero end
				local more = rowsN > limitRows
				tog.Visible = more
				if animate then
					gTw = tw(grid, MED, { Size = UDim2.new(1, 0, 0, h) })
					tw(arrow, MED, { Rotation = expanded and -90 or 90 })
				else
					grid.Size = UDim2.new(1, 0, 0, h)
					arrow.Rotation = expanded and -90 or 90
				end
			end
			bind(tog.MouseButton1Click, function() expanded = not expanded applyGrid(true) end)
			local function paint(i)
				local b, it = btns[i], items[i]
				b.Text = (it.On and "✓ " or "") .. it.Text
				b.Font = it.On and Enum.Font.GothamBold or Enum.Font.GothamMedium
				b.BackgroundColor3 = it.On and T.Accent or T.Btn
				b.TextColor3 = it.On and onColor(T.Accent) or T.Text
			end
			themed(function() for i = 1, #items do paint(i) end end)
			return {
				Set = function(_, new)
					items = new
					for i = 1, #items do
						if not btns[i] then
							local b = make("TextButton", { LayoutOrder = i, TextSize = 12, Parent = grid })
							corner(b, 8)
							btns[i] = b
							bind(b.MouseButton1Click, function() if o.OnClick then o.OnClick(items[i]) end end)
						end
						btns[i].Visible = true
						paint(i)
					end
					for i = #items + 1, #btns do btns[i].Visible = false end
					rowsN = math.ceil(#items / cols)
					grid.Visible = rowsN > 0
					applyGrid(false)
				end,
				Top = function() grid.CanvasPosition = Vector2.zero end,
				SetButton = function(_, text) if pick then pick.Text = text end end,
				Clear = function() if box then box.Text = "" end end,
			}
		end

		function Tab:AddTextbox(o)
			local f = item(38, o.Name or "Textbox", o)
			local tbLbl = label(f, o.Name or "Textbox", 180)
			tbLbl.Size = UDim2.new(0.42, -12, 0, 38)
			local box = make("TextBox", {
				Text = o.Default or "", PlaceholderText = o.Placeholder or "...", PlaceholderColor3 = T.Sub,
				ClearTextOnFocus = false, TextColor3 = T.Text, Font = Enum.Font.GothamMedium, TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = T.Hover,
				Size = UDim2.new(0.58, -12, 0, 26), Position = UDim2.new(0.42, 0, 0.5, -13), Parent = f,
			})
			corner(box, 6)
			make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = box })
			local st = stroke(box, T.Accent, 1, 1)
			tint(st, "Color")
			bind(box.Focused, function() tw(st, FAST, { Transparency = 0.2 }) end)
			bind(box.FocusLost, function(enter)
				tw(st, FAST, { Transparency = 1 })
				if o.Callback then task.spawn(o.Callback, box.Text, enter) end
			end)
			return { Get = function() return box.Text end, Set = function(_, v) box.Text = tostring(v or "") end }
		end

		function Tab:AddPalette(o)
			local f = item(64, o.Name or "Màu", o)
			label(f, o.Name or "Màu").Size = UDim2.new(1, -24, 0, 30)
			local row = make("Frame", { Position = UDim2.fromOffset(12, 32), Size = UDim2.new(1, -24, 0, 26), BackgroundTransparency = 1, Parent = f })
			make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = row })
			for _, col in ipairs(o.Colors or {}) do
				local b = make("TextButton", { Size = UDim2.fromOffset(26, 26), BackgroundColor3 = col, Parent = row })
				corner(b, 13)
				local sc = make("UIScale", { Parent = b })
				bind(b.MouseEnter, function() tw(sc, FAST, { Scale = 1.18 }) end)
				bind(b.MouseLeave, function() tw(sc, FAST, { Scale = 1 }) end)
				bind(b.MouseButton1Click, function()
					tw(sc, TweenInfo.new(0.08), { Scale = 0.9 }).Completed:Connect(function() tw(sc, FAST, { Scale = 1.18 }) end)
					if o.Callback then task.spawn(o.Callback, col) end
				end)
			end
		end

		function Tab:AddColorPicker(o)
			local f = item(142, o.Name or "Bảng màu", o)
			label(f, o.Name or "Bảng màu").Size = UDim2.new(1, -24, 0, 28)
			local h, s, v = (o.Default or Color3.new(1, 1, 1)):ToHSV()
			local sv = make("TextButton", { Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -58, 0, 104), BackgroundColor3 = Color3.fromHSV(h, 1, 1), ClipsDescendants = true, Parent = f })
			corner(sv, 6)
			local wf = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3, Parent = sv })
			make("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = wf })
			local bf = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 4, Parent = sv })
			make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0), Parent = bf })
			local svCur = make("Frame", { Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 6, Parent = sv })
			make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = svCur })
			stroke(svCur, Color3.new(1, 1, 1), 2, 0)
			local hb = make("TextButton", { Position = UDim2.new(1, -34, 0, 30), Size = UDim2.fromOffset(22, 104), BackgroundColor3 = Color3.new(1, 1, 1), Parent = f })
			corner(hb, 6)
			make("UIGradient", { Rotation = 90, Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)), ColorSequenceKeypoint.new(1 / 6, Color3.fromHSV(1 / 6, 1, 1)),
				ColorSequenceKeypoint.new(2 / 6, Color3.fromHSV(2 / 6, 1, 1)), ColorSequenceKeypoint.new(3 / 6, Color3.fromHSV(3 / 6, 1, 1)),
				ColorSequenceKeypoint.new(4 / 6, Color3.fromHSV(4 / 6, 1, 1)), ColorSequenceKeypoint.new(5 / 6, Color3.fromHSV(5 / 6, 1, 1)),
				ColorSequenceKeypoint.new(1, Color3.fromHSV(0, 1, 1)),
			}), Parent = hb })
			local hCur = make("Frame", { Size = UDim2.new(1, 4, 0, 4), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 6, Parent = hb })
			stroke(hCur, Color3.new(0, 0, 0), 1, 0.3)
			local function apply(silent)
				sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
				svCur.Position = UDim2.fromScale(s, 1 - v)
				hCur.Position = UDim2.new(0.5, 0, h, 0)
				if not silent and o.Callback then o.Callback(Color3.fromHSV(h, s, v)) end
			end
			local function py(i) return i.Position.Y + GuiService:GetGuiInset().Y end
			local function fromSV(i)
				s = math.clamp((i.Position.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, 0, 1)
				v = 1 - math.clamp((py(i) - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, 0, 1)
				apply()
			end
			local function fromH(i)
				h = math.clamp((py(i) - hb.AbsolutePosition.Y) / hb.AbsoluteSize.Y, 0, 1)
				apply()
			end
			local dSV, dH = false, false
			bind(sv.InputBegan, function(i) if isPress(i) then dSV = true; fromSV(i) end end)
			bind(hb.InputBegan, function(i) if isPress(i) then dH = true; fromH(i) end end)
			bind(UIS.InputChanged, function(i)
				if not isMove(i) then return end
				if dSV then fromSV(i) elseif dH then fromH(i) end
			end)
			bind(UIS.InputEnded, function(i) if isPress(i) then dSV, dH = false, false end end)
			apply(true)
			return {
				Set = function(_, c, silent)
					local nh, ns, nv = c:ToHSV()
					if ns > 0.001 and nv > 0.001 then h = nh end
					s, v = ns, nv
					apply(silent)
				end,
			}
		end

		function Tab:AddInfo(o)
			o = o or {}
			local f = item(60)
			local top = 10
			if o.Title then
				top = 28
				tint(make("TextLabel", { Text = o.Title, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 16), Parent = f }), "TextColor3")
			end
			local holder = make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(12, top), Size = UDim2.new(1, -24, 0, 14), Parent = f })
			local rows, curText = {}, tostring(o.Text or "")
			local limit = math.max(1, tonumber(o.Limit or o.MaxLines) or 2)
			local expanded, lastW, running = false, 0, {}
			local TextService = game:GetService("TextService")
			local arrow = make("TextLabel", { Text = "›", Font = Enum.Font.GothamBold, TextSize = 18, Rotation = 90, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -20), Visible = false, Parent = f })
			tint(arrow, "TextColor3")
			local hit = make("TextButton", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -22), Visible = false, ZIndex = 3, Parent = f })
			local function go(obj, p, animate)
				local old = running[obj]
				if old then old:Cancel() running[obj] = nil end
				if animate then running[obj] = tw(obj, MED, p) else for k, v in pairs(p) do obj[k] = v end end
			end
			local function layout(animate)
				lastW = f.AbsoluteSize.X
				local w = math.max(f.AbsoluteSize.X - 24, 120)
				local lines = {}
				for line in (curText:gsub("\r", "") .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
				if #lines == 0 then lines[1] = "" end
				local y, cy = 0, 0
				for i, line in ipairs(lines) do
					local r = rows[i]
					if not r then
						r = make("TextLabel", { TextColor3 = T.Sub, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = holder })
						rows[i] = r
					end
					r.Visible = true
					r.Text = line
					local ok, sz = pcall(function() return TextService:GetTextSize(line == "" and " " or line, 12, r.Font, Vector2.new(w, 10000)) end)
					local h = math.max(ok and sz.Y or 14, 16)
					r.Position = UDim2.fromOffset(0, y)
					r.Size = UDim2.new(1, 0, 0, h)
					y = y + h + 1
					if i == math.min(limit, #lines) then cy = y end
				end
				for i = #lines + 1, #rows do rows[i].Visible = false end
				y, cy = math.max(y - 1, 14), math.max(cy - 1, 14)
				local more = #lines > limit
				hit.Visible, arrow.Visible = more, more
				local showY = (more and not expanded) and cy or y
				local extra = more and 20 or 0
				go(holder, { Size = UDim2.new(1, -24, 0, showY) }, animate)
				go(f, { Size = UDim2.new(1, 0, 0, top + showY + 10 + extra) }, animate)
				go(arrow, { Rotation = expanded and -90 or 90 }, animate)
			end
			bind(hit.MouseButton1Click, function() expanded = not expanded layout(true) end)
			bind(f:GetPropertyChangedSignal("AbsoluteSize"), function() if math.abs(f.AbsoluteSize.X - lastW) > 0.5 then layout(false) end end)
			layout(false)
			return { Frame = f, Body = holder, Set = function(_, txt) curText = tostring(txt); layout(false) end, Expand = function(_, v) expanded = v and true or false layout(true) end }
		end

		function Tab:AddKeybind(o)
			local f = item(38, o.Name or "Phím tắt", o)
			label(f, o.Name or "Phím tắt", 130)
			local kb = make("TextButton", { Font = Enum.Font.GothamBold, TextSize = 12, BackgroundColor3 = T.Btn, Size = UDim2.fromOffset(100, 26), Position = UDim2.new(1, -112, 0.5, -13), Parent = f })
			corner(kb, 6)
			tint(stroke(kb, T.Accent, 1, 0.55), "Color")
			themed(function() smooth(kb, "TextColor3", ctext(T.Text, T.Btn)) end)
			local key, listening = o.Default, false
			local function show() kb.Text = key and key.Name or "Chưa gán" end
			show()
			bind(kb.MouseButton1Click, function()
				if listening then return end
				listening, capturing = true, true
				kb.Text = "Nhấn phím..."
			end)
			bind(UIS.InputBegan, function(i)
				if not listening or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
				listening = false
				task.defer(function() capturing = false end)
				if i.KeyCode ~= Enum.KeyCode.Escape then
					key = i.KeyCode
					if o.Callback then task.spawn(o.Callback, key) end
				end
				show()
			end)
			return { Get = function() return key end }
		end

		function Tab:CreateColumns(o)
			o = o or {}
			local ratio = math.clamp(tonumber(o.Ratio) or 0.5, 0.25, 0.75)
			local holder = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = curPage })
			make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Top, SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
			local function col(w, order)
				local c = make("Frame", { Size = UDim2.new(w, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = holder })
				make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = c })
				return c
			end
			local basePrefix, baseSub, basePath = curPrefix, ctxSub, ctxPath
			local function proxy(c, tag)
				return setmetatable({}, { __index = function(_, k)
					local fn = Tab[k]
					if k == "CreateSubTab" or k == "CreateColumns" or type(fn) ~= "function" then return nil end
					return function(_, ...)
						local op, opf, os_, opath = curPage, curPrefix, ctxSub, ctxPath
						curPage, curPrefix, ctxSub, ctxPath = c, basePrefix .. "#" .. tag, baseSub, basePath
						local r = table.pack(pcall(fn, Tab, ...))
						curPage, curPrefix, ctxSub, ctxPath = op, opf, os_, opath
						if not r[1] then error(r[2], 0) end
						return table.unpack(r, 2, r.n)
					end
				end })
			end
			local L, R = proxy(col(ratio, 1), "L"), proxy(col(1 - ratio, 2), "R")
			if o.LeftTitle then L:AddSection(o.LeftTitle) end
			if o.RightTitle then R:AddSection(o.RightTitle) end
			return L, R
		end

		function Tab:CreateGroup(title)
			local g = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = curPage })
			make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = g })
			local bp, bs, bpath = curPrefix, ctxSub, ctxPath
			local P = setmetatable({}, { __index = function(_, k)
				local fn = Tab[k]
				if k == "CreateSubTab" or k == "CreateColumns" or k == "CreateGroup" or type(fn) ~= "function" then return nil end
				return function(_, ...)
					local op, opf, os_, opath = curPage, curPrefix, ctxSub, ctxPath
					curPage, curPrefix, ctxSub, ctxPath = g, bp, bs, bpath
					local r = table.pack(pcall(fn, Tab, ...))
					curPage, curPrefix, ctxSub, ctxPath = op, opf, os_, opath
					if not r[1] then error(r[2], 0) end
					return table.unpack(r, 2, r.n)
				end
			end })
			if title then P:AddSection(title) end
			return P
		end

		local subBar, curSub
		local function selectSub(sb)
			if curSub == sb then return end
			closeHelp()
			if curSub then
				curSub.page.Visible = false
				tw(curSub.btn, FAST, { TextColor3 = T.Sub })
			end
			curSub = sb
			sb.page.Position = UDim2.fromOffset(0, 40)
			sb.page.Visible = true
			tw(sb.page, MED, { Position = UDim2.fromOffset(0, 36) })
			tw(sb.btn, FAST, { TextColor3 = T.Accent })
		end

		function Tab:CreateSubTab(subName)
			if not subBar then
				page.Visible = false
				subBar = make("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = root })
				make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = subBar })
			end
			local sbtn = make("TextButton", { Text = subName, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = T.Sub, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = orderOf(data["__sub:" .. name], subName, #t.subs), Parent = subBar })
			make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = sbtn })
			local spage = make("ScrollingFrame", { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36), BackgroundTransparency = 1, ScrollBarThickness = 2, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = root })
			tint(spage, "ScrollBarImageColor3")
			make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = spage })
			make("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 24), Parent = spage })
			local sb = { btn = sbtn, page = spage, name = subName }
			sb.pick = function() selectSub(sb) end
			t.subs[#t.subs + 1] = sb
			searchIndex[#searchIndex + 1] = { name = subName, path = "Mục con · " .. name, tab = t, sub = sb }
			themed(function(a)
				smooth(sbtn, "TextColor3", curSub == sb and a or T.Sub)
			end)
			bind(sbtn.MouseButton1Click, function() if not sb.suppress then selectSub(sb) end end)
			enableReorder(sb, t.subs, false, function()
				local names = {}
				for _, o in ipairs(t.subs) do names[#names + 1] = o.name end
				data["__sub:" .. name] = names
				queueSave()
			end)
			bind(sbtn.MouseEnter, function() if curSub ~= sb then tw(sbtn, FAST, { TextColor3 = T.Text }) end end)
			bind(sbtn.MouseLeave, function() if curSub ~= sb then tw(sbtn, FAST, { TextColor3 = T.Sub }) end end)
			if not curSub then selectSub(sb) end

			local prefix = name .. ">" .. subName
			return setmetatable({}, { __index = function(_, k)
				local fn = Tab[k]
				if k == "CreateSubTab" or type(fn) ~= "function" then return nil end
				return function(_, ...)
					local op, opf, os_, opath = curPage, curPrefix, ctxSub, ctxPath
					curPage, curPrefix, ctxSub, ctxPath = spage, prefix, sb, name .. " › " .. subName
					local r = table.pack(pcall(fn, Tab, ...))
					curPage, curPrefix, ctxSub, ctxPath = op, opf, os_, opath
					if not r[1] then error(r[2], 0) end
					return table.unpack(r, 2, r.n)
				end
			end })
		end

		return Tab
	end

	local function buildSettings(tab)
		local L, R = tab:CreateColumns({ Ratio = 0.5 })
		local uiT = L:CreateGroup("Interface")
		local miscT = L:CreateGroup("Misc")
		local themeT = R:CreateGroup("Theme Colors")
		local cfgT = R:CreateGroup("Config")
		local pk

		uiT:AddToggle({
			Name = "Auto Change Color (1s)", Flag = "__auto", Default = false,
			Callback = function(v)
				autoColor = v
				if not v then
					if colorTween then colorTween:Cancel() end
					tw(accentVal, MED, { Value = manual })
				end
			end,
		})
		uiT:AddPalette({
			Name = "Quick Colors",
			Colors = {
				Color3.fromRGB(0, 140, 255), Color3.fromRGB(0, 220, 255), Color3.fromRGB(150, 80, 255),
				Color3.fromRGB(255, 70, 160), Color3.fromRGB(255, 60, 70), Color3.fromRGB(255, 150, 30), Color3.fromRGB(40, 230, 120),
			},
			Callback = function(c)
				if pk then pk:Set(c, true) end
				setColor(c)
			end,
		})
		pk = uiT:AddColorPicker({ Name = "Accent Color", Default = manual, Callback = function(c) setColor(c) end })
		syncPicker = function(c) pk:Set(c, true) end
		uiT:AddSlider({
			Name = "Menu Transparency (%)", Flag = "__trans", Min = 0, Max = 100, Default = 0,
			Callback = function(v) alpha = v / 100; applyAlpha() end,
		})
		uiT:AddButtonRow({ Buttons = { {
			Name = "Reset Menu Size",
			Callback = function()
				curW, curH = math.clamp(defW, minW, maxW), math.clamp(defH, minH, maxH)
				data.__w, data.__h = nil, nil
				tw(main, MED, { Size = UDim2.fromOffset(curW, curH), Position = UDim2.fromScale(0.5, 0.5) })
				queueSave()
			end,
		} } })

		miscT:AddKeybind({
			Name = "Toggle Key", Default = toggleKey,
			Callback = function(k)
				toggleKey = k
				meta.toggleKey = k.Name
				local saved = writeMeta()
				Window:Notify({ Text = "Menu toggle key: " .. k.Name .. (saved and "" or " (could not write file)") })
			end,
		})
		miscT:AddButtonRow({ Buttons = {
			{ Name = "Reset Icon", Callback = function()
				meta.icoX, meta.icoY = nil, nil
				writeMeta()
				icoBtn.Position = UDim2.new(0, 52, 0.5, 0)
			end },
			{ Name = "Destroy UI", Style = "Danger", Callback = function() Window:Destroy() end },
		} })

		local ROLES = {
			{ "BG", "Background" }, { "Panel", "Sidebar & Topbar" }, { "Item", "Item Frame" },
			{ "Btn", "Buttons & Tabs" }, { "Text", "Text" },
		}
		local roleNames, roleKey = {}, {}
		for _, ru in ipairs(ROLES) do table.insert(roleNames, ru[2]); roleKey[ru[2]] = ru[1] end
		local curRole = ROLES[1][1]
		local rolePick
		themeT:AddDropdown({
			Name = "Select Part", Options = roleNames, Default = roleNames[1], NoSave = true,
			Callback = function(n)
				curRole = roleKey[n] or curRole
				if rolePick then rolePick:Set(T[curRole], true) end
			end,
		})
		rolePick = themeT:AddColorPicker({
			Name = "Part Color", Default = T[curRole],
			Callback = function(c) custom[curRole] = q(c); repaint() end,
		})
		for _, ru in ipairs(ROLES) do
			local r = ru[1]
			reg["__c_" .. r] = {
				Get = function() return custom[r] and toHex(custom[r]) or nil end,
				Set = function(_, v)
					custom[r] = fromHex(v)
					repaint()
					if r == curRole and rolePick then rolePick:Set(T[r], true) end
				end,
			}
		end
		themeT:AddButton({ Name = "Reset Theme Colors", Callback = function()
			for _, ru in ipairs(ROLES) do custom[ru[1]] = nil; data["__c_" .. ru[1]] = nil end
			repaint()
			rolePick:Set(T[curRole], true)
		end })

		if not (hasFS and canList) then cfgT:AddLabel("Executor does not support saving/listing files") end
		local profDD
		profDD = cfgT:AddDropdown({
			Name = "Saved Configs", Options = Window:GetProfiles(), Default = meta.selected, NoSave = true,
			Callback = function(n) meta.selected = n; writeMeta() end,
		})
		local armedName, armedAt = nil, 0
		cfgT:AddButtonRow({ Buttons = {
			{ Name = "Load", Style = "Accent", Callback = function()
				local n = profDD:Get()
				if not n then Window:Notify({ Text = "No config selected." }); return end
				if Window:LoadProfile(n) then Window:Notify({ Text = "Loaded: " .. n })
				else Window:Notify({ Text = "Could not read file: " .. n }) end
			end },
			{ Name = "Overwrite", Callback = function()
				local n = profDD:Get()
				if not n then Window:Notify({ Text = "No config selected." }); return end
				if Window:SaveProfile(n) then Window:Notify({ Text = "Overwritten: " .. n })
				else Window:Notify({ Text = "Could not write file." }) end
			end },
			{ Name = "Delete", Style = "Danger", Callback = function(btn)
				local n = profDD:Get()
				if not n then Window:Notify({ Text = "No config selected." }); return end
				if armedName ~= n or os.clock() - armedAt > 3 then
					armedName, armedAt = n, os.clock()
					btn.Text = "Sure?"
					task.delay(3, function() if btn.Parent then btn.Text = "Delete" end end)
					return
				end
				armedName = nil
				btn.Text = "Delete"
				if Window:DeleteProfile(n) then
					profDD:Refresh(Window:GetProfiles())
					Window:Notify({ Text = "Deleted: " .. n })
				else
					Window:Notify({ Text = "Could not delete (executor missing delfile?)" })
				end
			end },
		} })
		local nameBox = cfgT:AddTextbox({ Name = "New Name", Placeholder = "e.g. Farm1" })
		cfgT:AddButtonRow({ Buttons = { {
			Name = "Save as New Config", Style = "Accent",
			Callback = function()
				local n = Window:SaveProfile(nameBox:Get())
				if n then
					profDD:Refresh(Window:GetProfiles(), n)
					meta.selected = n
					writeMeta()
					nameBox:Set("")
					Window:Notify({ Text = "Saved: " .. n })
				else
					Window:Notify({ Text = "Invalid name or could not write file." })
				end
			end,
		} } })
		cfgT:AddToggle({
			Name = "Autoload on Start", NoSave = true, Default = meta.autoload == true,
			Callback = function(v)
				meta.autoload = (v == true)
				if not writeMeta() then
					Window:Notify({ Text = "Could not write file, Autoload may not be saved." })
				elseif v and not meta.selected then
					Window:Notify({ Text = "Autoload ON - select a config to load next time." })
				else
					Window:Notify({ Text = "Autoload: " .. (v and "ON" or "OFF") })
				end
			end,
		})
		return tab
	end
	function Window:BuildSettings(tab) return buildSettings(tab) end
	function Window:CreateSettingsTab(name) return buildSettings(Window:CreateTab(name or "Settings")) end

	function Window:SetAccent(c) setColor(c) end
	function Window:SetTransparency(v) alpha = math.clamp(tonumber(v) or 0, 0, 0.95); applyAlpha() end
	function Window:IsAlive() return gui.Parent ~= nil end
	function Window:Toggle() setOpen(not open) end
	function Window:Destroy() gui:Destroy() end

	task.spawn(function()
		local okA, img = pcall(Players.GetUserThumbnailAsync, Players, plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		if okA and img then footAv.Image = img end
	end)

	setOpen(true)

	return Window
end

local Library = { WhitelistedUsers = {}, Native = NeoHub }

local _isfolder = isfolder or function() return true end
local _makefolder = makefolder or function() end
local _writefile = writefile or function() warn("File saving not supported on this executor.") end
local _readfile = readfile or function() return "{}" end
local _listfiles = listfiles or function() return {} end
local _delfile = delfile or function() warn("File deletion not supported.") end

local function SafeCopyToClipboard(text)
	text = tostring(text or "")
	if setclipboard then setclipboard(text)
	elseif toclipboard then toclipboard(text)
	else warn("Clipboard copying is not supported on your current executor.") end
end

local Themes = {
	Red = { Accent = Color3.fromRGB(235, 50, 75), Secondary = Color3.fromRGB(110, 12, 28) },
	Blue = { Accent = Color3.fromRGB(60, 130, 255), Secondary = Color3.fromRGB(10, 30, 90) },
	Default = { Accent = T.Accent, Secondary = Color3.fromRGB(0, 70, 150) },
}
Library.Themes = Themes

local BaseTheme = Themes.Default
local AccentColor, SecondaryColor = BaseTheme.Accent, BaseTheme.Secondary
local MenuTransparency = 0
local ActiveWindow

local function IsAutoloadFile(filepath)
	if type(filepath) ~= "string" then return false end
	return filepath:lower():sub(-13) == "autoload.json"
end

local function ConvertInfo(i)
	if type(i) ~= "table" or i.Description == nil then return nil end
	local t = tostring(i.Description)
	if i.Example ~= nil and i.Example ~= "" then t = t .. "\n\nExample: " .. tostring(i.Example) end
	return t
end

local function MakeStub()
	local s
	s = setmetatable({}, { __index = function() return function() return s end end })
	return s
end

function Library:Notify(o)
	o = o or {}
	if not ActiveWindow then return end
	ActiveWindow.Native:Notify({
		Title = o.Title or "Notification",
		Text = o.Description or "Information updated.",
		Time = o.Duration or 3,
	})
end

Library.SaveManager = { Folder = "MarvenRizSave", BaseFolder = "MarvenRizSave", Window = nil }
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
	if folder and folder ~= "" then self.Folder = folder end
	local built = ""
	for segment in self.Folder:gmatch("[^/\\]+") do
		built = (built == "") and segment or (built .. "/" .. segment)
		if not _isfolder(built) then _makefolder(built) end
	end
end

function SaveManager:SetMap(mapOption, baseFolder)
	if baseFolder and baseFolder ~= "" then self.BaseFolder = baseFolder end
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
	Library:Notify({ Title = "Config Saved", Description = "Saved [" .. name .. "] successfully.", Duration = 3 })
	return true
end

local function ApplyConfigData(window, data, tag)
	for k, v in pairs(data) do
		local el = window.ConfigElements[k]
		if el and el.Set then
			local ok, err = pcall(function() el.Set(v) end)
			if not ok then warn("[" .. tag .. "] Skipped key '" .. tostring(k) .. "': " .. tostring(err)) end
		end
	end
end

function SaveManager:Load(name)
	if not self.Window or name == nil or name == "" then return false end
	local path = self.Folder .. "/" .. name .. ".json"
	local ok, data = pcall(function() return HttpService:JSONDecode(_readfile(path)) end)
	if ok and type(data) == "table" then
		ApplyConfigData(self.Window, data, "SaveManager:Load")
		Library:Notify({ Title = "Config Loaded", Description = "Loaded [" .. name .. "] successfully.", Duration = 3 })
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
	return { Enabled = false, Path = nil }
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

function SaveManager:GetAutoloadPath() return self:GetAutoloadData().Path end
function SaveManager:IsAutoloadEnabled() return self:GetAutoloadData().Enabled == true end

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
		Library:Notify({ Title = "Autoload", Description = "Configuration loaded automatically.", Duration = 3 })
		return true
	end
	return false
end

local function ThemeFile() return SaveManager.BaseFolder .. "/theme.json" end

local themeToken = 0
local function SaveThemeFile()
	themeToken = themeToken + 1
	local token = themeToken
	task.delay(0.6, function()
		if token ~= themeToken then return end
		pcall(function()
			local base = SaveManager.BaseFolder
			if not _isfolder(base) then _makefolder(base) end
			_writefile(ThemeFile(), HttpService:JSONEncode({
				Accent = AccentColor:ToHex(),
				Secondary = SecondaryColor:ToHex(),
				Transparency = MenuTransparency,
			}))
		end)
	end)
end

local function LoadSavedTheme()
	local ok, raw = pcall(function() return _readfile(ThemeFile()) end)
	if not ok or type(raw) ~= "string" or raw == "" then return end
	local okD, data = pcall(function() return HttpService:JSONDecode(raw) end)
	if not okD or type(data) ~= "table" then return end
	local okA, a = pcall(Color3.fromHex, tostring(data.Accent))
	local okS, sec = pcall(Color3.fromHex, tostring(data.Secondary))
	if okA then AccentColor = a end
	if okS then SecondaryColor = sec end
	if type(data.Transparency) == "number" then MenuTransparency = math.clamp(data.Transparency, 0, 0.95) end
	return true
end

function Library:SetTheme(accent, secondary)
	if typeof(accent) == "Color3" then AccentColor = accent end
	if typeof(secondary) == "Color3" then SecondaryColor = secondary end
	if ActiveWindow then ActiveWindow.Native:SetAccent(AccentColor) end
	SaveThemeFile()
end
Library._ApplyTheme = function(a, b) Library:SetTheme(a, b) end

function Library:SetThemeUI(a, b)
	local els = SaveManager.Window and SaveManager.Window.ConfigElements
	if els and els["Accent Color"] and els["Secondary Color"] then
		els["Accent Color"].Set(a:ToHex())
		els["Secondary Color"].Set(b:ToHex())
	else
		Library:SetTheme(a, b)
	end
end

function Library:ResetTheme() Library:SetThemeUI(BaseTheme.Accent, BaseTheme.Secondary) end

function Library:RandomTheme()
	local h = math.random()
	local dir = (math.random() > 0.5) and 1 or -1
	local a = Color3.fromHSV(h, 0.7 + math.random() * 0.3, 0.9 + math.random() * 0.1)
	local b = Color3.fromHSV((h + 0.08 * dir) % 1, 0.9, 0.3)
	return a, b
end

local function BuildElements(Window, sub, prefix)
	local Elements = {}
	local CE = Window.ConfigElements
	local function flag(name) return prefix .. ":" .. tostring(name) end

	function Elements:AddButton(name, callback, infoData)
		sub:AddButton({ Name = name, Info = ConvertInfo(infoData), Callback = function()
			if callback then callback() end
		end })
	end

	function Elements:AddCopyButton(name, copyText, infoData)
		sub:AddButton({ Name = name, Info = ConvertInfo(infoData), Callback = function()
			SafeCopyToClipboard(copyText)
			Library:Notify({ Title = "Copied", Description = "Copied to Clipboard!", Duration = 1.5 })
		end })
	end

	function Elements:AddParagraph(title, content, infoData)
		local p = sub:AddInfo({ Title = title, Text = content or "" })
		local titleLbl = p.Frame and p.Frame:FindFirstChildWhichIsA("TextLabel")
		if titleLbl == p.Body then titleLbl = nil end
		local H = {}
		function H.SetTitle(_self, t)
			if t == nil and _self ~= nil and type(_self) ~= "table" then t = _self end
			if titleLbl then titleLbl.Text = t or "" end
		end
		function H.SetContent(_self, c)
			if c == nil and _self ~= nil and type(_self) ~= "table" then c = _self end
			p:Set(c or "")
		end
		return H
	end

	function Elements:AddToggle(name, default, callback, infoData)
		local disabled, c = false, nil
		c = sub:AddToggle({
			Name = name, Default = default == true, Flag = flag(name), Info = ConvertInfo(infoData),
			Callback = function(v)
				if disabled and v then
					if c then c:Set(false, true) end
					return
				end
				if callback then callback(v) end
			end,
		})
		local api = {
			Set = function(v)
				if disabled and v then return end
				c:Set(v and true or false)
			end,
			Get = function() return c:Get() end,
			SetDisabled = function(v)
				disabled = v and true or false
				if disabled and c:Get() then c:Set(false) end
			end,
		}
		CE[name] = api
		return api
	end

	function Elements:AddSlider(name, min, max, default, callback, infoData)
		min, max = min or 0, max or 100
		local c = sub:AddSlider({
			Name = name, Min = min, Max = max, Default = default or min, Increment = 1,
			Flag = flag(name), Info = ConvertInfo(infoData), Callback = callback,
		})
		local api = { Set = function(v) c:Set(v) end, Get = function() return c:Get() end }
		CE[name] = api
		return api
	end

	function Elements:AddDropdown(name, options, isMulti, default, callback, infoData, noSave)
		options = options or {}
		local def = default
		if isMulti then
			def = type(default) == "table" and default or {}
		elseif def == nil then
			def = options[1]
		end
		local c = sub:AddDropdown({
			Name = name, Options = options, Multi = isMulti and true or false, Default = def,
			Flag = flag(name), Info = ConvertInfo(infoData), Callback = callback, NoSave = noSave,
		})
		local function refresh(_self, newOptions, preserve)
			newOptions = newOptions or options
			if preserve == nil then preserve = true end
			options = newOptions
			local cur = c:Get()
			if isMulti then
				local kept = {}
				if preserve and type(cur) == "table" then
					for _, v in ipairs(cur) do if table.find(newOptions, v) then kept[#kept + 1] = v end end
				end
				c:Refresh(newOptions, kept)
			else
				local sel = (preserve and cur ~= nil and table.find(newOptions, cur)) and cur or newOptions[1]
				c:Refresh(newOptions, sel)
			end
			if callback then callback(c:Get()) end
		end
		local H = {
			Refresh = refresh, RefreshOptions = refresh, SetOptions = refresh,
			Set = function(v) c:Set(v) end,
			Get = function() return c:Get() end,
			Load = function(newOptions, sel) options = newOptions; c:Refresh(newOptions, sel) end,
		}
		if not noSave then CE[name] = { Set = H.Set, Get = H.Get } end
		return H
	end

	function Elements:AddList(config) return sub:AddList(config) end

	function Elements:AddTextbox(name, placeholder, default, callback, infoData)
		local c = sub:AddTextbox({
			Name = name, Placeholder = placeholder or "Type here...",
			Default = default ~= nil and tostring(default) or "", Info = ConvertInfo(infoData),
			Callback = function(text) if callback then callback(text) end end,
		})
		if callback then task.spawn(callback, c.Get()) end
		local api = {
			Set = function(v)
				v = tostring(v == nil and "" or v)
				c:Set(v)
				if callback then callback(v) end
			end,
			Get = function() return c.Get() end,
		}
		CE[name] = api
		return api
	end

	function Elements:AddColorPicker(name, defaultColor, callback, infoData)
		local color = Color3.new(1, 1, 1)
		if typeof(defaultColor) == "Color3" then
			color = defaultColor
		elseif type(defaultColor) == "string" then
			local ok, col = pcall(Color3.fromHex, defaultColor)
			if ok then color = col end
		end
		local c = sub:AddColorPicker({
			Name = name, Default = color, Info = ConvertInfo(infoData),
			Callback = function(col)
				color = col
				if callback then callback(col) end
			end,
		})
		if callback then task.spawn(callback, color) end
		local api = {
			Set = function(hex)
				local ok, col = pcall(Color3.fromHex, tostring(hex))
				if not ok then return end
				color = col
				c:Set(col, true)
				if callback then callback(col) end
			end,
			Get = function() return color:ToHex() end,
		}
		CE[name] = api
		return api
	end

	function Elements:AddConfigManager(folderName)
		folderName = folderName or "MarvenRizSave"
		if not _isfolder(folderName) then _makefolder(folderName) end
		local selected
		local function pathOf(n) return folderName .. "/" .. n .. ".json" end
		local function listConfigs()
			local list = {}
			for _, fp in ipairs(_listfiles(folderName)) do
				local raw = fp:match("([^/\\]+)%.json$")
				if raw and not IsAutoloadFile(fp) and raw:lower() ~= "theme" then table.insert(list, raw) end
			end
			table.sort(list)
			return list
		end
		local function readAuto()
			local ok, raw = pcall(function() return _readfile(folderName .. "/autoload.json") end)
			if ok and raw and raw ~= "" then
				local okD, d = pcall(function() return HttpService:JSONDecode(raw) end)
				if okD and type(d) == "table" then return d end
			end
			return { Enabled = false, Path = nil }
		end
		local function writeAuto(d)
			local ok, enc = pcall(function() return HttpService:JSONEncode(d) end)
			if ok then _writefile(folderName .. "/autoload.json", enc) end
		end
		local function payload()
			local p = {}
			for k, el in pairs(CE) do if el.Get then p[k] = el.Get() end end
			return HttpService:JSONEncode(p)
		end

		local nameBox = sub:AddTextbox({ Name = "Config Name", Placeholder = "e.g. Farm1" })
		local initial = listConfigs()
		selected = initial[1]
		local dd
		dd = sub:AddDropdown({
			Name = "Saved Configs", Options = initial, Default = selected, NoSave = true,
			Callback = function(v) selected = v end,
		})
		local function relist(keep)
			local l = listConfigs()
			selected = (keep and table.find(l, keep)) and keep or l[1]
			dd:Refresh(l, selected)
		end

		local pendingDelete
		sub:AddButtonRow({ Buttons = {
			{ Name = "Save New", Style = "Accent", Callback = function()
				local n = (nameBox.Get() or ""):gsub("[^%w_%-%s]", ""):gsub("^%s+", ""):gsub("%s+$", "")
				if n == "" then
					Library:Notify({ Title = "Config", Description = "Enter a config name first." })
					return
				end
				local base = n .. "_" .. tostring(math.floor(tick()))
				_writefile(pathOf(base), payload())
				relist(base)
				Library:Notify({ Title = "Saved Successfully", Description = "Config [" .. n .. "] secured." })
			end },
			{ Name = "Overwrite", Callback = function()
				if not selected then return end
				_writefile(pathOf(selected), payload())
				Library:Notify({ Title = "Config Saved", Description = "Overwrote [" .. selected .. "]." })
			end },
			{ Name = "Load", Callback = function()
				if not selected then return end
				local ok, data = pcall(function() return HttpService:JSONDecode(_readfile(pathOf(selected))) end)
				if ok and type(data) == "table" then
					ApplyConfigData(Window, data, "ConfigManager")
					Library:Notify({ Title = "Config Loaded", Description = "Loaded [" .. selected .. "] successfully." })
				end
			end },
			{ Name = "Delete", Style = "Danger", Callback = function()
				if not selected then return end
				if pendingDelete ~= selected then
					pendingDelete = selected
					local mine = selected
					Library:Notify({ Title = "Delete", Description = "Press Delete again to confirm [" .. mine .. "]." })
					task.delay(4, function() if pendingDelete == mine then pendingDelete = nil end end)
					return
				end
				pendingDelete = nil
				local target = pathOf(selected)
				pcall(function() _delfile(target) end)
				local auto = readAuto()
				if auto.Path == target then
					auto.Path, auto.Enabled = nil, false
					writeAuto(auto)
				end
				relist()
				Library:Notify({ Title = "Deletions Complete", Description = "Selected save erased from system." })
			end },
		} })

		local autoT
		local auto0 = readAuto()
		autoT = sub:AddToggle({
			Name = "Autoload selected config", NoSave = true, Default = auto0.Enabled == true and auto0.Path ~= nil,
			Callback = function(v)
				local d = readAuto()
				if v then
					if not selected then
						Library:Notify({ Title = "Autoload", Description = "Select a config first." })
						if autoT then autoT:Set(false, true) end
						return
					end
					d.Path, d.Enabled = pathOf(selected), true
				else
					d.Enabled = false
				end
				writeAuto(d)
			end,
		})
	end

	local function BuildInfo(config)
		if config.Desc then return { Title = config.Title, Description = config.Desc, Example = config.Example } end
		return nil
	end
	function Elements:Button(config) config = config or {}; return self:AddButton(config.Title, config.Callback, BuildInfo(config)) end
	function Elements:CopyButton(config) config = config or {}; return self:AddCopyButton(config.Title, config.Text or config.Content, BuildInfo(config)) end
	function Elements:Paragraph(config) config = config or {}; return self:AddParagraph(config.Title, config.Content, BuildInfo(config)) end
	function Elements:Toggle(config) config = config or {}; return self:AddToggle(config.Title, config.Value, config.Callback, BuildInfo(config)) end
	function Elements:Slider(config) config = config or {}; return self:AddSlider(config.Title, config.Min, config.Max, config.Value, config.Callback, BuildInfo(config)) end
	function Elements:Dropdown(config) config = config or {}; return self:AddDropdown(config.Title, config.Options, config.Multi, config.Value, config.Callback, BuildInfo(config)) end
	function Elements:Textbox(config) config = config or {}; return self:AddTextbox(config.Title, config.Placeholder, config.Value, config.Callback, BuildInfo(config)) end
	function Elements:ColorPicker(config) config = config or {}; return self:AddColorPicker(config.Title, config.Value, config.Callback, BuildInfo(config)) end
	function Elements:ConfigManager(config) config = config or {}; return self:AddConfigManager(config.Folder) end

	return Elements
end

function SaveManager:BuildConfigTab(tab, folderName)
	if folderName then self:SetFolder(folderName) end
	if not tab or not tab.Native then
		warn("SaveManager:BuildConfigTab expects a Tab object returned by Window:CreateTab(...)")
		return
	end
	if tab.Locked then return end
	local win = self.Window
	if not win then return end
	win.Native:BuildSettings(tab.Native)
	return tab
end

local function ResolveIcon(v)
	if type(v) == "number" then return "rbxassetid://" .. v end
	if type(v) == "string" and v ~= "" then return v end
	return nil
end

function Library:CreateWindow(options)
	options = type(options) == "table" and options or {}
	local title = options.Title or "MarvenRiz Ui Lib"
	local mapOpt = options.Map or options.MapId
	if mapOpt ~= nil then SaveManager:SetMap(mapOpt, options.SaveFolder) end

	local theme = options.Theme and Themes[options.Theme]
	if theme then BaseTheme = theme; AccentColor, SecondaryColor = theme.Accent, theme.Secondary end
	if options.AccentColor ~= nil then
		if typeof(options.AccentColor) == "Color3" then
			AccentColor = options.AccentColor
		elseif type(options.AccentColor) == "string" then
			local ok, c = pcall(Color3.fromHex, options.AccentColor)
			if ok then AccentColor = c end
		end
	end
	local loaded = LoadSavedTheme()

	local nw = NeoHub:CreateWindow({
		Title = title,
		Icon = ResolveIcon(options.Logo) or ResolveIcon(options.SphereImage),
		Key = options.Key,
		Map = ResolveMapKey(mapOpt),
		ConfigName = options.ConfigName,
	})
	if theme or options.AccentColor ~= nil or loaded then nw:SetAccent(AccentColor) end
	if MenuTransparency > 0 then nw:SetTransparency(MenuTransparency) end

	local Window = setmetatable({
		CurrentTab = nil, Tabs = {}, Title = title, ConfigElements = {},
		CurrentTransparency = MenuTransparency, MapId = mapOpt, Native = nw,
	}, { __index = nw })

	function Window:SetTransparency(val)
		val = math.clamp(tonumber(val) or 0, 0, 0.95)
		MenuTransparency = val
		Window.CurrentTransparency = val
		nw:SetTransparency(val)
		SaveThemeFile()
	end

	function Window:SetMap(mapOption)
		Window.MapId = mapOption
		SaveManager:SetMap(mapOption)
	end

	local function isWhitelisted()
		local player = Players.LocalPlayer
		if not player then return false end
		for _, allowed in ipairs(Library.WhitelistedUsers) do
			if player.Name == allowed or player.DisplayName == allowed then return true end
		end
		return false
	end

	function Window:CreateTab(tabName, isDefault, isLocked)
		local locked = isLocked and not isWhitelisted()
		local nt = nw:CreateTab((isLocked and "🔒 " or "") .. tostring(tabName))
		local TabConfig = { Name = tabName, Pages = {}, Native = nt, Locked = locked }
		table.insert(Window.Tabs, TabConfig)
		if locked then
			nt:AddInfo({ Title = "🔒 Premium", Text = "This tab is only available to whitelisted users." })
		elseif isDefault then
			nt:Select()
			Window.CurrentTab = TabConfig
		elseif not Window.CurrentTab then
			Window.CurrentTab = TabConfig
		end

		function TabConfig:CreatePage(pageName)
			local PageObj = { Name = pageName }
			table.insert(TabConfig.Pages, PageObj)
			if locked then
				function PageObj:CreateSection() return MakeStub() end
				return PageObj
			end
			local sub = nt:CreateSubTab(tostring(pageName))
			local colL, colR
			function PageObj:CreateSection(sectionName, side)
				if not colL then colL, colR = sub:CreateColumns({ Ratio = 0.5 }) end
				local target
				if side == "Left" or side == "left" then
					target = colL
				elseif side == "Right" or side == "right" then
					target = colR
				else
					target = PageObj.Left and colL or colR
					PageObj.Left = not PageObj.Left
				end
				local grp = target:CreateGroup(sectionName ~= "" and tostring(sectionName) or nil)
				return BuildElements(Window, grp, tostring(tabName) .. ">" .. tostring(pageName) .. ">" .. tostring(sectionName))
			end
			return PageObj
		end
		return TabConfig
	end

	SaveManager.Window = Window
	ActiveWindow = Window
	return Window
end

return Library
