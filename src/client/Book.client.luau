-- 📖 Riddle Book tile and window: one chapter per level with its progress and reward, and the riddles this player
-- has solved, with their answers. The server sends the book when the window opens (PlayerData.book).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HudBar = require(script.Parent:WaitForChild("HudBar"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local BROWN = Color3.fromRGB(90, 42, 0) -- small text on the yellow windows
local COLORS = { Easy = HudBar.GREEN, Medium = HudBar.BLUE, Hard = HudBar.PURPLE, Expert = HudBar.RED, Legendary = HudBar.RIM }

local tile, setBadge = HudBar.tile(HudBar.ICONS.Book, "Book", 3, Color3.fromRGB(230, 150, 40))
local sheet, show = HudBar.window("RiddleBook", "Riddle Book", 600, 620)

local function make(class, props)
	local i = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			i[k] = v
		end
	end
	i.Parent = props.Parent
	return i
end

local hint = make("TextLabel", {
	LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "Solve every riddle of a level to fill its chapter.",
	TextSize = 18, Font = HudBar.BODY_BOLD, TextColor3 = BROWN, TextWrapped = true, Parent = sheet,
})
local chaptersFrame = make("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = sheet })
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = chaptersFrame })
local pagesFrame = make("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = sheet })
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = pagesFrame })

local book, open = nil, nil -- the last book from the server, and the open chapter's level

local function clear(frame)
	for _, c in frame:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
end

local function drawPages()
	clear(pagesFrame)
	local chapter
	for _, c in book or {} do
		if c.level == open then
			chapter = c
		end
	end
	if not chapter then
		return
	end
	for i, page in chapter.pages do
		local card = make("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = pagesFrame })
		HudBar.paint(card, HudBar.CREAM, 12, 2)
		make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = card })
		make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
		make("TextLabel", {
			LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = page[1],
			TextSize = 18, Font = HudBar.BODY, TextColor3 = HudBar.INK, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
		})
		make("TextLabel", {
			LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "✔ " .. page[2],
			TextSize = 20, Font = HudBar.TITLE, TextColor3 = Color3.fromRGB(20, 140, 60), TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
		})
	end
	local hidden = chapter.total - chapter.solved
	if hidden > 0 then
		make("TextLabel", {
			LayoutOrder = #chapter.pages + 1, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
			Text = "❓ " .. hidden .. (hidden == 1 and " riddle" or " riddles") .. " still hidden", TextSize = 20, Font = HudBar.TITLE,
			TextColor3 = BROWN, Parent = pagesFrame,
		})
	end
end

local function draw()
	clear(chaptersFrame)
	if not book then
		hint.Text = "Your book couldn't load. Try again in a moment."
		return
	end
	hint.Text = "Solve every riddle of a level to fill its chapter."
	for i, c in book do
		local b = make("TextButton", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 58), Text = "", AutoButtonColor = true, Parent = chaptersFrame })
		HudBar.paint(b, COLORS[c.level] or HudBar.GREY, 14, 3)
		local name = HudBar.text(b, (c.level == open and "▼ " or "▶ ") .. c.level, 24)
		name.Position, name.Size, name.TextXAlignment = UDim2.fromOffset(14, 0), UDim2.new(0.4, 0, 1, 0), Enum.TextXAlignment.Left
		-- progress bar
		local track = make("Frame", { Position = UDim2.new(0.4, 0, 0.5, -12), Size = UDim2.new(0.3, 0, 0, 24), Parent = b })
		HudBar.paint(track, HudBar.INK, 12, 2)
		local fill = make("Frame", { Size = UDim2.fromScale(c.total > 0 and c.solved / c.total or 0, 1), BackgroundColor3 = HudBar.GOLD, BorderSizePixel = 0, Parent = track })
		make("UICorner", { CornerRadius = UDim.new(0, 12), Parent = fill })
		local count = HudBar.text(track, c.solved .. " / " .. c.total, 16)
		count.Size, count.ZIndex = UDim2.fromScale(1, 1), 2
		local reward = HudBar.text(b, if c.paid then "✔ Paid" else "🪙 " .. c.reward, 20, HudBar.GOLD)
		reward.AnchorPoint, reward.Position, reward.Size, reward.TextXAlignment = Vector2.new(1, 0), UDim2.new(1, -12, 0, 0), UDim2.new(0.28, 0, 1, 0), Enum.TextXAlignment.Right
		b.Activated:Connect(function()
			open = if open == c.level then nil else c.level
			draw()
		end)
	end
	drawPages()
end

Remotes.Book.OnClientEvent:Connect(function(chapters)
	book = chapters
	draw()
end)

tile.Activated:Connect(function()
	setBadge(false)
	show(true)
	Remotes.Book:FireServer()
end)

-- A new page solved at a table: a red "!" on the tile until the book is opened.
ReplicatedStorage:WaitForChild("RiddleEvent").OnClientEvent:Connect(function(_, _, _, _, note)
	if type(note) == "string" and note:find("New page", 1, true) then
		setBadge(true)
	end
end)
