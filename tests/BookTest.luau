return function()
	local Book = require(game.ServerScriptService.Book)
	local bank = require(game.ServerScriptService.Bank)

	-- Progress counts only riddles in the bank, per level.
	local fixture = {
		{ id = "e1", level = "Easy", question = "q1", answers = { "a" } },
		{ id = "e2", level = "Easy", question = "q2", answers = { "b" } },
		{ id = "l1", level = "Legendary", question = "q3", answers = { "c" } },
	}
	local p = Book.progress(fixture, { e1 = true, l1 = true, gone = true })
	assert(p.Easy.solved == 1 and p.Easy.total == 2, "Easy progress")
	assert(p.Legendary.solved == 1 and p.Legendary.total == 1, "Legendary progress")
	assert(p.Medium.solved == 0 and p.Medium.total == 0, "empty level")
	for _, level in Book.LEVELS do
		assert(type(Book.REWARDS[level]) == "number", "reward for " .. level)
	end

	-- The real bank: every riddle needs a unique id (its book page), a known level, a question and an answer.
	local ids, questions = {}, {}
	for i, q in bank do
		local where = "bank row " .. i
		assert(type(q.id) == "string" and q.id ~= "" and not ids[q.id], where .. ": missing or repeated id")
		assert(Book.REWARDS[q.level], where .. ": unknown level " .. tostring(q.level))
		assert(type(q.question) == "string" and q.question ~= "" and not questions[q.question], where .. ": missing or repeated question")
		assert(type(q.answers) == "table" and type(q.answers[1]) == "string" and q.answers[1] ~= "", where .. ": no answer")
		ids[q.id], questions[q.question] = true, true
	end
	print("BookTest passed (" .. #bank .. " bank rows)")
end
