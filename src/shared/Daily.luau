-- 7-day login streak. A "day" is a UTC calendar day. Miss a day and the streak starts again at day 1.
local Daily = {}

Daily.REWARDS = { 50, 75, 100, 150, 200, 250, 400 }

function Daily.today(): number
	return os.time() // 86400
end

-- Which streak day (1-7) is claimable today, and whether it can be claimed now.
-- Already claimed today: returns today's claimed day and false.
function Daily.status(streak: number, lastDay: number, today: number): (number, boolean)
	if lastDay == today then
		return math.max(streak, 1), false
	elseif lastDay == today - 1 then
		return streak % #Daily.REWARDS + 1, true
	end
	return 1, true
end

-- Match coins are capped per UTC day, so two friends playing each other for hours can't farm the shop.
-- The daily streak reward comes on top. Wins and matches played still count once the cap is reached.
Daily.MATCH_COINS = 1500

-- What a match may still pay: `earned` is what matches paid on `day`. Returns the pay and today's new total.
function Daily.matchPay(day: number, earned: number, today: number, coins: number): (number, number)
	if day ~= today then
		earned = 0 -- a new day
	end
	local pay = math.clamp(Daily.MATCH_COINS - earned, 0, coins)
	return pay, earned + pay
end

return Daily
