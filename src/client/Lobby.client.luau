-- Three lobby tiles: 📊 Stats (your saved numbers), 💌 Invite (Roblox's invite-friends sheet) and ⚙️ Settings,
-- plus the ✨ Profile Effects and 🐾 Pets windows (opened from the Shop and from Stats).
-- The server owns the stats (player attributes Wins, Played, Coins, Streak); this only shows them.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local HudBar = require(script.Parent:WaitForChild("HudBar"))
local EffectArt = require(script.Parent:WaitForChild("EffectArt"))
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Effects = require(Shared:WaitForChild("Effects"))
local Pets = require(Shared:WaitForChild("Pets"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local player = Players.LocalPlayer
local SOFT = Color3.fromRGB(210, 210, 230)
local BROWN = Color3.fromRGB(90, 42, 0) -- small text on the yellow windows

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

-- A row: icon and name on the left, a big value (or a control) on the right.
local function row(sheet, order: number, icon: string, name: string)
	local r = make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 56), Parent = sheet })
	HudBar.paint(r, HudBar.PURPLE, 14, 3)
	make("TextLabel", {
		Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(40, 56), BackgroundTransparency = 1, Text = icon, TextSize = 28,
		Font = HudBar.TITLE, Parent = r,
	})
	local n = HudBar.text(r, name, 22)
	n.Position, n.Size, n.TextXAlignment = UDim2.fromOffset(56, 0), UDim2.new(1, -170, 1, 0), Enum.TextXAlignment.Left
	return r
end
local function value(r)
	local v = HudBar.text(r, "0", 30, HudBar.GOLD)
	v.AnchorPoint, v.Position, v.Size, v.TextXAlignment = Vector2.new(1, 0), UDim2.new(1, -14, 0, 0), UDim2.fromOffset(180, 56), Enum.TextXAlignment.Right -- fits 9,999,999
	return v
end

local function commas(n: number): string
	return (string.format("%d", n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- ---------- 📊 Stats ----------
local statsSheet, showStats = HudBar.window("Stats", "Your Stats", 520, 666)
make("TextLabel", {
	LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "Matches of 1 minute or more count.",
	TextSize = 18, Font = HudBar.BODY_BOLD, TextColor3 = BROWN, Parent = statsSheet,
})
local winsV = value(row(statsSheet, 3, "🏆", "Wins"))
local playedV = value(row(statsSheet, 4, "🎮", "Matches played"))
local rateV = value(row(statsSheet, 5, "📈", "Win rate"))
local coinRow = row(statsSheet, 6, "", "Coins")
local coinIcon = HudBar.coin(32)
coinIcon.AnchorPoint, coinIcon.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(30, 28)
coinIcon.Parent = coinRow
local coinsV = value(coinRow)
local streakV = value(row(statsSheet, 7, "🔥", "Daily streak"))

local function refreshStats()
	local wins, played = player:GetAttribute("Wins") or 0, player:GetAttribute("Played") or 0
	winsV.Text = commas(wins)
	playedV.Text = commas(played)
	rateV.Text = played > 0 and (math.floor(wins / played * 100 + 0.5) .. "%") or "–"
	coinsV.Text = commas(player:GetAttribute("Coins") or 0)
	local streak = player:GetAttribute("Streak") or 0
	streakV.Text = streak == 1 and "1 day" or (streak .. " days")
end
for _, a in { "Wins", "Played", "Coins", "Streak" } do
	player:GetAttributeChangedSignal(a):Connect(refreshStats)
end
refreshStats()
local statsTile = HudBar.tile(HudBar.ICONS.Stats, "Stats", 4, HudBar.BLUE)
statsTile.Activated:Connect(function()
	refreshStats()
	showStats(true)
end)

-- ---------- ✨ Profile Effects ----------
-- Your effect in Stats, and the window that sells them: one section per rarity, cheapest first.
local effectRow = row(statsSheet, 8, "✨", "Effect")
local effectSlot = make("Frame", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(190, 56), BackgroundTransparency = 1, Parent = effectRow,
})
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
	VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = effectSlot,
})
local function refreshEffectRow()
	for _, c in effectSlot:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local id = player:GetAttribute("Effect")
	local e = Effects.byId[id or ""]
	if e then
		EffectArt.plate(id, e.name, 56).Parent = effectSlot
	else
		local none = HudBar.text(effectSlot, "None yet", 22, SOFT)
		none.Size, none.TextXAlignment = UDim2.fromScale(1, 1), Enum.TextXAlignment.Right
	end
end
player:GetAttributeChangedSignal("Effect"):Connect(refreshEffectRow)
refreshEffectRow()

-- A coin shop window: one section per rarity, cheapest first, a card per item with its picture and a button.
-- `kind` names the item ("Effect", "Pet"): the server keeps the worn id in that attribute and the owned ids in kind .. "s",
-- and listens on the Buy/Equip remotes of that name. `art(card, item)` draws the picture in the card's top 86 px.
-- Returns the function that opens the window.
local function catalog(kind: string, titleText: string, blurb: string, items, art)
	local owned, worn, buy, equip = kind .. "s", kind, Remotes["Buy" .. kind], Remotes["Equip" .. kind]
	local sheet, showWindow = HudBar.window(kind .. "Shop", titleText, 660, 640)
	make("TextLabel", {
		LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, TextSize = 18,
		Font = HudBar.BODY_BOLD, TextColor3 = BROWN, TextWrapped = true, Text = blurb, Parent = sheet,
	})
	local coinsLabel = HudBar.text(sheet, "", 26, HudBar.GOLD)
	coinsLabel.LayoutOrder = 3
	local scroll = make("ScrollingFrame", {
		LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 380), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 12,
		ScrollBarImageColor3 = Color3.fromRGB(184, 86, 14), ScrollBarImageTransparency = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = sheet,
	})
	make("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })

	local refresh -- defined below the cards it redraws
	local cards = {} -- [item id] = { button, price }
	local sure, sureAt = nil, 0 -- a buy needs a second tap within 3 s, so nobody spends coins by accident
	local function owns(id)
		return string.find("," .. (player:GetAttribute(owned) or "") .. ",", "," .. id .. ",", 1, true) ~= nil
	end
	for t, tier in items.TIERS do
		local head = HudBar.text(scroll, string.upper(tier.name) .. "  ·  " .. commas(tier.price) .. " coins", 26, tier.color)
		head.LayoutOrder, head.Size, head.TextXAlignment = t * 2 - 1, UDim2.new(1, -20, 0, 34), Enum.TextXAlignment.Left
		local grid = make("Frame", { LayoutOrder = t * 2, Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = scroll })
		make("UIGridLayout", { CellSize = UDim2.fromOffset(184, 138), CellPadding = UDim2.fromOffset(10, 18), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
		for k, e in items.LIST do
			if e.tier == tier.id then
				local card = make("Frame", { LayoutOrder = k, Parent = grid })
				local edge = HudBar.paint(card, HudBar.PURPLE, 16, 4)
				-- Rarer tiers shout louder: Rare and up get a tier-coloured edge, Legendary and up light rays behind the art.
				if t >= 3 then
					edge.Color = tier.color
				end
				if t >= 5 then
					HudBar.rays(card, UDim2.new(0.5, 0, 0, 43), 120, tier.color)
				end
				art(card, e)
				-- Can't afford: the card dims and the price button shows a lock and how many coins are still missing.
				local dim = make("Frame", {
					Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, ZIndex = 2, Visible = false, Parent = card,
				})
				make("UICorner", { CornerRadius = UDim.new(0, 16), Parent = dim })
				local tag = make("TextLabel", {
					AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = tier.color, Text = string.upper(tier.name), TextSize = 15, Font = HudBar.TITLE, TextColor3 = Color3.new(1, 1, 1), ZIndex = 3, Parent = card,
				})
				make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = tag })
				make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = tag })
				make("UIStroke", { Color = HudBar.INK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = tag })
				HudBar.outline(tag, 1.5)
				local b = HudBar.button(card, "", HudBar.GREEN, 124, 44)
				b.AnchorPoint, b.Position, b.TextSize, b.ZIndex = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -8), 18, 3
				cards[e.id] = { button = b, price = tier.price, dim = dim }
				b.Activated:Connect(function()
					if player:GetAttribute(worn) == e.id then
						equip:FireServer("") -- take it off
					elseif owns(e.id) then
						equip:FireServer(e.id)
					elseif (player:GetAttribute("Coins") or 0) >= tier.price then
						if sure == e.id and os.clock() - sureAt < 3 then
							sure = nil
							buy:FireServer(e.id)
						else
							sure, sureAt = e.id, os.clock()
							refresh()
							task.delay(3.1, refresh)
						end
					end
				end)
			end
		end
	end

	function refresh()
		local coins = player:GetAttribute("Coins") or 0
		coinsLabel.Text = "You have " .. commas(coins) .. " coins"
		local wearing = player:GetAttribute(worn)
		for id, c in cards do
			local b, text, color, dim = c.button, nil, HudBar.GREEN, false
			if wearing == id then
				text, color = "Wearing ✓", HudBar.GREEN
			elseif owns(id) then
				text, color = "Wear", HudBar.BLUE
			elseif sure == id and os.clock() - sureAt < 3 then
				text, color = "Tap to buy!", Color3.fromRGB(255, 150, 30)
			elseif coins >= c.price then
				text, color = "🪙 " .. commas(c.price), HudBar.GREEN
			else
				text, color, dim = "🔒 " .. commas(c.price - coins) .. " more", HudBar.GREY, true
			end
			b.Text, b.BackgroundColor3 = text, color
			b.AutoButtonColor = not dim
			c.dim.Visible = dim
		end
	end
	for _, a in { "Coins", owned, worn } do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	refresh()
	return function()
		refresh()
		showWindow(true)
	end
end

-- The Shop window and the Stats rows open these windows (BindableEvents OpenEffects and OpenPets in PlayerGui).
local function opener(name: string, open: () -> ())
	local e = Instance.new("BindableEvent")
	e.Name = name
	e.Event:Connect(open)
	e.Parent = player.PlayerGui
	return e
end
local openFx = opener("OpenEffects", catalog("Effect", "Profile Effects", "Glowing VFX around you and your name in this frame, for everyone to see. Looks only: it doesn't help you win.", Effects, function(card, e)
	local plate, aspect = EffectArt.plate(e.id, e.name, 100)
	local h = math.min(74, 176 / aspect)
	plate.AnchorPoint, plate.Position, plate.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0, 43), UDim2.fromOffset(h * aspect, h)
	plate.Parent = card
end))
local fxOpen = make("TextButton", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = effectRow,
})
fxOpen.Activated:Connect(function()
	openFx:Fire()
end)

-- ---------- 🐾 Pets ----------
-- Each card shows the pet itself, standing three-quarters on, once the server has loaded the models.
local function petPicture(card, e)
	local name = HudBar.text(card, e.name, 20)
	name.Position, name.Size = UDim2.fromOffset(0, 4), UDim2.new(1, 0, 0, 22)
	local view = make("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.fromOffset(150, 64),
		BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 200, 210), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -2, -1), Parent = card,
	})
	task.spawn(function()
		local template = game:GetService("ReplicatedStorage"):WaitForChild("Pets", math.huge):WaitForChild(e.id, 60)
		if not template then
			return
		end
		local untilTime=os.clock()+8
 while not (template:FindFirstChild("root",true) and template:FindFirstChild("eyeL",true) and template:FindFirstChild("eyeR",true)) and os.clock()<untilTime do task.wait(.1) end
 local model = template:Clone()
		model.Parent = make("WorldModel", { Parent = view }) -- skinned meshes only draw in a viewport inside a WorldModel
		local bones = {}
		for _, d in model:GetDescendants() do
			if d:IsA("Bone") then
				bones[d.Name] = d
			end
		end
		-- Stand it at the origin facing -Z (the importer turns models any which way; the eyes say where its front is).
		if not (bones.root and bones.eyeL and bones.eyeR) then model:Destroy() return nil end
 local feet = bones.root.WorldPosition
		local front = (bones.eyeL.WorldPosition:Lerp(bones.eyeR.WorldPosition, 0.5) - feet) * Vector3.new(1, 0, 1)
		model:PivotTo(CFrame.lookAt(feet, feet + front):Inverse() * model:GetPivot())
		local box, size = model:GetBoundingBox()
		local cam = make("Camera", { FieldOfView = 30, Parent = view })
		local d = math.max(size.X, size.Y, size.Z) * 2.1
		cam.CFrame = CFrame.lookAt(box.Position + Vector3.new(d * 0.45, d * 0.3, -d * 0.85), box.Position)
		view.CurrentCamera = cam
	end)
end
local openPets = opener("OpenPets", catalog("Pet", "Pets", "A pet that follows you around, for everyone to see. Looks only: it doesn't help you win.", Pets, petPicture))
local petRow = row(statsSheet, 9, "🐾", "Pet")
local petName = value(petRow)
petName.Size, petName.TextSize = UDim2.fromOffset(190, 56), 26
local function refreshPetRow()
	local p = Pets.byId[player:GetAttribute("Pet") or ""]
	petName.Text = p and p.name or "None yet"
	petName.TextColor3 = p and HudBar.GOLD or SOFT
end
player:GetAttributeChangedSignal("Pet"):Connect(refreshPetRow)
refreshPetRow()
make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = petRow }).Activated:Connect(function()
	openPets:Fire()
end)

-- ---------- 💌 Invite ----------
local inviteTile = HudBar.tile(HudBar.ICONS.Invite, "Invite", 5, Color3.fromRGB(240, 90, 150))
inviteTile.Activated:Connect(function()
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if ok and can then
		pcall(SocialService.PromptGameInvite, SocialService, player)
	end
end)

-- ---------- ⚙️ Settings ----------
-- shortcut: settings last for this visit only; save them with the player's data if players ask.
local settingsSheet, showSettings = HudBar.window("Settings", "Settings", 520, 420)
local function toggle(order: number, icon: string, name: string, initial: boolean, onChange: (boolean) -> ())
	local r = row(settingsSheet, order, icon, name)
	local on = initial
	local b = HudBar.button(r, "", HudBar.GREEN, 92, 40)
	b.AnchorPoint, b.Position = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.5, 0)
	local function draw()
		b.Text = on and "ON" or "OFF"
		b.BackgroundColor3 = on and HudBar.GREEN or HudBar.GREY
	end
	b.Activated:Connect(function()
		on = not on
		draw()
		onChange(on)
	end)
	draw()
end

-- Background music: a Roblox-licensed APM track, played on this client only (2D, no position). Kept in the
-- background: quiet, a slow fade in after joining, quieter still while seated at a table (thinking time), and
-- the switch fades it rather than cutting it.
local LOBBY_VOLUME, TABLE_VOLUME = 0.12, 0.05
local music = make("AudioPlayer", { Name = "Music", Asset = "rbxassetid://1841647093", Looping = true, Volume = 0, Parent = SoundService })
local speakers = make("AudioDeviceOutput", { Parent = music })
make("Wire", { SourceInstance = music, TargetInstance = speakers, Parent = music })
local musicOn, seated = true, false
local function blendMusic(seconds: number)
	local target = not musicOn and 0 or seated and TABLE_VOLUME or LOBBY_VOLUME
	TweenService:Create(music, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { Volume = target }):Play()
end
music:Play()
task.delay(2, blendMusic, 8)
local function watchSeat(char: Model)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if hum then
		hum.Seated:Connect(function(isSeated)
			seated = isSeated
			blendMusic(3)
		end)
	end
end
player.CharacterAdded:Connect(watchSeat)
if player.Character then
	task.spawn(watchSeat, player.Character)
end
toggle(1, "🎵", "Music", true, function(on)
	musicOn = on
	blendMusic(1.5)
end)

toggle(2, "🍃", "Falling leaves", true, function(on)
	player:SetAttribute("NoLeaves", not on) -- read by Trees.client
end)

-- Other players' VIP sparkles, hidden on this screen only.
local showSparkles = true
local function applySparkles(s: Instance)
	if s.Name == "VipSparkles" and s:IsA("Sparkles") then
		s.Enabled = showSparkles
	end
end
workspace.DescendantAdded:Connect(applySparkles)
toggle(3, "✨", "VIP sparkles", true, function(on)
	showSparkles = on
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local s = root and root:FindFirstChild("VipSparkles")
		if s then
			applySparkles(s)
		end
	end
end)

local settingsTile = HudBar.tile(HudBar.ICONS.Settings, "Settings", 6, Color3.fromRGB(125, 135, 160))
settingsTile.Activated:Connect(function()
	showSettings(true)
end)
