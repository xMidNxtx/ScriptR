local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")

local Loader = {}
Loader.__index = Loader

local C = {
	Bg = Color3.fromRGB(22, 18, 40),
	Bg2 = Color3.fromRGB(12, 10, 26),
	Accent = Color3.fromRGB(139, 92, 246),
	Accent2 = Color3.fromRGB(183, 156, 255),
	Light = Color3.fromRGB(212, 195, 255),
	Text = Color3.fromRGB(240, 236, 255),
	Mut = Color3.fromRGB(150, 144, 175),
	Dim = Color3.fromRGB(110, 104, 135),
	Bad = Color3.fromRGB(255, 120, 140),
}

local SAND = {
	Color3.fromRGB(226, 228, 170),
	Color3.fromRGB(210, 212, 152),
	Color3.fromRGB(236, 237, 186),
	Color3.fromRGB(196, 198, 138),
	Color3.fromRGB(219, 221, 160),
}

local W, H, PAD = 360, 388, 28
local CX, CY, RX, RY = 60, 74, 60, 17
local SEGS = 24

local function new(class, props, children)
	local o = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			o[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = o
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function tween(o, t, props, style, dir, rep, rev)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out, rep or 0, rev or false), props)
	tw:Play()
	return tw
end

local function round(r)
	return new("UICorner", { CornerRadius = r or UDim.new(1, 0) })
end

local function label(props)
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextColor3 = C.Text,
		TextSize = 12,
		ZIndex = 2,
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return new("TextLabel", base)
end

local function guiParent()
	local ok, h = pcall(function()
		return gethui and gethui()
	end)
	if ok and h then
		return h
	end
	local core
	ok = pcall(function()
		core = game:GetService("CoreGui")
		local probe = Instance.new("Folder")
		probe.Parent = core
		probe:Destroy()
	end)
	if ok and core then
		return core
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function sessionEnv()
	local ok, g = pcall(function()
		return getgenv and getgenv()
	end)
	if ok and type(g) == "table" then
		return g
	end
	return shared or _G
end

local function guiRoots()
	local roots = {}
	local ok, h = pcall(function()
		return gethui and gethui()
	end)
	if ok and h then
		table.insert(roots, h)
	end
	ok, h = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and h then
		table.insert(roots, h)
	end
	local lp = Players.LocalPlayer
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if pg then
		table.insert(roots, pg)
	end
	return roots
end

local function cleanupSession()
	local env = sessionEnv()
	local old = env.EndHub
	env.EndHub = {}
	if type(old) == "table" then
		for _, key in ipairs({ "Hub", "Loader" }) do
			local o = old[key]
			if type(o) == "table" and type(o.Destroy) == "function" then
				pcall(o.Destroy, o)
			end
		end
	end
	for _, root in ipairs(guiRoots()) do
		pcall(function()
			for _, name in ipairs({ "EndHub", "EndHubLoader" }) do
				local g = root:FindFirstChild(name)
				while g do
					g:Destroy()
					g = root:FindFirstChild(name)
				end
			end
		end)
	end
	return env.EndHub
end

local function reducedMotion()
	local ok, v = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and v == true
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function b64decode(s)
	local map = {}
	for i = 1, 64 do
		map[B64:byte(i)] = i - 1
	end
	s = s:gsub("[^%w%+/=]", "")
	local out = {}
	for i = 1, #s, 4 do
		local a, b, c, d = map[s:byte(i)], map[s:byte(i + 1)], map[s:byte(i + 2)], map[s:byte(i + 3)]
		if not a or not b then
			break
		end
		local v = a * 262144 + b * 4096 + (c or 0) * 64 + (d or 0)
		local b1, b2, b3 = v // 65536, (v // 256) % 256, v % 256
		if not c then
			out[#out + 1] = string.char(b1)
		elseif not d then
			out[#out + 1] = string.char(b1, b2)
		else
			out[#out + 1] = string.char(b1, b2, b3)
		end
	end
	return table.concat(out)
end

local function resolveLogo(opts)
	local logo = opts.Logo
	if type(logo) == "string" and logo:match("^rbxasset") then
		return logo
	end
	local customAsset = getcustomasset or getsynasset
	if not (writefile and customAsset) then
		return nil
	end
	local ok, asset = pcall(function()
		local bytes
		if opts.LogoBase64 then
			bytes = b64decode(opts.LogoBase64)
		elseif type(logo) == "string" and logo:match("^https?://") then
			bytes = game:HttpGet(logo)
		end
		if not bytes or #bytes < 8 or bytes:sub(2, 4) ~= "PNG" then
			return nil
		end
		local path = "endhub_logo.png"
		writefile(path, bytes)
		return customAsset(path)
	end)
	return ok and asset or nil
end

local function mosaic(parent)
	local holder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = parent })
	local rng = Random.new(7)
	for y = 0, 7 do
		for x = 0, 7 do
			local c = SAND[rng:NextInteger(1, #SAND)]
			if x == 7 or y == 7 then
				c = c:Lerp(Color3.new(0, 0, 0), 0.22)
			elseif x == 0 or y == 0 then
				c = c:Lerp(Color3.new(1, 1, 1), 0.12)
			end
			new("Frame", {
				BorderSizePixel = 0,
				BackgroundColor3 = c,
				Position = UDim2.fromScale(x / 8, y / 8),
				Size = UDim2.new(1 / 8, 1, 1 / 8, 1),
				Parent = holder,
			})
		end
	end
	return holder
end

local function checkMark(parent)
	local m = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3, Parent = parent })
	local sc = new("UIScale", { Scale = 0, Parent = m })
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(5.6, 8.6),
		Size = UDim2.fromOffset(2, 5),
		Rotation = -45,
		BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
		Parent = m,
	}, { round(UDim.new(0, 1)) })
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(9.1, 7.1),
		Size = UDim2.fromOffset(2, 8.5),
		Rotation = 40,
		BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
		Parent = m,
	}, { round(UDim.new(0, 1)) })
	return sc
end

function Loader.new(opts)
	opts = opts or {}
	local session = cleanupSession()
	local self = setmetatable({}, Loader)
	session.Loader = self
	self.Reduce = opts.ReducedMotion or reducedMotion()
	self.Lite = opts.Lite == true
	self.Tips = opts.Tips or {
		"Tip: press RightShift to hide the hub",
		"Auto Farm picks up again after a rejoin",
		"Settings save per account",
		"Pin your favourite tabs from the sidebar",
	}
	self.Value, self.Target, self.Lit, self.Shown = 1, 1, 0, 0
	self.Conns = {}
	self.Alive = true

	local gui = new("ScreenGui", {
		Name = "EndHubLoader",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 9999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	self.Gui = gui

	self.Dim = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 3, 14),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	})

	local holder = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	self.ViewScale = new("UIScale", { Parent = holder })
	local openHolder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = holder })
	self.OpenScale = new("UIScale", { Scale = 0.92, Parent = openHolder })

	self.Shadow = new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 18),
		Size = UDim2.new(1, 90, 1, 90),
		BackgroundTransparency = 1,
		Image = "rbxassetid://6014261993",
		ImageColor3 = Color3.fromRGB(8, 2, 16),
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(49, 49, 450, 450),
		Parent = openHolder,
	})

	local card = new("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = openHolder,
	}, { round(UDim.new(0, 24)) })
	self.Card = card
	new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = card,
	}, {
		round(UDim.new(0, 24)),
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.Bg, C.Bg2) }),
	})

	self.Border = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 5,
		Parent = openHolder,
	}, { round(UDim.new(0, 24)) })
	self.Stroke = new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 1, Thickness = 1, Parent = self.Border })

	self.Fx = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1, Parent = card })

	local stage = new("Frame", {
		Position = UDim2.new(0.5, -60, 0, 22),
		Size = UDim2.fromOffset(120, 124),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = card,
	})
	self.Stage = stage

	self.Glow = {}
	for i, s in ipairs({ { 156, 0.95 }, { 120, 0.92 }, { 88, 0.88 }, { 60, 0.84 } }) do
		self.Glow[i] = {
			Base = s[2],
			Frame = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(CX, 58),
				Size = UDim2.fromOffset(s[1], s[1]),
				BackgroundColor3 = C.Accent,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 1,
				Parent = stage,
			}, { round() }),
		}
	end

	self.Dots = {}
	for i = 1, 30 do
		local a = (i - 1) / 30 * math.pi * 2
		self.Dots[i] = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(CX + math.cos(a) * RX, CY + math.sin(a) * RY),
			Size = UDim2.fromOffset(2, 2),
			BackgroundColor3 = C.Accent2,
			BorderSizePixel = 0,
			ZIndex = math.sin(a) > 0 and 5 or 2,
			Parent = stage,
		})
	end

	local cubeW = new("Frame", {
		Position = UDim2.fromOffset(24, 22),
		Size = UDim2.fromOffset(72, 72),
		BackgroundTransparency = 1,
		ZIndex = 4,
		Parent = stage,
	})
	self.CubeW = cubeW
	self.CubeScale = new("UIScale", { Parent = cubeW })
	local logo = resolveLogo(opts)
	if logo then
		new("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = logo,
			ResampleMode = Enum.ResamplerMode.Pixelated,
			ZIndex = 4,
			Parent = cubeW,
		})
	else
		mosaic(cubeW).ZIndex = 4
		cubeW.Size = UDim2.fromOffset(56, 56)
		cubeW.Position = UDim2.fromOffset(32, 30)
	end
	self.CubePos = cubeW.Position

	self.Orbs = {}
	for i = 1, 3 do
		self.Orbs[i] = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.Accent2,
			BorderSizePixel = 0,
			Parent = stage,
		}, { round(UDim.new(0, 1)) })
	end

	self.Wave = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(CX, 58),
		Size = UDim2.fromOffset(20, 20),
		BackgroundTransparency = 1,
		ZIndex = 6,
		Parent = stage,
	}, { round() })
	self.WaveStroke = new("UIStroke", { Color = Color3.fromRGB(201, 180, 255), Thickness = 2, Transparency = 1, Parent = self.Wave })

	label({
		Position = UDim2.fromOffset(0, 150),
		Size = UDim2.new(1, 0, 0, 18),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		Text = opts.Title or "End Hub",
		Parent = card,
	})
	label({
		Position = UDim2.fromOffset(0, 170),
		Size = UDim2.new(1, 0, 0, 14),
		TextColor3 = C.Mut,
		Text = opts.Subtitle or "",
		Parent = card,
	})

	self.Pct = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 219),
		Size = UDim2.new(1, 0, 0, 46),
		Font = Enum.Font.GothamBold,
		TextSize = 44,
		RichText = true,
		Text = "",
		Parent = card,
	})
	self.PctScale = new("UIScale", { Parent = self.Pct })

	local segRow = new("Frame", {
		Position = UDim2.fromOffset(PAD, 252),
		Size = UDim2.new(1, -PAD * 2, 0, 8),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = card,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 3),
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	self.Segs = {}
	for i = 1, SEGS do
		local seg = new("Frame", {
			LayoutOrder = i,
			Size = UDim2.new(1 / SEGS, -3 * (SEGS - 1) / SEGS, 0, 8),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.93,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = segRow,
		}, { round(UDim.new(0, 2)) })
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.Light, C.Accent), Enabled = false, Parent = seg })
		self.Segs[i] = seg
	end
	local shineClip = new("Frame", {
		Position = segRow.Position,
		Size = segRow.Size,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 3,
		Parent = card,
	})
	local shine = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = shineClip,
	})
	self.Shine = new("UIGradient", {
		Rotation = 15,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 1),
			NumberSequenceKeypoint.new(0.5, 0.7),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Offset = Vector2.new(-1, 0),
		Parent = shine,
	})

	local names = opts.Steps or { "Key", "Game", "Interface" }
	self.Steps = {}
	for i, name in ipairs(names) do
		local t = #names > 1 and (i - 1) / (#names - 1) or 0.5
		local item = new("Frame", {
			AnchorPoint = Vector2.new(t, 0),
			Position = UDim2.new(t, PAD - PAD * 2 * t, 0, 276),
			Size = UDim2.fromOffset(0, 16),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 2,
			Parent = card,
		}, {
			new("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 7),
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		local dot = new("Frame", {
			LayoutOrder = 1,
			Size = UDim2.fromOffset(15, 15),
			BackgroundColor3 = C.Accent,
			BackgroundTransparency = 1,
			ZIndex = 2,
			Parent = item,
		}, { round() })
		local stroke = new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.82, Thickness = 1.5, Parent = dot })
		local spin = new("UIGradient", {
			Enabled = false,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.7, 0),
				NumberSequenceKeypoint.new(0.72, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = stroke,
		})
		local txt = label({
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 16),
			AutomaticSize = Enum.AutomaticSize.X,
			Font = Enum.Font.GothamMedium,
			TextColor3 = C.Dim,
			Text = name,
			Parent = item,
		})
		self.Steps[i] = { Dot = dot, Stroke = stroke, Spin = spin, Text = txt, Check = checkMark(dot), State = "idle" }
	end

	self.Status = label({
		Position = UDim2.fromOffset(PAD, 304),
		Size = UDim2.new(1, -PAD * 2, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Mut,
		Text = "Starting…",
		Parent = card,
	})
	label({
		Position = UDim2.fromOffset(PAD, 304),
		Size = UDim2.new(1, -PAD * 2, 0, 16),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = C.Mut,
		Text = opts.Version or "",
		Parent = card,
	})
	new("Frame", {
		Position = UDim2.fromOffset(PAD, 334),
		Size = UDim2.new(1, -PAD * 2, 0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = card,
	})
	self.Tip = label({
		Position = UDim2.fromOffset(PAD, 347),
		Size = UDim2.new(1, -PAD * 2, 0, 16),
		TextColor3 = C.Mut,
		TextTransparency = 0.15,
		Text = self.Tips[1] or "",
		Parent = card,
	})

	gui.Parent = guiParent()
	self:_bind()
	self:_render()

	tween(self.Dim, 0.4, { BackgroundTransparency = 0.45 })
	tween(card, 0.34, { GroupTransparency = 0 })
	tween(self.Stroke, 0.34, { Transparency = 0.9 })
	tween(self.Shadow, 0.34, { ImageTransparency = 0.45 })
	tween(self.OpenScale, 0.34, { Scale = 1 })
	if not self.Reduce then
		self.Float = tween(cubeW, 1.2, { Position = self.CubePos - UDim2.fromOffset(0, 6) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		tween(self.Shine, 1.6, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1)
	end
	return self
end

function Loader:_bind()
	local cam = workspace.CurrentCamera
	local function fit()
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		self.ViewScale.Scale = math.clamp(math.min(vp.Y / (H + 80), vp.X / (W + 40)), 0.55, 1)
	end
	fit()
	if cam then
		table.insert(self.Conns, cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit))
	end

	local clock, nextPx, nextTip, tipI = 0, 0, 1.3, 1
	table.insert(self.Conns, RunService.RenderStepped:Connect(function(dt)
		clock += dt
		if self.Creep then
			self.Target += (self.Creep - self.Target) * math.min(1, dt * 1.1)
		end
		self.Value += (self.Target - self.Value) * math.min(1, dt * 7)
		if math.abs(self.Target - self.Value) < 0.05 then
			self.Value = self.Target
		end
		self:_render()

		local a = clock / 0.9
		for i, o in ipairs(self.Orbs) do
			local t = a + (i - 1) * 2.094
			local sn = math.sin(t)
			local sz = 3 + 2.5 * (sn + 1) / 2
			o.Size = UDim2.fromOffset(sz, sz)
			o.Position = UDim2.fromOffset(CX + math.cos(t) * RX, CY + sn * RY)
			o.ZIndex = sn > 0 and 5 or 3
			o.BackgroundTransparency = 0.45 * (1 - (sn + 1) / 2)
		end
		if not self.Lite then
			local ph = clock * 6
			for i, d in ipairs(self.Dots) do
				d.BackgroundTransparency = 0.45 + 0.45 * (0.5 + 0.5 * math.sin(i * 1.6 - ph))
			end
		end
		for _, s in ipairs(self.Steps) do
			if s.State == "active" then
				s.Spin.Rotation = (clock * 520) % 360
			end
		end

		if not self.Reduce and not self.Lite and clock > nextPx then
			nextPx = clock + 0.14
			self:_particle()
		end
		if clock > nextTip and #self.Tips > 1 and not self.Finishing then
			nextTip = clock + 1.3
			tipI = tipI % #self.Tips + 1
			local tip = self.Tip
			tween(tip, 0.22, { TextTransparency = 1, Position = UDim2.fromOffset(PAD, 352) }).Completed:Once(function()
				if not self.Alive then
					return
				end
				tip.Text = self.Tips[tipI]
				tip.Position = UDim2.fromOffset(PAD, 343)
				tween(tip, 0.25, { TextTransparency = 0.15, Position = UDim2.fromOffset(PAD, 347) })
			end)
		end
	end))
end

function Loader:_render()
	local v = self.Value
	local shown = math.clamp(math.floor(v + 0.5), 1, 100)
	if shown ~= self.Shown then
		self.Shown = shown
		self.Pct.Text = string.format('%d<font size="20" color="#B79CFF">%%</font>', shown)
	end
	local p = v / 100
	for _, g in ipairs(self.Glow) do
		g.Frame.BackgroundTransparency = 1 - (1 - g.Base) * (0.3 + 0.7 * p)
	end
	local want = math.floor(p * SEGS + 1e-6)
	while self.Lit < want do
		self.Lit += 1
		local seg = self.Segs[self.Lit]
		seg.BackgroundTransparency = 0
		seg.UIGradient.Enabled = true
		if self.Reduce then
			seg.Size = UDim2.new(seg.Size.X, UDim.new(0, 8))
		else
			seg.Size = UDim2.new(seg.Size.X, UDim.new(0, 2))
			tween(seg, 0.34, { Size = UDim2.new(seg.Size.X, UDim.new(0, 8)) }, Enum.EasingStyle.Back)
		end
	end
end

function Loader:_particle()
	local rng = Random.new()
	local sz = rng:NextNumber(2, 5)
	local x = rng:NextNumber(20, W - 20)
	local p = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, H + 4),
		Size = UDim2.fromOffset(sz, sz),
		BackgroundColor3 = C.Accent2,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ZIndex = 1,
		Parent = self.Fx,
	}, { round(UDim.new(0, 1)) })
	local tw = tween(p, rng:NextNumber(1.8, 3), {
		Position = UDim2.fromOffset(x + rng:NextNumber(-15, 15), H - rng:NextNumber(140, 300)),
		BackgroundTransparency = 1,
		Rotation = rng:NextNumber(-180, 180),
	}, Enum.EasingStyle.Quad)
	tw.Completed:Once(function()
		p:Destroy()
	end)
end

function Loader:_pop()
	if self.Reduce then
		return
	end
	self.PctScale.Scale = 1.22
	self.Pct.TextColor3 = Color3.fromRGB(217, 204, 255)
	tween(self.PctScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(self.Pct, 0.4, { TextColor3 = C.Text })
end

function Loader:SetStep(i, state)
	local s = self.Steps[i]
	if not s or s.State == state then
		return
	end
	s.State = state
	if state == "active" then
		s.Spin.Enabled = true
		s.Stroke.Color = C.Accent2
		s.Stroke.Transparency = 0
		tween(s.Text, 0.25, { TextColor3 = C.Text })
	elseif state == "done" then
		s.Spin.Enabled = false
		s.Stroke.Color = C.Accent
		tween(s.Dot, 0.25, { BackgroundTransparency = 0 })
		tween(s.Text, 0.25, { TextColor3 = Color3.fromRGB(201, 180, 255) })
		tween(s.Check, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		self:_pop()
	elseif state == "failed" then
		s.Spin.Enabled = false
		s.Stroke.Color = C.Bad
		s.Stroke.Transparency = 0
		tween(s.Text, 0.25, { TextColor3 = C.Bad })
	end
end

function Loader:SetStatus(text, color)
	self.Status.Text = text
	self.Status.TextColor3 = color or C.Mut
end

function Loader:Set(pct, status)
	self.Creep = nil
	self.Target = math.clamp(pct, 1, 100)
	if status then
		self:SetStatus(status)
	end
end

function Loader:WaitFor(pct)
	while self.Alive and self.Value < pct - 0.5 do
		task.wait()
	end
end

function Loader:Run(steps)
	local from = 1
	for i, step in ipairs(steps) do
		local to = step.To or math.floor(i / #steps * 100)
		self:SetStep(i, "active")
		self:SetStatus(step.Status or ("Loading " .. (step.Name or "") .. "…"))
		self.Creep = from + (to - from) * 0.85
		local started = os.clock()
		local ok, err = true, nil
		if step.Task then
			ok, err = pcall(step.Task, function(text)
				self:SetStatus(text)
			end)
		end
		local left = (step.Min or 0.6) - (os.clock() - started)
		if left > 0 and self.Alive then
			task.wait(left)
		end
		if not self.Alive then
			return false, "cancelled"
		end
		if not ok then
			self.Creep = nil
			self.Target = self.Value
			self:SetStep(i, "failed")
			self:SetStatus(tostring(err), C.Bad)
			task.wait(step.FailDelay or 2.5)
			self:Close()
			return false, err
		end
		self:Set(to)
		self:WaitFor(to)
		if not self.Alive then
			return false, "cancelled"
		end
		self:SetStep(i, "done")
		from = to
		task.wait(0.12)
	end
	self:Set(100, "Ready")
	self:WaitFor(100)
	if not self.Alive then
		return false, "cancelled"
	end
	self:Finish()
	if self.Finished then
		return true
	end
	return false, "cancelled"
end

function Loader:Finish()
	if self.Finishing then
		return
	end
	self.Finishing = true
	for i, s in ipairs(self.Steps) do
		if s.State ~= "done" then
			self:SetStep(i, "done")
		end
	end
	self.Creep = nil
	self.Target, self.Value = 100, 100
	self:SetStatus("Ready")
	tween(self.Stroke, 0.4, { Color = C.Accent2, Transparency = 0.4 })
	tween(self.Shadow, 0.4, { ImageColor3 = C.Accent, ImageTransparency = 0.6 })

	if not self.Reduce then
		if self.Float then
			self.Float:Cancel()
		end
		local cw = self.CubeW
		cw.Position = self.CubePos
		tween(cw, 0.7, { Rotation = -360 }, Enum.EasingStyle.Quint)
		tween(self.CubeScale, 0.25, { Scale = 1.12 }, Enum.EasingStyle.Quad).Completed:Once(function()
			tween(self.CubeScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
		tween(cw, 0.25, { Position = self.CubePos - UDim2.fromOffset(0, 26) }, Enum.EasingStyle.Quad).Completed:Once(function()
			tween(cw, 0.45, { Position = self.CubePos }, Enum.EasingStyle.Bounce)
		end)

		self.Wave.Size = UDim2.fromOffset(20, 20)
		self.WaveStroke.Transparency = 0.05
		tween(self.Wave, 0.7, { Size = UDim2.fromOffset(180, 180) })
		tween(self.WaveStroke, 0.7, { Transparency = 1 })

		local rng = Random.new()
		for _ = 1, 22 do
			local ang = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(70, 160)
			local sz = rng:NextNumber(3, 7)
			local b = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(CX, 58),
				Size = UDim2.fromOffset(sz, sz),
				BackgroundColor3 = rng:NextNumber() < 0.3 and SAND[1] or C.Accent2,
				BorderSizePixel = 0,
				ZIndex = 7,
				Parent = self.Stage,
			}, { round(UDim.new(0, 1)) })
			tween(b, rng:NextNumber(0.6, 1), {
				Position = UDim2.fromOffset(CX + math.cos(ang) * d, 58 + math.sin(ang) * d),
				BackgroundTransparency = 1,
				Rotation = rng:NextNumber(-360, 360),
			}).Completed:Once(function()
				b:Destroy()
			end)
		end
		task.wait(0.85)
	else
		task.wait(0.25)
	end
	self.Finished = self.Alive
	self:Close()
end

function Loader:Close()
	if not self.Alive then
		return
	end
	local t = 0.28
	tween(self.Card, t, { GroupTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	tween(self.OpenScale, t, { Scale = 0.94 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	tween(self.Stroke, t, { Transparency = 1 })
	tween(self.Shadow, t, { ImageTransparency = 1 })
	tween(self.Dim, t + 0.1, { BackgroundTransparency = 1 })
	task.wait(t + 0.1)
	self:Destroy()
end

function Loader:Destroy()
	self.Alive = false
	local env = sessionEnv()
	if type(env.EndHub) == "table" and env.EndHub.Loader == self then
		env.EndHub.Loader = nil
	end
	for _, c in ipairs(self.Conns) do
		c:Disconnect()
	end
	table.clear(self.Conns)
	if self.Gui then
		self.Gui:Destroy()
		self.Gui = nil
	end
end

return Loader
