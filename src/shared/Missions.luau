--!strict
-- 今日のおねがい：日本時間の日付ごとに3つ（毎日かわる）。1人でも達成できるものだけ
-- 進み具合はセーブの today（今日の成績）から数える。どの3つになるかは日付から決まるので、サーバーとクライアントで同じになる

export type Mission = { id: string, text: string, stat: string, target: number, from: number? }

local Season = require(script.Parent:WaitForChild("Season"))

local Missions = {}

Missions.Count = 3
Missions.Reward = 40 -- 1つあたりの報酬コイン
Missions.AllBonus = 60 -- 3つ全部受け取ったときの追加

Missions.Pool = {
	{ id = "sell5", text = "商品を5個売る", stat = "sold", target = 5 },
	{ id = "sell12", text = "商品を12個売る", stat = "sold", target = 12 },
	{ id = "earn150", text = "今日の売上を150コインにする", stat = "earned", target = 150 },
	{ id = "earn400", text = "今日の売上を400コインにする", stat = "earned", target = 400 },
	{ id = "order1", text = "お客さんの注文を1回かなえる", stat = "orders", target = 1 },
	{ id = "craft3", text = "在庫を3個作る", stat = "crafted", target = 3 },
	{ id = "craft8", text = "在庫を8個作る", stat = "crafted", target = 8 },
	{ id = "design1", text = "工房で新しいデザインを1つ保存する", stat = "designed", target = 1 },
	{ id = "shelf3", text = "陳列台に商品を3回並べる", stat = "shelved", target = 3 },
	{ id = "home1", text = "自宅にアイテムを1つ飾る", stat = "homed", target = 1 },
	-- from：その日（日本時間の通し日数）から出す。足した日より前の日のおねがいが変わらないように、新しい種類には必ずつける
	{ id = "exhibit1", text = "広場の作品コーナーに作品を飾る", stat = "exhibited", target = 1, from = 20791 }, -- 2026-12-04 から
	{ id = "hold1", text = "工房で作品を選んで手に持つ", stat = "held", target = 1, from = 20797 }, -- 2026-12-10 から
	{ id = "sit1", text = "ベンチかソファに座る（広場・店先・自宅）", stat = "sat", target = 1, from = 20798 }, -- 2026-12-11 から
	{ id = "restyle1", text = "自宅の模様替え画面で灯りかラグの色を変える", stat = "restyled", target = 1, from = 20799 }, -- 2026-12-12 から
	{ id = "template1", text = "工房の見本からデザインを1つ保存する", stat = "templated", target = 1, from = 20799 }, -- 2026-12-12 から
} :: { Mission }

Missions.ById = {} :: { [string]: Mission }
for _, mission in Missions.Pool do
	Missions.ById[mission.id] = mission
end

-- 日本時間の通し日数（DataService.AddToday と同じ区切り）
function Missions.Day(now: number): number
	return math.floor((now + 9 * 3600) / 86400)
end

-- お正月（1/1〜1/7）は報酬が多め。日付（通し日数）から決めるので、サーバーとクライアントで同じ
Missions.NewYearRate = 2

function Missions.IsNewYear(day: number): boolean
	local t = os.date("!*t", day * 86400) :: any
	return Season.IsActiveOn("newyear", t.month, t.day)
end

-- その日の1つあたりの報酬
function Missions.RewardOn(day: number): number
	return if Missions.IsNewYear(day) then Missions.Reward * Missions.NewYearRate else Missions.Reward
end

-- その日の3つ全部の追加
function Missions.AllBonusOn(day: number): number
	return if Missions.IsNewYear(day) then Missions.AllBonus * Missions.NewYearRate else Missions.AllBonus
end

-- 3日続けてぜんぶかなえると、3日目（6日目、9日目…）のボーナスにおまけ
Missions.StreakEvery = 3
Missions.StreakBonus = 100

-- 今つながっている連続日数（昨日か今日にぜんぶかなえていなければ0）
function Missions.CurrentStreak(profile: any, day: number): number
	local last = tonumber(profile.missionAllLastDay) or 0
	if last ~= day and last ~= day - 1 then
		return 0
	end
	return tonumber(profile.missionAllStreak) or 0
end

-- その日のおねがい（同じ種類は1日1つまで）
function Missions.ForDay(day: number): { Mission }
	local order = {}
	for _, mission in Missions.Pool do
		if not mission.from or day >= mission.from then
			table.insert(order, mission)
		end
	end
	local random = Random.new(day * 7919 + 17)
	for i = #order, 2, -1 do
		local j = random:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local picked = {}
	local usedStat = {}
	for _, mission in order do
		if not usedStat[mission.stat] then
			usedStat[mission.stat] = true
			table.insert(picked, mission)
			if #picked >= Missions.Count then
				break
			end
		end
	end
	return picked
end

function Missions.Progress(profile: any, mission: Mission, day: number): number
	local today = profile.today
	if type(today) ~= "table" or today.day ~= day then
		return 0
	end
	return tonumber(today[mission.stat]) or 0
end

function Missions.IsClaimed(profile: any, mission: Mission, day: number): boolean
	return profile.missionDay == day and type(profile.missionClaimed) == "table" and profile.missionClaimed[mission.id] == true
end

-- 3つぜんぶ受け取った日（その日の分がそろっていなければ nil）。お店めぐりの✨に使う
function Missions.AllDoneDay(profile: any): number?
	local day = tonumber(profile.missionDay)
	if not day or day <= 0 then
		return nil
	end
	for _, mission in Missions.ForDay(day) do
		if not Missions.IsClaimed(profile, mission, day) then
			return nil
		end
	end
	return day
end

-- 受け取れる数
function Missions.ClaimableCount(profile: any, day: number): number
	local n = 0
	for _, mission in Missions.ForDay(day) do
		if not Missions.IsClaimed(profile, mission, day) and Missions.Progress(profile, mission, day) >= mission.target then
			n += 1
		end
	end
	return n
end

return Missions
