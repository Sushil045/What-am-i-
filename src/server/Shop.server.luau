-- VIP pass: looks only (every Effect and Pet, crown and gold name on the table panel, gold sparkles), so nothing is saved.
-- Ownership is checked on join and right after a purchase, and kept as the player's "VIP" attribute.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shop = require(ReplicatedStorage.Shared.Shop)
local PlayerData = require(script.Parent.PlayerData)

-- Starter Pack gold only for a real purchase: a free trial also reports "owned", so ask for .Owned.
local function checkStarter(player: Player)
	if Shop.STARTER_PASS == 0 then
		return
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetPassOwnershipAsync(player, Shop.STARTER_PASS)
	end)
	if not ok then -- older engine without that call: trials are off by default, so plain ownership will do
		ok, info = pcall(function()
			return { Owned = MarketplaceService:UserOwnsGamePassAsync(player.UserId, Shop.STARTER_PASS) }
		end)
	end
	if not (ok and info.Owned) then
		return -- unknown or not bought: pay nothing
	end
	local start = os.clock()
	while player.Parent and player:GetAttribute("Coins") == nil and os.clock() - start < 30 do
		task.wait(0.5) -- wait for their save to load
	end
	PlayerData.grantStarter(player, Shop.STARTER_COINS)
end

local function checkVip(player: Player)
	if Shop.VIP_PASS == 0 then
		return
	end
	-- true during a free trial too, which is fine for looks-only perks
	local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, Shop.VIP_PASS)
	if ok then -- a failed check is "unknown": keep what we had
		player:SetAttribute("VIP", owns)
	end
end

local function sparkle(player: Player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local current = root and root:FindFirstChild("VipSparkles")
	if root and player:GetAttribute("VIP") and not current then
		local s = Instance.new("Sparkles")
		s.Name = "VipSparkles"
		s.SparkleColor = Color3.fromRGB(255, 200, 60)
		s.Parent = root
	elseif current and not player:GetAttribute("VIP") then
		current:Destroy()
	end
end

local function setup(player: Player)
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("HumanoidRootPart", 10)
		sparkle(player)
	end)
	player:GetAttributeChangedSignal("VIP"):Connect(function()
		sparkle(player)
	end)
	checkVip(player)
	checkStarter(player)
end
Players.PlayerAdded:Connect(setup)
for _, p in Players:GetPlayers() do
	task.spawn(setup, p)
end

-- Profile effects and pets for coins: PlayerData checks the kind, price, ownership and coins itself.
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local last: { [Player]: number } = {}
local function throttled(player: Player): boolean
	local now = os.clock()
	if last[player] and now - last[player] < 0.5 then
		return true
	end
	last[player] = now
	return false
end
for _, kind in { "Effect", "Pet" } do
	Remotes["Buy" .. kind].OnServerEvent:Connect(function(player, id)
		if not throttled(player) then
			PlayerData.buy(player, kind, id)
		end
	end)
	Remotes["Equip" .. kind].OnServerEvent:Connect(function(player, id)
		if not throttled(player) then
			PlayerData.equip(player, kind, id)
		end
	end)
end
Players.PlayerRemoving:Connect(function(player)
	last[player] = nil
end)

-- Developer product receipts. Coins are granted only from here (never from the purchase prompt closing), and Roblox
-- is told "granted" only once they're saved; otherwise it sends the receipt again on the player's next purchase or join.
local packCoins = {}
for _, pack in Shop.COIN_PACKS do
	if pack.id ~= 0 then
		packCoins[pack.id] = pack.coins
	end
end
MarketplaceService.ProcessReceipt = function(receipt)
	if table.find(Shop.TIPS, receipt.ProductId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- a tip gives nothing
	end
	local coins = packCoins[receipt.ProductId]
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not coins or not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- not ours yet, or they left: kept for later
	end
	local start = os.clock()
	while player.Parent and player:GetAttribute("Coins") == nil and os.clock() - start < 30 do
		task.wait(0.5) -- bought outside the game: wait for their save to load
	end
	if PlayerData.grantPurchase(player, receipt.PurchaseId, coins) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if purchased and passId == Shop.VIP_PASS then
		checkVip(player)
	elseif purchased and passId == Shop.STARTER_PASS then
		checkStarter(player)
	end
end)
