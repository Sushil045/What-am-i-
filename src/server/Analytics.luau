-- Roblox analytics (Creator Hub > Analytics): the onboarding funnel, practice with Robo, and where coins come from
-- and go. Every call is wrapped so analytics can never break the game. Roblox records these only from a published
-- game's server; in Studio the calls just run.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")

local Analytics = {}
local steps = {} -- [player] = { [step] = true }: funnel steps already logged this session
local finished = {} -- [player] = true once they finished a match this session

local function log(method, ...)
	local ok, err = pcall(method, AnalyticsService, ...)
	if not ok then
		warn("Analytics:", err)
	end
end

local function real(player): boolean
	return typeof(player) == "Instance" and player:IsA("Player") -- Robo is a plain table
end

-- Onboarding funnel, once per step per session. Logging a step also completes the ones before it, so each is
-- logged only when the player really does it: 1 Joined, 2 Sat down, 3 Match started, 4 Match finished, 5 Second match.
function Analytics.step(player, step: number, name: string)
	if not real(player) then
		return
	end
	local done = steps[player] or {}
	steps[player] = done
	if not done[step] then
		done[step] = true
		log(AnalyticsService.LogOnboardingFunnelStepEvent, player, step, name)
	end
end

function Analytics.matchStarted(player)
	if finished[player] then
		Analytics.step(player, 5, "Second match")
	else
		Analytics.step(player, 3, "Match started")
	end
end

function Analytics.matchFinished(player)
	if real(player) then
		finished[player] = true
		Analytics.step(player, 4, "Match finished")
	end
end

function Analytics.custom(player, name: string, value: number?)
	if real(player) then
		log(AnalyticsService.LogCustomEvent, player, name, value or 1)
	end
end

-- Coins in (source) or out (sink). amount is always positive; balance is the player's coins after the change.
function Analytics.coins(player, source: boolean, amount: number, balance: number, transaction: Enum.AnalyticsEconomyTransactionType, sku: string?)
	if real(player) and amount > 0 then
		local flow = if source then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
		log(AnalyticsService.LogEconomyEvent, player, flow, "Coins", amount, math.max(balance, 0), transaction.Name, sku)
	end
end

Players.PlayerRemoving:Connect(function(player)
	steps[player], finished[player] = nil, nil
end)

return Analytics
