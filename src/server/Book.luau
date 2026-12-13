-- The Riddle Book: every riddle a player has ever solved is a page. There are no levels, so the book is one chapter:
-- it is full once every riddle in the bank is solved, and a full book pays its reward once. PlayerData saves the pages.
local Book = {}

Book.CHAPTER = "Riddles" -- the one chapter's name, and its key in the saved bookPaid table
-- shortcut: provisional coin reward (the old five chapter rewards added up), tune it with the economy before release
Book.REWARD = 6750

-- Pages solved and pages in total. `solved` is { [riddle id] = true }; ids no longer in the bank don't count.
function Book.progress(bank, solved)
	local p = { solved = 0, total = #bank }
	for _, q in bank do
		if solved[q.id] then
			p.solved += 1
		end
	end
	return p
end

return Book
