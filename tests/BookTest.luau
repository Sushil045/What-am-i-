return function()
	local Book = require(game.ServerScriptService.Book)
	local bank = require(game.ServerScriptService.Bank)

	-- Progress counts only riddles still in the bank.
	local fixture = {
		{ id = "r1", question = "q1", answers = { "a" } },
		{ id = "r2", question = "q2", answers = { "b" } },
		{ id = "r3", question = "q3", answers = { "c" } },
	}
	local p = Book.progress(fixture, { r1 = true, r3 = true, gone = true })
	assert(p.solved == 2 and p.total == 3, "progress counts bank riddles only")
	assert(Book.progress(fixture, {}).solved == 0, "empty book")
	assert(type(Book.REWARD) == "number" and type(Book.CHAPTER) == "string", "book reward and chapter name")

	-- The real bank: enough riddles for a match, and every riddle needs a unique id (its book page), a question and an answer.
	assert(#bank >= 10, "a match needs at least 10 riddles, the bank has " .. #bank)
	local ids, questions = {}, {}
	for i, q in bank do
		local where = "bank row " .. i
		assert(type(q.id) == "string" and q.id ~= "" and not ids[q.id], where .. ": missing or repeated id")
		assert(q.level == nil, where .. ": riddles have no level any more")
		assert(type(q.question) == "string" and q.question ~= "" and not questions[q.question], where .. ": missing or repeated question")
		assert(type(q.answers) == "table" and type(q.answers[1]) == "string" and q.answers[1] ~= "", where .. ": no answer")
		-- the 4 buttons: four different right answers, Common to Legendary, short enough for a button
		assert(#q.answers == 4 and q.decoys == nil, where .. ": needs exactly 4 answers and no decoys")
		local seen = {}
		for _, a in q.answers do
			assert(type(a) == "string" and a ~= "" and #a <= 20 and not seen[a:lower()], where .. ": empty, long or repeated answer " .. tostring(a))
			seen[a:lower()] = true
		end
		assert(type(q.trap) == "string" and q.trap ~= "" and #q.trap <= 20 and not seen[q.trap:lower()], where .. ": needs a trap that isn't one of its answers")
		ids[q.id], questions[q.question] = true, true
	end
	print("BookTest passed (" .. #bank .. " bank rows)")
end
