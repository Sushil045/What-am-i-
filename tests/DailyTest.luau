return function()
	local Daily = require(game.ReplicatedStorage.Shared.Daily)
	local function check(streak, last, today, day, ready)
		local d, r = Daily.status(streak, last, today)
		assert(d == day and r == ready, ("status(%d,%d,%d) = %d,%s"):format(streak, last, today, d, tostring(r)))
	end
	check(0, 0, 100, 1, true) -- new player
	check(1, 100, 100, 1, false) -- claimed today
	check(1, 99, 100, 2, true) -- came back next day
	check(6, 99, 100, 7, true)
	check(7, 99, 100, 1, true) -- after day 7 the week starts again
	check(3, 97, 100, 1, true) -- missed a day
	local function pays(day, earned, today, coins, pay, total)
		local p, t = Daily.matchPay(day, earned, today, coins)
		assert(p == pay and t == total, ("matchPay(%d,%d,%d,%d) = %d,%d"):format(day, earned, today, coins, p, t))
	end
	local cap = Daily.MATCH_COINS
	pays(100, 0, 100, 50, 50, 50)
	pays(100, cap - 20, 100, 50, 20, cap) -- only what is left of the cap
	pays(100, cap, 100, 50, 0, cap) -- capped
	pays(99, cap, 100, 50, 50, 50) -- the next day starts again
	print("DailyTest passed")
end
