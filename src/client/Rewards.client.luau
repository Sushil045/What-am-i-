-- Coin counter at the top of the screen, and the "Claim!" tile with the 7-day daily reward window.
-- The server owns the numbers (player attributes Coins, DailyDay, DailyReady); this only shows them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Daily = require(Shared:WaitForChild("Daily"))
local HudBar = require(script.Parent:WaitForChild("HudBar"))

local player = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 200, 60)
local okMotion, reducedMotion = pcall(function()
	return GuiService.ReducedMotionEnabled
end)
reducedMotion = okMotion and reducedMotion

local function make(class, props)
	local i = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			i[k] = v
		end
	end
	i.Parent = props.Parent
	return i
end
local function corner(parent, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 10), Parent = parent })
end

-- ---------- coin counter ----------
local top = make("ScreenGui", { Name = "Coins", ResetOnSpawn = false, DisplayOrder = 4, Parent = player:WaitForChild("PlayerGui") })
local counters = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(0, 48),
	AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Parent = top,
})
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 22), Parent = counters })
-- A night-blue pill with a big icon hanging off its left end and an outlined number.
local function counter(order, image)
	local holder = make("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(0, 48), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Parent = counters })
	local body = HudBar.art("pill")
	body.Size = UDim2.new(1, -14, 0, 42)
	body.Position = UDim2.fromOffset(14, 3)
	body.Parent = holder
	make("ImageLabel", { Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit, ZIndex = 2, Parent = holder })
	local text = make("TextLabel", {
		Position = UDim2.fromOffset(52, 4), Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
		Text = "…", TextSize = 26, Font = HudBar.TITLE, TextColor3 = Color3.new(1, 1, 1), ZIndex = 2, Parent = holder,
	})
	HudBar.outline(text, 2.5)
	make("UIPadding", { PaddingRight = UDim.new(0, 18), Parent = text })
	return holder, text
end
local _, winsText = counter(1, HudBar.TROPHY_IMAGE)
local pill, coinText = counter(2, HudBar.CASH_IMAGE)
local function showWins()
	winsText.Text = tostring(player:GetAttribute("Wins") or 0)
end
player:GetAttributeChangedSignal("Wins"):Connect(showWins)
showWins()
local pillScale = make("UIScale", { Parent = pill })

local shown = nil
local function showCoins()
	local coins = player:GetAttribute("Coins")
	if player:GetAttribute("CoinsError") then
		coinText.Text = "Coins unavailable"
		coinText.TextSize = 20
		return
	end
	if coins == nil then
		return
	end
	coinText.Text = string.format("%d", coins):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") -- 1,250
	if shown and coins > shown and not reducedMotion then
		pillScale.Scale = 1.2
		TweenService:Create(pillScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	shown = coins
end
player:GetAttributeChangedSignal("Coins"):Connect(showCoins)
player:GetAttributeChangedSignal("CoinsError"):Connect(showCoins)
showCoins()

-- ---------- daily reward window ----------
-- Motion follows a few game-UI rules: things arrive one after another (stagger), only the reward you can take
-- right now moves while idle (rays turn, coin bobs), and the claim has a wind-up (squash), a payoff (pop,
-- stamp) and follow-through (coins fly to your counter). Feedback tweens stay 0.1-0.35 s; Reduced Motion skips the extras.
local RunService = game:GetService("RunService")
local claimTile, setBadge = HudBar.tile(HudBar.ICONS.Gift, "Claim!", 2, HudBar.GREEN)

local sheet, showWindow = HudBar.window("DailyReward", "Daily Rewards", 680, 420)
local gui = sheet:FindFirstAncestorOfClass("ScreenGui")
local subtitle = make("TextLabel", {
	LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "",
	TextSize = 20, Font = HudBar.BODY_BOLD, TextColor3 = Color3.fromRGB(90, 42, 0), Parent = sheet,
})

-- Day cards: a coloured face on a darker lip, like the lobby buttons.
local LIP = 5
local row = make("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 126), BackgroundTransparency = 1, Parent = sheet })
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), Parent = row })

local days = {}
for d, coins in Daily.REWARDS do
	local big = d == #Daily.REWARDS -- day 7: wider, purple, a pile of coins
	local w, h = big and 100 or 74, 116
	local holder = make("Frame", { Size = UDim2.fromOffset(w, h + LIP), BackgroundTransparency = 1, Parent = row })
	local pop = make("UIScale", { Parent = holder })
	local color = big and Color3.fromRGB(255, 170, 30) or HudBar.PURPLE
	local hh, ss, vv = color:ToHSV()
	local lip = make("Frame", { Position = UDim2.fromOffset(0, LIP), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.fromHSV(hh, ss, vv * 0.5), Parent = holder })
	local face = make("Frame", { Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, ClipsDescendants = true, Parent = holder })
	for _, f in { lip, face } do
		corner(f, 14)
	end
	make("UIStroke", { Color = HudBar.INK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = lip })
	local edge = make("UIStroke", { Color = HudBar.INK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = face })
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(180, 180, 190)), Parent = face })
	local header = make("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Color3.fromHSV(hh, ss, vv * 0.7), BorderSizePixel = 0, Parent = face })
	HudBar.outline(make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = big and "DAY 7!" or ("DAY " .. d),
		TextSize = 18, Font = HudBar.TITLE, TextColor3 = Color3.new(1, 1, 1), Parent = header }), 1.5)

	-- Gold rays, shown only behind today's reward.
	local rays = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w / 2, 60), Size = UDim2.fromOffset(110, 110),
		BackgroundTransparency = 1, Visible = false, Parent = face })
	for i = 0, 5 do
		local beam = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 12),
			Rotation = i * 30, BackgroundColor3 = Color3.fromRGB(255, 225, 110), BorderSizePixel = 0, Parent = rays })
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1) }), Parent = beam })
	end
	local coin = HudBar.coin(big and 58 or 42, big and HudBar.PILE_IMAGE or nil)
	coin.AnchorPoint, coin.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(w / 2, 60)
	coin.Parent = face
	local amount = make("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 26),
		BackgroundTransparency = 1, Text = tostring(coins), TextSize = 24, Font = HudBar.TITLE, TextColor3 = GOLD, Parent = face })
	HudBar.outline(amount, 2)

	-- Claimed: darkened, with a green tick stamped on.
	local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Visible = false, ZIndex = 3, Parent = face })
	local stamp = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w / 2, 62), Size = UDim2.fromOffset(46, 46),
		BackgroundColor3 = Color3.fromRGB(70, 200, 90), Text = "✓", TextSize = 32, Font = HudBar.TITLE, TextColor3 = Color3.new(1, 1, 1),
		Visible = false, ZIndex = 4, Parent = holder })
	corner(stamp, 23)
	make("UIStroke", { Color = HudBar.INK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = stamp })
	local stampScale = make("UIScale", { Parent = stamp })
	days[d] = { holder = holder, pop = pop, face = face, edge = edge, rays = rays, coin = coin, w = w, shade = shade, stamp = stamp, stampScale = stampScale }
end

local claimHolder = make("Frame", { LayoutOrder = 4, Size = UDim2.fromOffset(300, 56 + LIP), BackgroundTransparency = 1, Parent = sheet })
local claimRays = HudBar.rays(claimHolder, UDim2.fromOffset(150, 30), 200)
local claimLip = make("Frame", { Position = UDim2.fromOffset(0, LIP), Size = UDim2.fromOffset(300, 56), BackgroundColor3 = Color3.fromRGB(35, 110, 50), Parent = claimHolder })
local claimBtn = make("TextButton", {
	Size = UDim2.fromOffset(300, 56), BackgroundColor3 = HudBar.GREEN, Text = "",
	TextSize = 28, Font = HudBar.TITLE, TextColor3 = Color3.new(1, 1, 1), Parent = claimHolder,
})
for _, f in { claimLip, claimBtn } do
	corner(f, 14)
	make("UIStroke", { Color = HudBar.INK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f })
end
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)), Parent = claimBtn })
HudBar.outline(claimBtn, 2)
local claimScale = make("UIScale", { Parent = claimHolder })
local today = 1
local function refresh()
	local day = player:GetAttribute("DailyDay") or 1
	local ready = player:GetAttribute("DailyReady") == true
	today = ready and day or 0
	setBadge(ready)
	for d, v in days do
		local claimed = d < day or (d == day and not ready)
		v.shade.Visible, v.stamp.Visible = claimed, claimed
		v.coin.ImageTransparency = claimed and 0.4 or 0
		v.rays.Visible = d == today
		v.edge.Thickness = d == today and 4 or 3
		v.face.BackgroundColor3 = d == today and HudBar.GREEN or d == #Daily.REWARDS and Color3.fromRGB(255, 170, 30) or HudBar.PURPLE
	end
	if ready then
		subtitle.Text = "Day " .. day .. " of 7 · come back every day for more!"
		claimBtn.Text = "CLAIM " .. Daily.REWARDS[day]
		claimBtn.AutoButtonColor, claimBtn.BackgroundColor3 = true, HudBar.GREEN
		claimRays.Visible = true
		claimLip.BackgroundColor3 = Color3.fromRGB(35, 110, 50)
	else
		subtitle.Text = "Claimed! Come back tomorrow for Day " .. (day % 7 + 1) .. "."
		claimBtn.Text = "SEE YOU TOMORROW"
		claimBtn.AutoButtonColor, claimBtn.BackgroundColor3 = false, HudBar.GREY
		claimRays.Visible = false
		claimLip.BackgroundColor3 = Color3.fromRGB(70, 70, 85)
	end
end
for _, a in { "DailyDay", "DailyReady" } do
	player:GetAttributeChangedSignal(a):Connect(refresh)
end
refresh()

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Idle: only today's card moves. Rays turn, the coin bobs, the Claim button breathes.
RunService.RenderStepped:Connect(function()
	if not gui.Enabled or reducedMotion then
		return
	end
	local t = os.clock()
	local v = days[today]
	if v then
		v.rays.Rotation = (t * 30) % 360
		v.coin.Position = UDim2.fromOffset(v.w / 2, 60 + math.sin(t * 3) * 3)
		claimScale.Scale = 1 + (math.sin(t * 4) + 1) * 0.025
	else
		claimScale.Scale = 1
	end
end)

local function show(on)
	showWindow(on)
	refresh()
	if on and not reducedMotion then -- the cards land one after another
		for d, v in days do
			v.pop.Scale = 0
			task.delay(0.08 + d * 0.04, function()
				tween(v.pop, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
			end)
		end
	end
	if on and UserInputService.GamepadEnabled and player:GetAttribute("DailyReady") then
		GuiService.SelectedObject = claimBtn
	end
end

-- Coins fly from the card to the counter at the top, one after another.
local function flyCoins(from: GuiObject, count: number)
	local inset = GuiService:GetGuiInset()
	local a = from.AbsolutePosition + from.AbsoluteSize / 2 + Vector2.new(0, inset.Y)
	local b = pill.AbsolutePosition + Vector2.new(26, 22) + inset
	for i = 1, count do
		local c = HudBar.coin(34)
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Position = UDim2.fromOffset(a.X, a.Y)
		c.ZIndex = 10
		c.Parent = gui
		local spread = Vector2.new(math.random(-60, 60), math.random(-50, 10))
		task.delay((i - 1) * 0.05, function()
			tween(c, 0.18, { Position = UDim2.fromOffset(a.X + spread.X, a.Y + spread.Y) }) -- burst out
			task.wait(0.18)
			tween(c, 0.4, { Position = UDim2.fromOffset(b.X, b.Y), Size = UDim2.fromOffset(22, 22) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.4)
			c:Destroy()
		end)
	end
end

local claiming = false
claimTile.Activated:Connect(function()
	show(true)
end)
claimBtn.Activated:Connect(function()
	local v = days[today]
	if not (v and player:GetAttribute("DailyReady")) or claiming then
		return
	end
	claiming = true
	if not reducedMotion then
		tween(v.pop, 0.12, { Scale = 0.88 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait() -- wind-up
	end
	Remotes.ClaimDaily:FireServer()
	-- Payoff once the server says it's paid (DailyReady turns false); give up after a few seconds.
	local start = os.clock()
	while player:GetAttribute("DailyReady") and os.clock() - start < 5 do
		task.wait(0.05)
	end
	if not player:GetAttribute("DailyReady") and not reducedMotion then
		v.pop.Scale = 1.25
		tween(v.pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		v.stampScale.Scale = 2.2
		tween(v.stampScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		flyCoins(v.face, 8)
	else
		v.pop.Scale = 1
	end
	claiming = false
end)

