-- "⭐ Shop" button next to How to Play (hidden while seated) and a window: VIP, Starter Pack, coin packs and tips.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shop = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Shop"))

local player = Players.LocalPlayer
local INK = Color3.fromRGB(30, 30, 45)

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
local HudBar = require(script.Parent:WaitForChild("HudBar"))
local openBtn = HudBar.tile(HudBar.ICONS.Shop, "Shop", 1, HudBar.PURPLE)

-- Window: a grid of purple cards, each with its name, a picture and a buy button.
local sheet, showWindow, title = HudBar.window("Shop", "Shop", 840, 780) -- four cards a row
local grid = make("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = sheet })
make("UIGridLayout", {
	CellSize = UDim2.fromOffset(184, 200), CellPadding = UDim2.fromOffset(14, 14), HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid,
})
local function card(order, name, art, buttonColor)
	local c = make("Frame", { LayoutOrder = order, Parent = grid })
	HudBar.paint(c, HudBar.PURPLE, 16, 4)
	local n = HudBar.text(c, name, 24)
	n.Position = UDim2.fromOffset(0, 8)
	if art:match("^rbxassetid://") then
		local pic = HudBar.coin(80, art)
		pic.AnchorPoint, pic.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0, 92)
		pic.Parent = c
	else
		local pic = make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 92), Size = UDim2.fromOffset(90, 80), BackgroundTransparency = 1,
			Text = art, TextSize = 64, Font = Enum.Font.FredokaOne, Parent = c,
		})
		HudBar.rays(c, pic.Position, 120) -- ZIndex 0: behind the picture
	end
	local b = HudBar.button(c, "", buttonColor or HudBar.GREEN, 150, 46)
	b.AnchorPoint, b.Position, b.TextSize = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -10), 20
	return b, c
end
local vipBtn = card(1, "VIP", "👑")
local starterBtn, starterCard = card(2, "Starter Pack", HudBar.PILE_IMAGE)
-- Profile effects and pets are bought with coins, in their own windows (Lobby script).
local fxBtn = card(3, "Effects", "✨", HudBar.BLUE)
fxBtn.Text = "OPEN"
fxBtn.Activated:Connect(function()
	showWindow(false)
	player.PlayerGui:WaitForChild("OpenEffects"):Fire()
end)
local petBtn = card(4, "Pets", "🐾", HudBar.BLUE)
petBtn.Text = "OPEN"
petBtn.Activated:Connect(function()
	showWindow(false)
	player.PlayerGui:WaitForChild("OpenPets"):Fire()
end)
-- Coin packs (developer products): the server's ProcessReceipt pays them.
local packBtns = {}
for i, pack in Shop.COIN_PACKS do
	packBtns[i] = card(4 + i, string.format("%d", pack.coins):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") .. " Coins", HudBar.PILE_IMAGE)
end
local tipBtns = {}
for i in Shop.TIPS do
	tipBtns[i] = card(4 + #Shop.COIN_PACKS + i, ({ "Tip", "Big Tip", "Mega Tip" })[i] or "Tip", ({ "❤️", "💖", "💝" })[i] or "❤️")
end
make("TextLabel", {
	LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, TextWrapped = true,
	Text = "VIP: every Effect and Pet, a crown, a gold name at the table and gold sparkles. Tips just say thanks. Looks only: nothing here helps you win.",
	TextSize = 17, Font = HudBar.BODY_BOLD, TextColor3 = Color3.fromRGB(90, 42, 0), Parent = sheet,
})

-- Price text from Roblox (regional prices differ). Not on sale, or no ID yet: "Soon" and the button does nothing.
local function price(id, kind)
	if id == 0 then
		return nil
	end
	local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, kind)
	if ok and info.IsForSale ~= false and info.PriceInRobux then
		return info.PriceInRobux
	end
	return nil
end
local function setBuyable(b, text)
	b.Text = text
	b.Active = text ~= "Soon" and text ~= "Owned ✓"
	b.AutoButtonColor = b.Active
	b.BackgroundColor3 = b.Active and HudBar.GREEN or HudBar.GREY
end

local prices = {}
local function refresh()
	if player:GetAttribute("VIP") then
		setBuyable(vipBtn, "Owned ✓")
	else
		local p = prices.vip
		setBuyable(vipBtn, p and ("R$ " .. p) or "Soon")
	end
	starterCard.Visible = player:GetAttribute("Starter") ~= true
	setBuyable(starterBtn, prices.starter and ("R$ " .. prices.starter) or "Soon")
	for i, b in tipBtns do
		local p = prices[i]
		setBuyable(b, p and ("R$ " .. p) or "Soon")
	end
	for i, b in packBtns do
		local p = prices["pack" .. i]
		setBuyable(b, p and ("R$ " .. p) or "Soon")
	end
end

local function show(on)
	showWindow(on)
	title.Text = "Shop"
	if on then
		refresh()
		task.spawn(function() -- look prices up once, then fill them in
			prices.vip = prices.vip or price(Shop.VIP_PASS, Enum.InfoType.GamePass)
			prices.starter = prices.starter or price(Shop.STARTER_PASS, Enum.InfoType.GamePass)
			for i, id in Shop.TIPS do
				prices[i] = prices[i] or price(id, Enum.InfoType.Product)
			end
			for i, pack in Shop.COIN_PACKS do
				prices["pack" .. i] = prices["pack" .. i] or price(pack.id, Enum.InfoType.Product)
			end
			refresh()
		end)
	end
end

openBtn.Activated:Connect(function()
	show(true)
end)
-- The shop stall in the entrance courtyard: press E at its counter.
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
	if prompt.Name == "ShopPrompt" then
		show(true)
	end
end)
starterBtn.Activated:Connect(function()
	if starterBtn.Active then
		MarketplaceService:PromptGamePassPurchase(player, Shop.STARTER_PASS)
	end
end)
vipBtn.Activated:Connect(function()
	if vipBtn.Active then
		MarketplaceService:PromptGamePassPurchase(player, Shop.VIP_PASS)
	end
end)
for i, b in tipBtns do
	b.Activated:Connect(function()
		if b.Active then
			MarketplaceService:PromptProductPurchase(player, Shop.TIPS[i])
		end
	end)
end
for i, b in packBtns do
	b.Activated:Connect(function()
		if b.Active then
			MarketplaceService:PromptProductPurchase(player, Shop.COIN_PACKS[i].id)
		end
	end)
end
player:GetAttributeChangedSignal("VIP"):Connect(refresh)
player:GetAttributeChangedSignal("Starter"):Connect(refresh)
-- Display only: tips give nothing, so a thank-you here is safe.
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, bought)
	if bought and userId == player.UserId and table.find(Shop.TIPS, productId) then
		title.Text = "Thank you! ❤️"
	end
end)
