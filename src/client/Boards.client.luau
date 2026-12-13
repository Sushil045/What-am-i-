-- 🏆 Makes the Santa boards' Top 100 lists scrollable. A SurfaceGui in the workspace takes no mouse or touch input,
-- so each player gets a copy in PlayerGui, shown on the same panel (Adornee), with the workspace one hidden for this
-- player only. Leaderboard.luau keeps writing to the workspace board; the copy follows it every second.
local player = game:GetService("Players").LocalPlayer
local boards = workspace:WaitForChild("SantaDeck"):WaitForChild("Leaderboards")

for _, name in { "DailyBoard", "WeeklyBoard" } do
	local panel = boards:WaitForChild(name)
	local source = panel:WaitForChild("SurfaceGui")
	local copy = source:Clone()
	copy.Name, copy.Adornee, copy.ResetOnSpawn = name, panel, false
	copy.Parent = player:WaitForChild("PlayerGui")
	source.Enabled = false -- local change: the server's board stays as it is for everyone else
	task.spawn(function()
		while copy.Parent do
			copy.Reset.Text = source.Reset.Text
			for _, row in source.Rows:GetChildren() do
				local mine = row:IsA("Frame") and copy.Rows:FindFirstChild(row.Name)
				if mine then
					mine.Visible, mine.Player.Text, mine.Score.Text = row.Visible, row.Player.Text, row.Score.Text
				end
			end
			task.wait(1)
		end
	end)
end
