--!strict
-- デイリーログインボーナス（日本時間の日付で1日1回、連続ログインで増える）と、初回ガイドの完了記録

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Season = require(Shared:WaitForChild("Season"))
local Missions = require(Shared:WaitForChild("Missions"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local DailyService = {}

DailyService.BaseReward = 30
DailyService.StreakStep = 15
DailyService.MaxStreakBonusDays = 6 -- 7日目以降は同じ額
DailyService.ChristmasBonus = 50 -- クリスマス（12/24〜25）のおまけ

local dailyEvent = Net.Event("DailyBonus")
local tutorialDoneEvent = Net.Event("TutorialDone")
local noticeEvent = Net.Event("Notice")

local function today(): number
	return math.floor((os.time() + 9 * 3600) / 86400) -- 日本時間の通し日数
end

function DailyService.RewardFor(streak: number): number
	return DailyService.BaseReward + math.min(streak - 1, DailyService.MaxStreakBonusDays) * DailyService.StreakStep
end

local function check(player: Player, profile: any)
	local day = today()
	local last = tonumber(profile.lastDaily) or 0
	if day <= last then
		return
	end
	local streak = if day == last + 1 then (tonumber(profile.dailyStreak) or 0) + 1 else 1
	local christmas = Season.IsActive("christmas")
	local reward = DailyService.RewardFor(streak) + (if christmas then DailyService.ChristmasBonus else 0)
	local tomorrow = DailyService.RewardFor(streak + 1) + (if Season.IsActiveTomorrow("christmas") then DailyService.ChristmasBonus else 0)
	profile.lastDaily = day
	profile.dailyStreak = streak
	DataService.AddCoins(player, reward)
	-- 初回プレイ時はガイドと重なるので、少し遅らせて出す
	task.delay(3, function()
		if player.Parent then
			dailyEvent:FireClient(player, streak, reward, tomorrow)
			if christmas then
				noticeEvent:FireClient(player, ("メリークリスマス！ ログインボーナスにおまけ +%d"):format(DailyService.ChristmasBonus))
			end
		end
	end)
	-- その日はじめて来た人に、今日のおねがいを知らせる（初めての人はガイドを優先して出さない）
	if profile.tutorialDone then
		task.delay(9, function()
			if player.Parent then
				-- お知らせは横幅が狭いので短く。中身は「目標」画面で見られる
				local text = ("今日のおねがいが%dつ届いたよ！「目標」画面を見てね"):format(#Missions.ForDay(day))
				if Missions.IsNewYear(day) then
					text = ("🎍お正月は今日のおねがいの報酬が%d倍！「目標」画面を見てね"):format(Missions.NewYearRate)
				end
				noticeEvent:FireClient(player, text)
			end
		end)
	end
end

function DailyService.Start()
	DataService.OnLoaded(check)
	tutorialDoneEvent.OnServerEvent:Connect(function(player)
		local profile = DataService.Get(player)
		if profile and not profile.tutorialDone then
			profile.tutorialDone = true
			DataService.Changed(player)
		end
	end)
	-- 日付をまたいで遊び続けている人にも渡す
	task.spawn(function()
		while true do
			task.wait(60)
			for _, player in game:GetService("Players"):GetPlayers() do
				local profile = DataService.Get(player)
				if profile then
					local ok, err = pcall(check, player, profile)
					if not ok then
						warn("[DailyService] エラー:", err)
					end
				end
			end
		end
	end)
end

return DailyService
