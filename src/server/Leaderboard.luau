-- 🏆 Daily and weekly Top 100 by match points (the boards scroll; 10 rows on show), shown on the Santa boards (workspace.SantaDeck.Leaderboards).
-- Match.server.luau calls add() when a multiplayer match ends; solo practice doesn't count. Days are UTC days
-- (as in Daily), weeks start on Monday. Each day and week has its own OrderedDataStore, so a new period starts empty.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local UserService = game:GetService("UserService")

local Leaderboard = {}
Leaderboard.TOP, Leaderboard.REFRESH = 100, 60 -- TOP must match the rows Santa.luau builds

-- The day and week a time falls in (UTC). 1 Jan 1970 was a Thursday: +3 makes weeks start on Monday.
function Leaderboard.periods(t: number): (number, number)
	local day = t // 86400
	return day, (day + 3) // 7
end

-- Seconds until the day and the week end.
function Leaderboard.left(t: number): (number, number)
	local day, week = Leaderboard.periods(t)
	return (day + 1) * 86400 - t, ((week + 1) * 7 - 3) * 86400 - t
end

local function stores(t)
	local day, week = Leaderboard.periods(t)
	return {
		Daily = DataStoreService:GetOrderedDataStore("TopDaily_" .. day),
		Weekly = DataStoreService:GetOrderedDataStore("TopWeekly_" .. week),
	}
end

-- Add a finished match's points to the player's day and week totals.
function Leaderboard.add(player: Player, points: number)
	points = math.floor(points)
	if points <= 0 then
		return
	end
	local ok, s = pcall(stores, os.time())
	if not ok then
		return
	end
	local key = tostring(player.UserId)
	for kind, store in s do
		task.spawn(function()
			local done, err = pcall(store.IncrementAsync, store, key, points)
			if not done then
				warn("Leaderboard", kind, err)
			end
		end)
	end
end

local names = {} -- [userId] = display name
local function nameAll(ids)
	local missing = {}
	for _, id in ids do
		local p = Players:GetPlayerByUserId(id)
		if p then
			names[id] = p.DisplayName
		elseif not names[id] then
			table.insert(missing, id)
		end
	end
	if #missing > 0 then
		local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, missing)
		if ok then
			for _, info in infos do
				names[info.Id] = info.DisplayName
			end
		end
	end
end

local function countdown(s)
	local d, h, m = s // 86400, s % 86400 // 3600, s % 3600 // 60
	return "Resets in " .. (if d > 0 then d .. "d " .. h .. "h" else h .. "h " .. m .. "m")
end

local function draw(panel, top, left)
	local gui = panel:FindFirstChild("SurfaceGui")
	if not gui then
		return
	end
	gui.Reset.Text = countdown(left)
	if not top then
		return -- the read failed: keep the rows already shown
	end
	for i = 1, Leaderboard.TOP do
		local row, e = gui.Rows:FindFirstChild("Row" .. i), top[i]
		if row then
			row.Player.Text = if e then names[tonumber(e.key)] or "Player" else "—"
			row.Score.Text = if e then tostring(e.value) else ""
			row.Visible = i <= 10 or e ~= nil -- empty ranks past 10 stay hidden so the list only scrolls as far as needed
		end
	end
end

task.spawn(function()
	while true do
		local deck = workspace:FindFirstChild("SantaDeck")
		local boards = deck and deck:FindFirstChild("Leaderboards")
		if boards then
			local t = os.time()
			local ok, s = pcall(stores, t)
			local leftDay, leftWeek = Leaderboard.left(t)
			for kind, left in { Daily = leftDay, Weekly = leftWeek } do
				local panel = boards:FindFirstChild(kind .. "Board")
				if panel then
					local top
					if ok then
						local got, page = pcall(function()
							return s[kind]:GetSortedAsync(false, Leaderboard.TOP):GetCurrentPage()
						end)
						if got then
							top = page
							local ids = {}
							for _, e in page do
								table.insert(ids, tonumber(e.key))
							end
							nameAll(ids)
						end
					end
					draw(panel, top, left)
				end
			end
		end
		task.wait(Leaderboard.REFRESH)
	end
end)

return Leaderboard
