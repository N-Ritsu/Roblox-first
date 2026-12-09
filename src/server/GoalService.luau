--!strict
-- 目標の報酬を受け取る

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Goals = require(Shared:WaitForChild("Goals"))
local Missions = require(Shared:WaitForChild("Missions"))
local Net = require(Shared:WaitForChild("Net"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local PlotService = require(script.Parent:WaitForChild("PlotService"))

local GoalService = {}

local function claim(player: Player, id: any): (boolean, string)
	local profile = DataService.Get(player)
	local goal = type(id) == "string" and Goals.ById[id] or nil
	if not profile or not goal then
		return false, "見つかりません"
	end
	if profile.goalsClaimed[goal.id] then
		return false, "もう受け取りました"
	end
	if not Goals.IsDone(goal, profile) then
		return false, "まだ達成していません"
	end
	profile.goalsClaimed[goal.id] = true
	DataService.AddCoins(player, goal.reward)
	return true, ("「%s」達成！ +%d コイン"):format(goal.text, goal.reward)
end

-- 今日のおねがいの報酬（3つ全部受け取ると追加でもう少し）
local function claimMission(player: Player, id: any): (boolean, string)
	local profile = DataService.Get(player)
	local mission = type(id) == "string" and Missions.ById[id] or nil
	if not profile or not mission then
		return false, "見つかりません"
	end
	local day = Missions.Day(os.time())
	local todays = Missions.ForDay(day)
	if not table.find(todays, mission) then
		return false, "今日のおねがいではありません"
	end
	if Missions.IsClaimed(profile, mission, day) then
		return false, "もう受け取りました"
	end
	if Missions.Progress(profile, mission, day) < mission.target then
		return false, "まだ達成していません"
	end
	if profile.missionDay ~= day then
		profile.missionDay = day
		profile.missionClaimed = {}
	end
	profile.missionClaimed[mission.id] = true
	profile.missionTotal = (tonumber(profile.missionTotal) or 0) + 1 -- 目標用
	local reward = Missions.RewardOn(day)
	local all = true
	local streakBonus = false
	for _, m in todays do
		if not profile.missionClaimed[m.id] then
			all = false
		end
	end
	if profile.missionAllLastDay == day then
		all = false -- 同じ日に2回数えない（おねがいの種類が増えた日などの念のため）
	end
	if all then
		reward += Missions.AllBonusOn(day)
		profile.missionAllDays = (tonumber(profile.missionAllDays) or 0) + 1 -- 目標用（全部そろうのは1日1回だけ）
		-- 連続日数（昨日もぜんぶかなえていれば続く）。3日ごとにおまけ
		local streak = if profile.missionAllLastDay == day - 1 then (tonumber(profile.missionAllStreak) or 0) + 1 else 1
		profile.missionAllStreak = streak
		profile.missionAllLastDay = day
		if streak % Missions.StreakEvery == 0 then
			reward += Missions.StreakBonus
			streakBonus = true
		end
		local plot = PlotService.Get(player)
		if plot then
			plot.model:SetAttribute("MissionsDoneDay", day) -- お店めぐりの一覧で✨
		end
	end
	DataService.AddCoins(player, reward)
	return true, if all
		then (if streakBonus
			then ("%d日続けてぜんぶかなえた！ +%d コイン（連続のおまけ込み）"):format(profile.missionAllStreak, reward)
			else ("今日のおねがいをぜんぶかなえた！ +%d コイン（ボーナス込み）"):format(reward))
		else ("「%s」達成！ +%d コイン"):format(mission.text, reward)
end

-- 今日のおねがい用：ベンチやソファ（座席）に座った回数
local function watchSitting(player: Player)
	local function onCharacter(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not humanoid or not humanoid:IsA("Humanoid") then
			return
		end
		humanoid.Seated:Connect(function(active: boolean, seat: Instance?)
			if not active or not seat or not seat:IsA("Seat") then
				return
			end
			local profile = DataService.Get(player)
			if profile then
				DataService.AddTodayStat(profile, "sat", 1)
				DataService.Changed(player)
			end
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

function GoalService.Start()
	Players.PlayerAdded:Connect(watchSitting)
	for _, player in Players:GetPlayers() do
		watchSitting(player)
	end
	Net.Function("ClaimMission").OnServerInvoke = function(player, id)
		local ok, a, b = pcall(claimMission, player, id)
		if not ok then
			warn("[GoalService] おねがいのエラー:", a)
			return false, "エラーが起きました"
		end
		return a, b
	end
	Net.Function("ClaimGoal").OnServerInvoke = function(player, id)
		local ok, a, b = pcall(claim, player, id)
		if not ok then
			warn("[GoalService] エラー:", a)
			return false, "エラーが起きました"
		end
		return a, b
	end
end

return GoalService
