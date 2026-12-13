-- The Riddle Book: every riddle a player has ever solved is a page. A level's chapter is full once every riddle of
-- that level in the bank is solved, and a full chapter pays its reward once. PlayerData saves the pages.
local Book = {}

Book.LEVELS = { "Easy", "Medium", "Hard", "Expert", "Legendary" }
-- shortcut: provisional coin rewards, tune them with the rest of the economy before release
Book.REWARDS = { Easy = 250, Medium = 500, Hard = 1000, Expert = 2000, Legendary = 3000 }

-- Pages solved and pages in total per level. `solved` is { [riddle id] = true }.
function Book.progress(bank, solved)
	local out = {}
	for _, level in Book.LEVELS do
		out[level] = { solved = 0, total = 0 }
	end
	for _, q in bank do
		local p = out[q.level]
		if p then
			p.total += 1
			if solved[q.id] then
				p.solved += 1
			end
		end
	end
	return out
end

return Book
