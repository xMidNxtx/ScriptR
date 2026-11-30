local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")

local LP = Players.LocalPlayer

local T = {
	Bg = Color3.fromRGB(14, 10, 26),
	Bg2 = Color3.fromRGB(20, 15, 36),
	Bg3 = Color3.fromRGB(26, 20, 48),
	Sb = Color3.fromRGB(10, 7, 20),
	Field = Color3.fromRGB(13, 9, 24),
	Line = Color3.fromRGB(42, 32, 70),
	Line2 = Color3.fromRGB(58, 44, 95),
	Text = Color3.fromRGB(241, 238, 251),
	Muted = Color3.fromRGB(143, 135, 176),
	Faint = Color3.fromRGB(90, 81, 120),
	Accent = Color3.fromRGB(139, 92, 246),
	Accent2 = Color3.fromRGB(181, 114, 255),
	Good = Color3.fromRGB(58, 217, 154),
	Danger = Color3.fromRGB(255, 122, 92),
	Knob = Color3.fromRGB(182, 173, 218),
}

local FONT = Enum.Font.Gotham
local FONT_B = Enum.Font.GothamBold
local FONT_M = Enum.Font.GothamMedium

local QUICK = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SMOOTH = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

local function create(class, props)
	local o = Instance.new(class)
	if props then
		local children = props.Children
		local parent = props.Parent
		props.Children = nil
		props.Parent = nil
		for k, v in pairs(props) do
			o[k] = v
		end
		if children then
			for _, c in ipairs(children) do
				c.Parent = o
			end
		end
		if parent then
			o.Parent = parent
		end
	end
	return o
end

local function corner(parent, r)
	return create("UICorner", { CornerRadius = UDim.new(0, r or 10), Parent = parent })
end

local function stroke(parent, color, thick, trans)
	return create("UIStroke", {
		Color = color or T.Line,
		Thickness = thick or 1,
		Transparency = trans or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

local function pad(parent, t, r, b, l)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, t),
		PaddingRight = UDim.new(0, r),
		PaddingBottom = UDim.new(0, b),
		PaddingLeft = UDim.new(0, l),
		Parent = parent,
	})
end

local function list(parent, gap, dir, align)
	return create("UIListLayout", {
		Padding = UDim.new(0, gap or 0),
		FillDirection = dir or Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Parent = parent,
	})
end

local function grad(parent, c1, c2, rot)
	return create("UIGradient", {
		Color = ColorSequence.new(c1, c2),
		Rotation = rot or 90,
		Parent = parent,
	})
end

local function tween(o, info, props)
	local tw = TweenService:Create(o, info, props)
	tw:Play()
	return tw
end

local function host()
	local ok, h = pcall(function()
		return gethui and gethui()
	end)
	if ok and h then
		return h
	end
	local ok2 = pcall(function()
		return CoreGui.Name
	end)
	if ok2 then
		return CoreGui
	end
	return LP:WaitForChild("PlayerGui")
end

local Lib = {}
Lib.Theme = T

local function dragify(frame, handle)
	local dragging, startPos, startOff = false, nil, nil
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startPos = input.Position
			startOff = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startPos
			frame.Position = UDim2.new(startOff.X.Scale, startOff.X.Offset + d.X, startOff.Y.Scale, startOff.Y.Offset + d.Y)
		end
	end)
end

function Lib:Window(cfg)
	cfg = cfg or {}
	local self = {}
	self.conns = {}
	self.tabs = {}
	self.current = nil

	local gui = create("ScreenGui", {
		Name = "EndHub",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 999999,
		IgnoreGuiInset = true,
	})
	pcall(function()
		gui.Parent = host()
	end)
	self.Gui = gui

	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	if vp.X < 100 then vp = Vector2.new(1280, 720) end
	local W = math.min(cfg.Width or 720, math.floor(vp.X - 40))
	local H = math.min(cfg.Height or 470, math.floor(vp.Y - 40))
	local win = create("Frame", {
		Name = "Window",
		Size = UDim2.fromOffset(W, H),
		Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2),
		BackgroundColor3 = T.Bg2,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = gui,
	})
	corner(win, 18)
	stroke(win, T.Line2, 1)
	grad(win, T.Bg2, T.Bg, 160)
	create("UIScale", { Parent = win, Scale = 1 })

	local shadow = create("ImageLabel", {
		Name = "Glow",
		BackgroundTransparency = 1,
		Image = "rbxassetid://5028857084",
		ImageColor3 = T.Accent,
		ImageTransparency = 0.55,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(24, 24, 276, 276),
		Size = UDim2.new(1, 60, 1, 60),
		Position = UDim2.fromOffset(-30, -30),
		ZIndex = 0,
		Parent = win,
	})

	local HEAD_H, TABS_H = 52, 46
	local TOP = HEAD_H + TABS_H

	local header = create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, HEAD_H),
		BackgroundColor3 = T.Sb,
		BorderSizePixel = 0,
		Parent = win,
	})
	pad(header, 0, 12, 0, 12)
	list(header, 8, Enum.FillDirection.Horizontal)
	dragify(win, header)

	local function pill(order)
		local p = create("Frame", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 32), BackgroundColor3 = T.Bg3, BorderSizePixel = 0, LayoutOrder = order, Parent = header })
		corner(p, 9)
		stroke(p, T.Line2, 1)
		pad(p, 0, 11, 0, 10)
		create("UIListLayout", { Padding = UDim.new(0, 7), FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = p })
		return p
	end

	local idPill = pill(1)
	local okId, uid = pcall(function() return LP.UserId end)
	local av = create("ImageLabel", { BackgroundColor3 = T.Bg, Image = okId and ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(uid) .. "&w=48&h=48") or "", Size = UDim2.fromOffset(22, 22), BorderSizePixel = 0, Parent = idPill })
	corner(av, 7)
	create("TextLabel", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Text = LP.DisplayName or LP.Name, Font = FONT_M, TextSize = 13, TextColor3 = T.Text, Parent = idPill })

	local timePill = pill(2)
	local timeLbl = create("TextLabel", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Text = os.date("%H:%M"), Font = FONT_M, TextSize = 13, TextColor3 = T.Muted, Parent = timePill })
	task.spawn(function()
		while gui.Parent do
			pcall(function() timeLbl.Text = os.date("%H:%M") end)
			task.wait(20)
		end
	end)

	local titlePill = pill(3)
	local dot = create("Frame", { Size = UDim2.fromOffset(7, 7), BackgroundColor3 = T.Accent2, BorderSizePixel = 0, Parent = titlePill })
	corner(dot, 999)
	create("TextLabel", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Text = cfg.Title or "End Hub", Font = FONT_B, TextSize = 13, TextColor3 = T.Text, Parent = titlePill })

	local tabrow = create("Frame", {
		Name = "TabRow",
		Size = UDim2.new(1, 0, 0, TABS_H),
		Position = UDim2.fromOffset(0, HEAD_H),
		BackgroundColor3 = T.Sb,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Parent = win,
	})
	create("Frame", { Name = "Line", Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, TOP - 1), BackgroundColor3 = T.Line, BorderSizePixel = 0, Parent = win })
	pad(tabrow, 0, 12, 0, 14)

	local tabBar = create("ScrollingFrame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -58, 1, 0),
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		Parent = tabrow,
	})
	create("UIListLayout", { Padding = UDim.new(0, 4), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = tabBar })
	self.tabBar = tabBar

	local minBtn = create("TextButton", {
		Name = "Min",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(38, 32),
		BackgroundColor3 = T.Bg3,
		AutoButtonColor = false,
		Text = "▲",
		Font = FONT_B,
		TextSize = 13,
		TextColor3 = T.Text,
		BorderSizePixel = 0,
		Parent = tabrow,
	})
	corner(minBtn, 9)
	stroke(minBtn, T.Line2, 1)

	local body = create("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, -TOP - 32),
		Position = UDim2.fromOffset(0, TOP),
		Parent = win,
	})

	local status = create("Frame", {
		Name = "Status",
		Size = UDim2.new(1, 0, 0, 32),
		Position = UDim2.new(0, 0, 1, -32),
		BackgroundColor3 = T.Sb,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Parent = win,
	})
	create("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.Line, BorderSizePixel = 0, Parent = status })
	pad(status, 0, 14, 0, 14)
	create("TextLabel", { Name = "Txt", BackgroundTransparency = 1, Text = cfg.Status or "End Hub", Font = FONT, TextSize = 12, TextColor3 = T.Muted, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -120, 1, 0), Parent = status })
	local kb = create("TextLabel", { Name = "Key", BackgroundTransparency = 0, BackgroundColor3 = T.Bg3, Text = cfg.KeyText or "RIGHT SHIFT", Font = FONT_B, TextSize = 11, TextColor3 = Color3.fromRGB(207, 198, 234), Size = UDim2.fromOffset(110, 20), Position = UDim2.new(1, -110, 0.5, -10), Parent = status })
	corner(kb, 7)
	stroke(kb, T.Line2, 1)
	self.statusTxt = status.Txt

	local float = create("TextButton", {
		Name = "Float",
		Size = UDim2.fromOffset(46, 46),
		Position = UDim2.new(1, -66, 0.3, 0),
		BackgroundColor3 = T.Accent,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		Visible = false,
		Parent = gui,
	})
	corner(float, 23)
	grad(float, T.Accent, T.Accent2, 135)
	stroke(float, Color3.fromRGB(190, 160, 255), 1, 0.3)
	create("TextLabel", { BackgroundTransparency = 1, Text = "EH", Font = FONT_B, TextSize = 15, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), Parent = float })
	dragify(float, float)

	local open = true
	local function setOpen(v)
		open = v
		win.Visible = v
		float.Visible = not v
	end
	self.SetOpen = setOpen

	minBtn.MouseButton1Click:Connect(function() setOpen(false) end)
	float.MouseButton1Click:Connect(function() setOpen(true) end)

	function self:Toggle()
		setOpen(not open)
	end

	if cfg.Keybind then
		table.insert(self.conns, UserInputService.InputBegan:Connect(function(input, gp)
			if not gp and input.KeyCode == cfg.Keybind then
				self:Toggle()
			end
		end))
	end

	self.notifyHolder = create("Frame", {
		Name = "Toasts",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.fromOffset(300, 400),
		Parent = gui,
	})
	create("UIListLayout", { Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Parent = self.notifyHolder })

	self.body = body

	function self:select(tab)
		for _, t in ipairs(self.tabs) do
			local on = t == tab
			t.page.Visible = on
			tween(t.btn, QUICK, { BackgroundColor3 = on and T.Bg3 or T.Bg2, BackgroundTransparency = on and 0 or 1 })
			t.lbl.TextColor3 = on and T.Text or T.Muted
			t.stroke.Transparency = on and 0 or 1
		end
		self.current = tab
	end

	function self:Tab(tcfg)
		tcfg = tcfg or {}
		local tab = {}

		local btn = create("TextButton", {
			Name = "Tab",
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 34),
			BackgroundColor3 = T.Bg2,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
			LayoutOrder = #self.tabs + 1,
			Parent = tabBar,
		})
		corner(btn, 10)
		local tst = stroke(btn, T.Line2, 1, 1)
		pad(btn, 0, 13, 0, 13)
		create("UIListLayout", { Padding = UDim.new(0, 8), FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = btn })
		if tcfg.Icon then
			create("ImageLabel", { BackgroundTransparency = 1, Image = tcfg.Icon, ImageColor3 = T.Text, Size = UDim2.fromOffset(17, 17), Parent = btn })
		end
		local lbl = create("TextLabel", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Text = tcfg.Name or "Tab", Font = FONT_M, TextSize = 13, TextColor3 = T.Muted, Parent = btn })

		local page = create("ScrollingFrame", {
			Name = "Page",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 5,
			ScrollBarImageColor3 = T.Line2,
			Visible = false,
			Parent = body,
		})
		pad(page, 18, 22, 22, 22)
		list(page, 14, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Center)

		tab.btn = btn
		tab.lbl = lbl
		tab.stroke = tst
		tab.page = page
		tab.win = self

		btn.MouseButton1Click:Connect(function() self:select(tab) end)

		function tab:Header(text, desc)
			local f = create("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = #page:GetChildren(), Parent = page })
			list(f, 2)
			create("TextLabel", { BackgroundTransparency = 1, Text = text, Font = FONT_B, TextSize = 19, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 24), Parent = f })
			if desc then
				create("TextLabel", { BackgroundTransparency = 1, Text = desc, Font = FONT, TextSize = 13, TextColor3 = T.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), Parent = f })
			end
			return f
		end

		function tab:Hero(hcfg)
			hcfg = hcfg or {}
			local h = create("Frame", { BackgroundColor3 = T.Bg, AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(1, 0, 0, hcfg.Height or 150), ClipsDescendants = true, BorderSizePixel = 0, LayoutOrder = #page:GetChildren(), Parent = page })
			corner(h, 16)
			stroke(h, T.Line2, 1)
			if hcfg.Image then
				create("ImageLabel", { BackgroundTransparency = 1, Image = hcfg.Image, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1), Parent = h })
			else
				grad(h, T.Accent, T.Bg, 135)
			end
			local shade = create("Frame", { BackgroundColor3 = T.Bg, BackgroundTransparency = 0.25, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Parent = h })
			grad(shade, Color3.new(1, 1, 1), Color3.new(1, 1, 1), 90).Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(1, 0.1) })
			local cap = create("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, -40, 0, 0), Position = UDim2.fromOffset(20, 0), AnchorPoint = Vector2.new(0, 1), Parent = h })
			cap.Position = UDim2.new(0, 20, 1, -16)
			list(cap, 1)
			create("TextLabel", { BackgroundTransparency = 1, Text = hcfg.Title or "", Font = FONT_B, TextSize = 22, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 26), Parent = cap })
			if hcfg.Sub then
				create("TextLabel", { BackgroundTransparency = 1, Text = hcfg.Sub, Font = FONT, TextSize = 13, TextColor3 = Color3.fromRGB(207, 198, 234), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 16), Parent = cap })
			end
			if hcfg.Badge then
				local bd = create("TextLabel", { BackgroundColor3 = T.Bg, BackgroundTransparency = 0.25, Text = hcfg.Badge, Font = FONT_B, TextSize = 11, TextColor3 = Color3.fromRGB(231, 221, 255), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, Parent = h })
				pad(bd, 0, 11, 0, 11)
				corner(bd, 999)
				stroke(bd, T.Line2, 1)
			end
			return h
		end

		function tab:Section(scfg)
			scfg = scfg or {}
			local sec = {}
			local card = create("Frame", { Name = "Section", BackgroundColor3 = T.Bg2, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = #page:GetChildren(), Parent = page })
			corner(card, 15)
			stroke(card, T.Line, 1)
			grad(card, T.Bg3, T.Bg2, 180)
			list(card)

			local head = create("TextButton", { Name = "Head", BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, 48), Parent = card })
			pad(head, 0, 14, 0, 16)
			create("UIListLayout", { Padding = UDim.new(0, 10), FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = head })
			if scfg.Icon then
				create("ImageLabel", { BackgroundTransparency = 1, Image = scfg.Icon, ImageColor3 = T.Accent2, Size = UDim2.fromOffset(20, 20), Parent = head })
			end
			create("TextLabel", { BackgroundTransparency = 1, Text = scfg.Title or "Section", Font = FONT_B, TextSize = 14, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -74, 1, 0), Parent = head })
			local tri = create("TextLabel", { BackgroundColor3 = Color3.fromRGB(20, 18, 28), Text = "▼", Font = FONT_B, TextSize = 11, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(28, 28), Parent = head })
			corner(tri, 9)
			stroke(tri, T.Line2, 1)

			local inner = create("Frame", { Name = "Body", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), Parent = card })
			pad(inner, 0, 16, 12, 16)
			list(inner)

			local opened = scfg.Open ~= false
			local function apply()
				inner.Visible = opened
				inner.AutomaticSize = opened and Enum.AutomaticSize.Y or Enum.AutomaticSize.None
				inner.Size = opened and UDim2.new(1, 0, 0, 0) or UDim2.new(1, 0, 0, 0)
				tween(tri, QUICK, { Rotation = opened and 0 or -90 })
			end
			apply()
			head.MouseButton1Click:Connect(function()
				opened = not opened
				apply()
			end)

			local function row(h)
				local r = create("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h or 40), Parent = inner })
				if #inner:GetChildren() > 3 then
					create("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.Line, BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = r })
				end
				return r
			end

			local function meta(r, name, desc)
				local m = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -60, 1, 0), Parent = r })
				create("TextLabel", { BackgroundTransparency = 1, Text = name, Font = FONT_M, TextSize = 13, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, desc and 16 or 36), Position = UDim2.fromOffset(0, desc and 4 or 0), Parent = m })
				if desc then
					create("TextLabel", { BackgroundTransparency = 1, Text = desc, Font = FONT, TextSize = 11, TextColor3 = T.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 21), Parent = m })
				end
				return m
			end

			function sec:Toggle(o)
				o = o or {}
				local r = row(o.Desc and 48 or 42)
				meta(r, o.Name or "Toggle", o.Desc)
				local track = create("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(44, 24), BackgroundColor3 = T.Bg3, AutoButtonColor = false, Text = "", BorderSizePixel = 0, Parent = r })
				corner(track, 999)
				local ts = stroke(track, T.Line2, 1)
				grad(track, T.Good, Color3.fromRGB(42, 200, 120), 0)
				track.UIGradient.Enabled = false
				local knob = create("Frame", { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = T.Knob, BorderSizePixel = 0, Parent = track })
				corner(knob, 999)
				local state = o.Default == true
				local function paint(anim)
					local info = anim and QUICK or TweenInfo.new(0)
					track.UIGradient.Enabled = state
					ts.Transparency = state and 1 or 0
					tween(track, info, { BackgroundColor3 = state and T.Good or T.Bg3 })
					tween(knob, info, { Position = UDim2.fromOffset(state and 23 or 3, 3), BackgroundColor3 = state and Color3.new(1, 1, 1) or T.Knob })
				end
				paint(false)
				track.MouseButton1Click:Connect(function()
					state = not state
					paint(true)
					if o.Callback then pcall(o.Callback, state) end
				end)
				return { Set = function(_, v) state = v and true or false paint(true) end, Get = function() return state end }
			end

			function sec:Slider(o)
				o = o or {}
				local lo, hi = o.Min or 0, o.Max or 100
				local dec = o.Decimals or 0
				local val = math.clamp(o.Default or lo, lo, hi)
				local r = row(o.Desc and 56 or 50)
				local top2 = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Parent = r })
				create("TextLabel", { BackgroundTransparency = 1, Text = o.Name or "Slider", Font = FONT_M, TextSize = 13, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -60, 1, 0), Parent = top2 })
				local valLbl = create("TextLabel", { BackgroundTransparency = 1, Text = "", Font = FONT_B, TextSize = 13, TextColor3 = T.Accent2, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0, 60, 1, 0), Position = UDim2.new(1, -60, 0, 0), Parent = top2 })
				local track = create("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = T.Bg3, Size = UDim2.new(1, 0, 0, 8), Position = UDim2.fromOffset(0, o.Desc and 34 or 26), BorderSizePixel = 0, Parent = r })
				corner(track, 999)
				local fill = create("Frame", { BackgroundColor3 = T.Accent, Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = track })
				corner(fill, 999)
				grad(fill, T.Accent, T.Accent2, 0)
				local knob = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = track })
				corner(knob, 999)
				stroke(knob, T.Accent, 3, 0.6)
				local function fmt(v)
					if dec > 0 then return string.format("%." .. dec .. "f", v) end
					return tostring(math.floor(v + 0.5))
				end
				local function render(fire)
					local p = (val - lo) / (hi - lo)
					fill.Size = UDim2.fromScale(p, 1)
					knob.Position = UDim2.fromScale(p, 0.5)
					valLbl.Text = fmt(val) .. (o.Suffix or "")
					if fire and o.Callback then pcall(o.Callback, dec > 0 and tonumber(string.format("%." .. dec .. "f", val)) or math.floor(val + 0.5)) end
				end
				render(false)
				local sliding = false
				local function setFromX(x)
					local p = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
					local raw = lo + p * (hi - lo)
					if o.Step then raw = math.floor(raw / o.Step + 0.5) * o.Step end
					val = math.clamp(raw, lo, hi)
					render(true)
				end
				track.InputBegan:Connect(function(i)
					if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
						sliding = true
						setFromX(i.Position.X)
					end
				end)
				UserInputService.InputChanged:Connect(function(i)
					if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
						setFromX(i.Position.X)
					end
				end)
				UserInputService.InputEnded:Connect(function(i)
					if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then sliding = false end
				end)
				return { Set = function(_, v) val = math.clamp(v, lo, hi) render(true) end, Get = function() return val end }
			end

			function sec:Stepper(o)
				o = o or {}
				local lo, hi, step = o.Min or 0, o.Max or 100, o.Step or 1
				local dec = o.Decimals or (step < 1 and 1 or 0)
				local val = math.clamp(o.Default or lo, lo, hi)
				local r = row(o.Desc and 48 or 42)
				meta(r, o.Name or "Stepper", o.Desc)
				local box = create("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(104, 30), BackgroundColor3 = T.Field, BorderSizePixel = 0, Parent = r })
				corner(box, 9)
				stroke(box, T.Line2, 1)
				create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = box })
				local function fmt(v) return dec > 0 and string.format("%." .. dec .. "f", v) or tostring(math.floor(v + 0.5)) end
				local minus = create("TextButton", { Size = UDim2.fromOffset(32, 30), BackgroundTransparency = 1, Text = "−", Font = FONT_B, TextSize = 17, TextColor3 = T.Muted, Parent = box })
				local show = create("TextLabel", { Size = UDim2.fromOffset(40, 30), BackgroundTransparency = 1, Text = fmt(val), Font = FONT_M, TextSize = 13, TextColor3 = T.Text, Parent = box })
				local plus = create("TextButton", { Size = UDim2.fromOffset(32, 30), BackgroundTransparency = 1, Text = "+", Font = FONT_B, TextSize = 16, TextColor3 = T.Muted, Parent = box })
				local function change(d)
					val = math.clamp(val + d * step, lo, hi)
					show.Text = fmt(val)
					if o.Callback then pcall(o.Callback, val) end
				end
				minus.MouseButton1Click:Connect(function() change(-1) end)
				plus.MouseButton1Click:Connect(function() change(1) end)
				return { Set = function(_, v) val = math.clamp(v, lo, hi) show.Text = fmt(val) end, Get = function() return val end }
			end

			function sec:Dropdown(o)
				o = o or {}
				local opts = o.Options or {}
				local val = o.Default or opts[1]
				local r = row(o.Desc and 48 or 42)
				meta(r, o.Name or "Dropdown", o.Desc)
				local btn = create("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(150, 32), BackgroundColor3 = T.Field, AutoButtonColor = false, Text = "", BorderSizePixel = 0, ZIndex = 2, Parent = r })
				corner(btn, 10)
				stroke(btn, T.Line2, 1)
				pad(btn, 0, 10, 0, 11)
				local cur = create("TextLabel", { BackgroundTransparency = 1, Text = tostring(val), Font = FONT_M, TextSize = 13, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -16, 1, 0), Parent = btn })
				local arrow = create("TextLabel", { BackgroundTransparency = 1, Text = "▾", Font = FONT_B, TextSize = 13, TextColor3 = T.Muted, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(14, 14), Parent = btn })
				local menu = create("Frame", { BackgroundColor3 = T.Bg3, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0.5, 18), Size = UDim2.fromOffset(160, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Visible = false, ZIndex = 50, Parent = r })
				corner(menu, 11)
				stroke(menu, T.Line2, 1)
				pad(menu, 5, 5, 5, 5)
				list(menu, 2)
				local function close() menu.Visible = false tween(arrow, QUICK, { Rotation = 0 }) end
				for _, opt in ipairs(opts) do
					local it = create("TextButton", { BackgroundColor3 = T.Bg3, BackgroundTransparency = opt == val and 0 or 1, AutoButtonColor = false, Text = "  " .. tostring(opt), Font = FONT_M, TextSize = 13, TextColor3 = opt == val and T.Text or T.Muted, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 32), ZIndex = 51, Parent = menu })
					corner(it, 8)
					it.MouseButton1Click:Connect(function()
						val = opt
						cur.Text = tostring(opt)
						for _, c in ipairs(menu:GetChildren()) do
							if c:IsA("TextButton") then c.BackgroundTransparency = 1 c.TextColor3 = T.Muted end
						end
						it.BackgroundTransparency = 0
						it.TextColor3 = T.Text
						close()
						if o.Callback then pcall(o.Callback, opt) end
					end)
				end
				btn.MouseButton1Click:Connect(function()
					menu.Visible = not menu.Visible
					tween(arrow, QUICK, { Rotation = menu.Visible and 180 or 0 })
				end)
				return { Set = function(_, v) val = v cur.Text = tostring(v) end, Get = function() return val end }
			end

			function sec:Button(o)
				o = o or {}
				local r = row(44)
				local style = o.Style or "normal"
				local b = create("TextButton", { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = style == "primary" and T.Accent or T.Bg3, BackgroundTransparency = style == "ghost" and 1 or 0, AutoButtonColor = false, Text = o.Name or "Button", Font = FONT_B, TextSize = 13, TextColor3 = style == "danger" and T.Danger or T.Text, BorderSizePixel = 0, Parent = r })
				corner(b, 10)
				if style == "primary" then grad(b, T.Accent, T.Accent2, 135) else stroke(b, style == "danger" and T.Danger or T.Line2, 1, style == "danger" and 0.5 or 0) end
				b.MouseButton1Click:Connect(function() if o.Callback then pcall(o.Callback) end end)
				b.MouseEnter:Connect(function() tween(b, QUICK, { BackgroundTransparency = style == "ghost" and 0.85 or 0 }) end)
				b.MouseLeave:Connect(function() tween(b, QUICK, { BackgroundTransparency = style == "ghost" and 1 or 0 }) end)
				return b
			end

			function sec:Keybind(o)
				o = o or {}
				local key = o.Default
				local r = row(o.Desc and 48 or 42)
				meta(r, o.Name or "Keybind", o.Desc)
				local b = create("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(96, 30), BackgroundColor3 = T.Bg3, AutoButtonColor = false, Text = key and key.Name or "None", Font = FONT_M, TextSize = 12, TextColor3 = Color3.fromRGB(207, 198, 234), BorderSizePixel = 0, Parent = r })
				corner(b, 9)
				stroke(b, T.Line2, 1)
				local listening = false
				b.MouseButton1Click:Connect(function()
					listening = true
					b.Text = "..."
				end)
				table.insert(self.win.conns, UserInputService.InputBegan:Connect(function(input, gp)
					if listening and input.UserInputType == Enum.UserInputType.Keyboard then
						listening = false
						key = input.KeyCode
						b.Text = key.Name
						if o.Callback then pcall(o.Callback, key) end
					elseif not gp and key and input.KeyCode == key and o.OnPress then
						pcall(o.OnPress)
					end
				end))
				return { Set = function(_, k) key = k b.Text = k and k.Name or "None" end, Get = function() return key end }
			end

			function sec:Input(o)
				o = o or {}
				local r = row(o.Desc and 48 or 42)
				meta(r, o.Name or "Input", o.Desc)
				local holder = create("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(150, 32), BackgroundColor3 = T.Field, BorderSizePixel = 0, Parent = r })
				corner(holder, 10)
				stroke(holder, T.Line2, 1)
				local tb = create("TextBox", { BackgroundTransparency = 1, Text = o.Default or "", PlaceholderText = o.Placeholder or "", PlaceholderColor3 = T.Faint, Font = FONT, TextSize = 13, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(11, 0), Parent = holder })
				tb.FocusLost:Connect(function() if o.Callback then pcall(o.Callback, tb.Text) end end)
				return { Set = function(_, v) tb.Text = v end, Get = function() return tb.Text end }
			end

			function sec:Label(text)
				local r = row(0)
				r.AutomaticSize = Enum.AutomaticSize.Y
				r.Size = UDim2.new(1, 0, 0, 0)
				local l = create("TextLabel", { BackgroundTransparency = 1, Text = text or "", Font = FONT, TextSize = 13, TextColor3 = T.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), Parent = r })
				return { Set = function(_, v) l.Text = v end, Instance = l }
			end

			function sec:Paragraph(o)
				o = o or {}
				local r = row(0)
				r.AutomaticSize = Enum.AutomaticSize.Y
				r.Size = UDim2.new(1, 0, 0, 0)
				local f = create("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), Parent = r })
				list(f, 3)
				if o.Title then
					create("TextLabel", { BackgroundTransparency = 1, Text = o.Title, Font = FONT_B, TextSize = 13, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 16), Parent = f })
				end
				local body2 = create("TextLabel", { BackgroundTransparency = 1, Text = o.Body or "", Font = FONT, TextSize = 12, TextColor3 = T.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), Parent = f })
				return { Set = function(_, v) body2.Text = v end }
			end

			sec.win = self.win
			return sec
		end

		table.insert(self.tabs, tab)
		if #self.tabs == 1 then
			self:select(tab)
		end
		return tab
	end

	function self:Notify(ncfg)
		ncfg = ncfg or {}
		local card = create("Frame", { BackgroundColor3 = T.Bg2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Parent = self.notifyHolder })
		corner(card, 13)
		stroke(card, T.Line2, 1)
		create("Frame", { BackgroundColor3 = T.Accent, Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0, Parent = card })
		local inner = create("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), Parent = card })
		pad(inner, 11, 13, 11, 14)
		list(inner, 2)
		create("TextLabel", { BackgroundTransparency = 1, Text = ncfg.Title or "End Hub", Font = FONT_B, TextSize = 13, TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 16), Parent = inner })
		if ncfg.Desc then
			create("TextLabel", { BackgroundTransparency = 1, Text = ncfg.Desc, Font = FONT, TextSize = 12, TextColor3 = T.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), Parent = inner })
		end
		card.BackgroundTransparency = 1
		for _, d in ipairs(card:GetDescendants()) do
			if d:IsA("TextLabel") then d.TextTransparency = 1 end
		end
		tween(card, QUICK, { BackgroundTransparency = 0 })
		task.delay(ncfg.Duration or 3, function()
			tween(card, QUICK, { BackgroundTransparency = 1 })
			for _, d in ipairs(card:GetDescendants()) do
				if d:IsA("TextLabel") then tween(d, QUICK, { TextTransparency = 1 }) end
			end
			task.wait(0.25)
			card:Destroy()
		end)
	end

	function self:SetStatus(text)
		pcall(function() self.statusTxt.Text = text end)
	end

	function self:Unload()
		for _, c in ipairs(self.conns) do
			pcall(function() c:Disconnect() end)
		end
		pcall(function() gui:Destroy() end)
	end

	return self
end

return Lib
