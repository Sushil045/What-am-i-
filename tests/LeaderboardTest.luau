return function()
	local Leaderboard = require(game.ServerScriptService.Leaderboard)
	local DAY = 86400
	-- 1 Jan 1970 was a Thursday: Thu 1 to Sun 4 Jan are week 0, Monday 5 Jan starts week 1.
	local d, w = Leaderboard.periods(0)
	assert(d == 0 and w == 0, "epoch is day 0, week 0")
	assert(select(2, Leaderboard.periods(4 * DAY - 1)) == 0, "Sunday night is still week 0")
	assert(select(2, Leaderboard.periods(4 * DAY)) == 1, "Monday starts week 1")
	local dl, wl = Leaderboard.left(4 * DAY)
	assert(dl == DAY and wl == 7 * DAY, "a full day and a full week left at Monday 00:00")
	dl, wl = Leaderboard.left(4 * DAY + 3600)
	assert(dl == DAY - 3600 and wl == 7 * DAY - 3600, "an hour later")
	print("LeaderboardTest passed")
end
