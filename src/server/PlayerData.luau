-- Coins, stats, the daily streak, profile effects and pets, saved per player in one DataStore record
-- { coins, wins, played, streak, lastDay, effects = { [id] = true }, effect = worn id or "", pets = { [id] = true }, pet = worn id or "",
--   matchDay, matchCoins = coins matches paid that UTC day, for the daily cap (Daily.matchPay),
--   receipts = { [PurchaseId] = os.time() } of coin packs already paid, so a receipt never pays twice,
--   tutorial = true once they finished How to Play,
--   solved = { [riddle id] = true } pages of the Riddle Book, bookPaid = { [level] = true } full chapters paid }.
-- Coins and stats earned are kept as pending deltas and added inside UpdateAsync, so a stale copy on another
-- server can never overwrite them. The daily claim is checked and paid inside UpdateAsync too,
-- so hopping servers can't claim twice.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Daily = require(ReplicatedStorage.Shared.Daily)
local Effects = require(ReplicatedStorage.Shared.Effects)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Analytics = require(script.Parent.Analytics)
local Book = require(script.Parent.Book)
local bank = require(script.Parent.Bank)

local PlayerData = {}

local okStore, store = pcall(DataStoreService.GetDataStore, DataStoreService, "WhatAmI_Profile_v1")
local sessions: { [Player]: { data: any, pending: { [string]: number }, canSave: boolean } } = {}
local COUNTED = { "coins", "wins", "played" } -- fields saved as deltas
-- Things bought with coins. Each kind is also the attribute name of the worn id; kind .. "s" lists the owned ids.
local KINDS = {
	Effect = { owned = "effects", worn = "effect", price = Effects.price, list = Effects.LIST },
	Pet = { owned = "pets", worn = "pet", price = Pets.price, list = Pets.LIST },
}

-- VIP owns every Effect and Pet while the pass is owned: checked live, never saved, so a refund takes it back.
local function owns(player: Player, s, k, id: string): boolean
	return s.data[k.owned][id] == true or (player:GetAttribute("VIP") == true and k.price(id) ~= nil)
end

local function fresh()
	return { coins = 0, wins = 0, played = 0, streak = 0, lastDay = 0, effects = {}, effect = "", pets = {}, pet = "", matchDay = 0, matchCoins = 0, receipts = {}, tutorial = false, solved = {}, bookPaid = {} }
end

-- Fill fields missing from records saved before they existed.
local function upgrade(data)
	for _, k in COUNTED do
		data[k] = data[k] or 0
	end
	for _, k in KINDS do
		data[k.owned] = data[k.owned] or {}
		data[k.worn] = data[k.worn] or ""
	end
	data.matchDay, data.matchCoins = data.matchDay or 0, data.matchCoins or 0
	data.receipts = data.receipts or {}
	data.tutorial = data.tutorial == true
	data.solved = data.solved or {}
	data.bookPaid = data.bookPaid or {}
	return data
end

-- Book pages and paid chapters only ever grow: fold `from`'s into `into`.
local function keepBook(into, from)
	for id in from.solved do
		into.solved[id] = true
	end
	for level in from.bookPaid do
		into.bookPaid[level] = true
	end
end

-- Fold a daily match-coin count into a record: the later day wins, the same day keeps the higher count.
-- (A player is on one server at a time, so the higher count is the true one.)
local function keepMatchCount(into, day: number, earned: number)
	if day > into.matchDay then
		into.matchDay, into.matchCoins = day, earned
	elseif day == into.matchDay then
		into.matchCoins = math.max(into.matchCoins, earned)
	end
end

-- One DataStore write per player at a time: a save and a purchase both send the coins not saved yet, so two in
-- flight together would add them twice. Call unlock(s) when done.
local function lock(s)
	while s.writing do
		task.wait()
	end
	s.writing = true
end
local function unlock(s)
	s.writing = false
end

-- Take a freshly saved record as ours, plus anything earned while the save was in flight.
local function adopt(s, result)
	local day, earned, tutorial, before = s.data.matchDay, s.data.matchCoins, s.data.tutorial, s.data
	s.data = upgrade(result)
	keepBook(s.data, before) -- pages solved here but not saved yet
	for _, k in COUNTED do
		s.data[k] += s.pending[k]
	end
	keepMatchCount(s.data, day, earned)
	s.data.tutorial = s.data.tutorial or tutorial -- finished here but not saved yet
end

-- Attributes the client reads: Coins, Wins, Played, Starter, TutorialDone, Streak, DailyDay (1-7), DailyReady.
local function publish(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	player:SetAttribute("Coins", s.data.coins)
	player:SetAttribute("Wins", s.data.wins)
	player:SetAttribute("Played", s.data.played)
	player:SetAttribute("Starter", s.data.starter == true)
	player:SetAttribute("TutorialDone", s.data.tutorial)
	-- Everyone's client reads Effect and Pet to draw this player's badge and pet; only the owner's shop reads the lists.
	for kind, k in KINDS do
		local worn = s.data[k.worn]
		player:SetAttribute(kind, if worn ~= "" and owns(player, s, k, worn) then worn else "") -- a lapsed VIP's item comes off
		local owned = {}
		for _, item in k.list do
			if owns(player, s, k, item.id) then
				table.insert(owned, item.id)
			end
		end
		player:SetAttribute(kind .. "s", table.concat(owned, ","))
	end
	local today = Daily.today()
	player:SetAttribute("Streak", s.data.lastDay >= today - 1 and s.data.streak or 0) -- a missed day breaks it
	local day, ready = Daily.status(s.data.streak, s.data.lastDay, today)
	player:SetAttribute("DailyDay", day)
	player:SetAttribute("DailyReady", ready)
end

local function load(player: Player)
	for attempt = 1, 3 do
		local ok, data = pcall(function()
			return store:GetAsync(tostring(player.UserId))
		end)
		if ok then
			return upgrade(data or fresh()), true
		end
		task.wait(attempt * 2)
	end
	-- Never save after a failed load, or we would wipe their real coins.
	-- In Studio (DataStores often off) play on with a throwaway copy so the game can be tested.
	return fresh(), false
end

function PlayerData.add(player: Player, amount: number)
	local s = sessions[player]
	if s and amount > 0 then
		s.data.coins += amount
		s.pending.coins += amount
		publish(player)
	end
end

-- A finished match that paid out (so short throwaway matches don't count): played +1, wins +1 if won.
function PlayerData.addMatch(player: Player, coins: number, won: boolean)
	local s = sessions[player]
	if not s then
		return
	end
	for k, n in { played = 1, wins = won and 1 or 0 } do
		s.data[k] += n
		s.pending[k] += n
	end
	local today = Daily.today()
	coins, s.data.matchCoins = Daily.matchPay(s.data.matchDay, s.data.matchCoins, today, coins)
	s.data.matchDay = today
	PlayerData.add(player, coins)
	Analytics.coins(player, true, coins, s.data.coins, Enum.AnalyticsEconomyTransactionType.Gameplay, "Match")
	publish(player)
end

function PlayerData.save(player: Player)
	local s = sessions[player]
	if not (s and s.canSave) then
		return
	end
	lock(s)
	local sending, any = table.clone(s.pending), s.dirty == true
	for _, n in sending do
		any = any or n > 0
	end
	if not any then
		unlock(s)
		return
	end
	local worn = {}
	for _, k in KINDS do
		worn[k] = s.data[k.worn]
	end
	s.dirty = false
	local tutorial = s.data.tutorial
	local day, earned = s.data.matchDay, s.data.matchCoins
	local vip = player:GetAttribute("VIP") == true
	local mine = s.data
	local ok, result = pcall(function()
		return store:UpdateAsync(tostring(player.UserId), function(old)
			old = upgrade(old or fresh())
			for k, n in sending do
				old[k] += n
			end
			keepBook(old, mine)
			for k, id in worn do
				if id == "" or old[k.owned][id] or vip then
					old[k.worn] = id
				end
			end
			keepMatchCount(old, day, earned)
			old.tutorial = old.tutorial or tutorial
			return old
		end)
	end)
	if ok and result then
		for k, n in sending do
			s.pending[k] -= n
		end
		adopt(s, result)
		publish(player)
	else
		s.dirty = true -- try what they put on (and the tutorial) again next save
	end
	unlock(s)
end

-- Returns the coins paid, or nil if nothing was claimable.
function PlayerData.claimDaily(player: Player): number?
	local s = sessions[player]
	if not s or s.claiming then
		return nil
	end
	local today = Daily.today()
	local day, ready = Daily.status(s.data.streak, s.data.lastDay, today)
	if not ready then
		return nil
	end
	s.claiming = true
	local paid
	if s.canSave then
		local ok, result = pcall(function()
			return store:UpdateAsync(tostring(player.UserId), function(old)
				old = upgrade(old or fresh())
				local d, r = Daily.status(old.streak, old.lastDay, today)
				if not r then
					return nil -- claimed on another server already
				end
				paid = Daily.REWARDS[d]
				old.coins += paid
				old.streak, old.lastDay = d, today
				return old
			end)
		end)
		if ok and result and paid then
			adopt(s, result)
		else
			paid = nil
		end
	else
		paid = Daily.REWARDS[day]
		s.data.coins += paid
		s.data.streak, s.data.lastDay = day, today
	end
	s.claiming = false
	publish(player)
	if paid then
		Analytics.coins(player, true, paid, s.data.coins, Enum.AnalyticsEconomyTransactionType.TimedReward, "Daily")
	end
	return paid
end

-- Buy an Effect or a Pet with coins. The price check, the payment and the new item happen inside one UpdateAsync,
-- together with any coins not saved yet, so a player can't spend coins twice or buy on two servers at once.
-- Returns true if bought; the new item is also put on.
function PlayerData.buy(player: Player, kind: string, id: string): boolean
	local item = KINDS[kind]
	local s = sessions[player]
	local price = item and type(id) == "string" and item.price(id)
	if not s or not price or s.buying or owns(player, s, item, id) or s.data.coins < price then
		return false
	end
	s.buying = true
	local bought = false
	if s.canSave then
		lock(s)
		local sending, mine = table.clone(s.pending), s.data
		local ok, result = pcall(function()
			return store:UpdateAsync(tostring(player.UserId), function(old)
				old = upgrade(old or fresh())
				for k, n in sending do
					old[k] += n
				end
				keepBook(old, mine) -- the coins sent may include a chapter reward: save its paid mark with them
				if old[item.owned][id] or old.coins < price then
					return nil -- owned already (another server) or not enough coins: change nothing
				end
				old.coins -= price
				old[item.owned][id] = true
				old[item.worn] = id
				return old
			end)
		end)
		if ok and result then
			for k, n in sending do
				s.pending[k] -= n
			end
			adopt(s, result)
			bought = true
		end
		unlock(s)
	else -- Studio without DataStores
		s.data.coins -= price
		s.data[item.owned][id] = true
		s.data[item.worn] = id
		bought = true
	end
	s.buying = false
	publish(player)
	if bought then
		Analytics.coins(player, false, price, s.data.coins, Enum.AnalyticsEconomyTransactionType.Shop, kind .. ":" .. id)
	end
	return bought
end

-- A riddle solved: a new page in their Riddle Book (saved with the next save). The page that fills a chapter pays
-- its reward once; the coins and the paid mark go out in the same write. Returns true if the page is new.
function PlayerData.solve(player: Player, q): boolean
	local s = sessions[player]
	if not s or type(q.id) ~= "string" or s.data.solved[q.id] then
		return false
	end
	s.data.solved[q.id] = true
	s.dirty = true
	local p = Book.progress(bank, s.data.solved)[q.level]
	if p and p.solved == p.total and not s.data.bookPaid[q.level] then
		s.data.bookPaid[q.level] = true
		local reward = Book.REWARDS[q.level]
		PlayerData.add(player, reward)
		Analytics.coins(player, true, reward, s.data.coins, Enum.AnalyticsEconomyTransactionType.Gameplay, "Book:" .. q.level)
	end
	return true
end

-- The Riddle Book for its owner's client: per level the pages solved and in total, the reward, whether it is paid,
-- and the solved riddles with their answers. Unsolved riddles never leave the server.
function PlayerData.book(player: Player)
	local s = sessions[player]
	if not s then
		return nil
	end
	local progress = Book.progress(bank, s.data.solved)
	local chapters, byLevel = {}, {}
	for _, level in Book.LEVELS do
		local p = progress[level]
		byLevel[level] = { level = level, solved = p.solved, total = p.total, reward = Book.REWARDS[level], paid = s.data.bookPaid[level] == true, pages = {} }
		table.insert(chapters, byLevel[level])
	end
	for _, q in bank do
		if s.data.solved[q.id] and byLevel[q.level] then
			table.insert(byLevel[q.level].pages, { q.question, q.answers[1] })
		end
	end
	return chapters
end

-- How to Play finished: never shown on its own again. Saved with the next save.
function PlayerData.finishTutorial(player: Player)
	local s = sessions[player]
	if s and not s.data.tutorial then
		s.data.tutorial = true
		s.dirty = true
		publish(player)
	end
end

-- Put on an owned Effect or Pet, or take it off with "". Saved with the next save.
function PlayerData.equip(player: Player, kind: string, id: string)
	local s = sessions[player]
	local k = KINDS[kind]
	if s and k and type(id) == "string" and (id == "" or owns(player, s, k, id)) and s.data[k.worn] ~= id then
		s.data[k.worn] = id
		s.dirty = true
		publish(player)
	end
end

-- A Robux coin pack: pays `coins` once per receipt. The receipt id is saved in the same UpdateAsync as the coins, so
-- a receipt Roblox delivers twice (or to two servers) pays once. Returns true once the coins are saved (or were
-- already): only then may ProcessReceipt tell Roblox the purchase is granted.
local KEEP_RECEIPTS = 90 * 86400 -- Roblox only re-sends a receipt soon after; 90 days keeps the list short
function PlayerData.grantPurchase(player: Player, purchaseId: string, coins: number): boolean
	local s = sessions[player]
	if not s then
		return false
	end
	if not s.canSave then -- Studio without DataStores
		if not s.data.receipts[purchaseId] then
			s.data.receipts[purchaseId] = os.time()
			s.data.coins += coins
			Analytics.coins(player, true, coins, s.data.coins, Enum.AnalyticsEconomyTransactionType.IAP, "Coins" .. coins)
		end
		publish(player)
		return true
	end
	lock(s)
	local paidBefore = false
	local ok, result = pcall(function()
		return store:UpdateAsync(tostring(player.UserId), function(old)
			old = upgrade(old or fresh())
			paidBefore = old.receipts[purchaseId] ~= nil
			if paidBefore then
				return nil -- paid already: change nothing
			end
			local now = os.time()
			for id, at in old.receipts do
				if now - at > KEEP_RECEIPTS then
					old.receipts[id] = nil
				end
			end
			old.receipts[purchaseId] = now
			old.coins += coins
			return old
		end)
	end)
	if ok and result then
		adopt(s, result) -- the saved record plus this server's coins not saved yet
		Analytics.coins(player, true, coins, s.data.coins, Enum.AnalyticsEconomyTransactionType.IAP, "Coins" .. coins)
	end
	unlock(s)
	publish(player)
	return ok and (result ~= nil or paidBefore)
end

-- Starter Pack: pays `coins` once ever, checked and recorded inside one UpdateAsync (no double pay across servers).
function PlayerData.grantStarter(player: Player, coins: number)
	local s = sessions[player]
	if not s or s.data.starter then
		return
	end
	if not s.canSave then -- Studio without DataStores
		s.data.starter = true
		s.data.coins += coins
		Analytics.coins(player, true, coins, s.data.coins, Enum.AnalyticsEconomyTransactionType.IAP, "StarterPack")
	else
		local seen
		local ok, result = pcall(function()
			return store:UpdateAsync(tostring(player.UserId), function(old)
				old = upgrade(old or fresh())
				seen = old
				if old.starter then
					return nil -- paid already, maybe on another server
				end
				old.starter = true
				old.coins += coins
				return old
			end)
		end)
		if ok and result then
			adopt(s, result)
			Analytics.coins(player, true, coins, s.data.coins, Enum.AnalyticsEconomyTransactionType.IAP, "StarterPack")
		elseif ok and seen and seen.starter then
			adopt(s, seen) -- paid on another server: take that copy
		end
	end
	publish(player)
end

local function join(player: Player)
	Analytics.step(player, 1, "Joined")
	local data, loaded = fresh(), false
	if okStore and not RunService:IsStudio() then
		data, loaded = load(player)
	end
	if not loaded and not RunService:IsStudio() then
		player:SetAttribute("CoinsError", true) -- client shows "Coins unavailable"
		return
	end
	if not loaded then
		data.coins = 1000000 -- only Studio gets here: test coins for trying the shop, never saved
	end
	if player.Parent then
		sessions[player] = { data = data, pending = { coins = 0, wins = 0, played = 0 }, canSave = loaded }
		publish(player)
		player:GetAttributeChangedSignal("VIP"):Connect(function() -- the pass is checked after data loads
			if sessions[player] then
				publish(player)
			end
		end)
	end
end
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end

Players.PlayerRemoving:Connect(function(player)
	PlayerData.save(player)
	sessions[player] = nil
end)

game:BindToClose(function()
	local left = 0
	for player in sessions do
		left += 1
		task.spawn(function()
			PlayerData.save(player)
			left -= 1
		end)
	end
	local start = os.clock()
	while left > 0 and os.clock() - start < 25 do -- Roblox allows about 30 s
		task.wait(0.1)
	end
end)

-- Autosave every minute so a crash loses little; also refreshes the daily button after midnight UTC.
task.spawn(function()
	while true do
		task.wait(60)
		for player in sessions do
			task.spawn(function()
				PlayerData.save(player)
				publish(player)
			end)
		end
	end
end)

return PlayerData
