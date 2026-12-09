--!strict
-- 目標（実績）の一覧。達成すると報酬コインを受け取れる
-- progress はセーブデータから今の進み具合を数える（サーバーとクライアントの両方で使う）

local Catalog = require(script.Parent:WaitForChild("Catalog"))
local ShopUpgrades = require(script.Parent:WaitForChild("ShopUpgrades"))

-- season があると、その季節の間だけ一覧に出す（達成済み・受け取り済みならいつでも出す）
export type Goal = { id: string, text: string, target: number, reward: number, progress: (any) -> number, season: string? }

local function ownDesigns(profile: any): number
	local n = 0
	for _, design in profile.designs do
		if not design.boughtFrom then
			n += 1
		end
	end
	return n
end

local function paidUnlocks(profile: any): number
	local n = 0
	for kind, list in Catalog.Kinds do
		for _, entry in list do
			if entry.unlockPrice > 0 and profile.unlocks[kind] and profile.unlocks[kind][entry.id] then
				n += 1
			end
		end
	end
	return n
end

local function homeItems(profile: any): number
	local n = 0
	for _ in profile.home do
		n += 1
	end
	return n
end

local function sold(profile: any): number
	return profile.stats.sold
end
local function earned(profile: any): number
	return profile.stats.earned
end
local function streak(profile: any): number
	return profile.dailyStreak
end

-- 店先の飾りの種類：無料の植木鉢と、買った飾りの数（「なし」は数えない）
local function frontDecorCount(profile: any): number
	local n = 0
	for _, entry in ShopUpgrades.FrontDecors do
		if entry.id ~= "None" and (entry.price == 0 or (profile.ownedInterior and profile.ownedInterior["front:" .. entry.id])) then
			n += 1
		end
	end
	return n
end

local Goals = {}

Goals.List = {
	{ id = "design1", text = "アイテムをデザインする", target = 1, reward = 20, progress = ownDesigns },
	{ id = "template1", text = "工房の見本からデザインを保存する", target = 1, reward = 30, progress = function(p)
		return if type(p.templateSaves) == "number" then p.templateSaves else 0
	end },
	{ id = "sold1", text = "初めて商品を売る", target = 1, reward = 30, progress = sold },
	{ id = "sold10", text = "商品を10個売る", target = 10, reward = 60, progress = sold },
	{ id = "designs5", text = "デザインを5つ作る", target = 5, reward = 80, progress = ownDesigns },
	{ id = "unlock5", text = "部品を5つ解放する", target = 5, reward = 100, progress = paidUnlocks },
	{ id = "home5", text = "自宅にアイテムを5つ飾る", target = 5, reward = 80, progress = homeItems },
	{ id = "earned500", text = "売上を合計500コインにする", target = 500, reward = 100, progress = earned },
	{ id = "streak3", text = "3日連続でログインする", target = 3, reward = 100, progress = streak },
	{ id = "sold50", text = "商品を50個売る", target = 50, reward = 150, progress = sold },
	{ id = "shelves6", text = "陳列台を6台にする", target = 6, reward = 150, progress = function(p)
		return p.shelfSlots
	end },
	{ id = "template5", text = "工房の見本からデザインを5つ保存する", target = 5, reward = 100, progress = function(p)
		return if type(p.templateSaves) == "number" then p.templateSaves else 0
	end },
	{ id = "unlock15", text = "部品を15個解放する", target = 15, reward = 300, progress = paidUnlocks },
	{ id = "streak7", text = "7日連続でログインする", target = 7, reward = 300, progress = streak },
	{ id = "likes10", text = "自宅に「いいね」を10個もらう", target = 10, reward = 200, progress = function(p)
		return p.homeLikes
	end },
	{ id = "orders5", text = "お客さんの注文を5回かなえる", target = 5, reward = 150, progress = function(p)
		return p.ordersDone or 0
	end },
	{ id = "featured1", text = "屋根の上に看板商品を飾る", target = 1, reward = 30, progress = function(p)
		return if p.featured and p.featured ~= "" and p.designs[p.featured] then 1 else 0
	end },
	{ id = "front1", text = "店先の飾りを置く（「お店」画面）", target = 1, reward = 30, progress = function(p)
		local front = p.interior and p.interior.front
		return if type(front) == "string" and front ~= "None" then 1 else 0
	end },
	{ id = "rug1", text = "自宅のラグの色を変える（模様替え画面）", target = 1, reward = 30, progress = function(p)
		return if type(p.homeRug) == "string" and p.homeRug ~= "default" then 1 else 0
	end },
	{ id = "light1", text = "自宅の灯りを変える（模様替え画面）", target = 1, reward = 30, progress = function(p)
		return if type(p.homeLight) == "string" and p.homeLight ~= "normal" then 1 else 0
	end },
	{ id = "front4", text = "店先の飾りを4種類そろえる", target = 4, reward = 200, progress = function(p)
		return frontDecorCount(p)
	end },
	{ id = "front6", text = "店先の飾りを6種類そろえる", target = 6, reward = 300, progress = function(p)
		return frontDecorCount(p)
	end },
	{ id = "missions5", text = "今日のおねがいを5日ぶんぜんぶかなえる", target = 5, reward = 300, progress = function(p)
		return p.missionAllDays or 0
	end },
	{ id = "missionTotal30", text = "今日のおねがいを合計30個かなえる", target = 30, reward = 400, progress = function(p)
		-- 数え始める前のぶんは、ぜんぶかなえた日×3 で少なくとも数える
		return math.max(p.missionTotal or 0, (p.missionAllDays or 0) * 3)
	end },
	{ id = "missionTotal60", text = "今日のおねがいを合計60個かなえる", target = 60, reward = 600, progress = function(p)
		return math.max(p.missionTotal or 0, (p.missionAllDays or 0) * 3)
	end },
	{ id = "missionTotal100", text = "今日のおねがいを合計100個かなえる", target = 100, reward = 800, progress = function(p)
		return math.max(p.missionTotal or 0, (p.missionAllDays or 0) * 3)
	end },
	{ id = "orders20", text = "お客さんの注文を20回かなえる", target = 20, reward = 400, progress = function(p)
		return p.ordersDone or 0
	end },
	{ id = "template10", text = "工房の見本からデザインを10個保存する", target = 10, reward = 200, progress = function(p)
		return if type(p.templateSaves) == "number" then p.templateSaves else 0
	end },
	{ id = "likes50", text = "自宅に「いいね」を50個もらう", target = 50, reward = 500, progress = function(p)
		return p.homeLikes
	end },
	{ id = "exhibitLikes10", text = "作品コーナーで「いいね」を10個もらう", target = 10, reward = 200, progress = function(p)
		return p.exhibitLikes or 0
	end },
	{ id = "exhibitTop1", text = "作品コーナーで今日の人気No.1になる", target = 1, reward = 150, progress = function(p)
		return p.exhibitTopCount or 0
	end },
	{ id = "winter10", text = "冬の限定色を使った品を10個売る（冬の間）", target = 10, reward = 300, season = "winter", progress = function(p)
		return p.winterSold or 0
	end },
	{ id = "santa3", text = "サンタさんに3回売る（冬の間）", target = 3, reward = 200, season = "winter", progress = function(p)
		return p.santaSold or 0
	end },
	{ id = "valentine10", text = "バレンタインの限定色を使った品を10個売る（2/14まで）", target = 10, reward = 300, season = "valentine", progress = function(p)
		return p.valentineSold or 0
	end },
	{ id = "template20", text = "工房の見本からデザインを20個保存する", target = 20, reward = 400, progress = function(p)
		return if type(p.templateSaves) == "number" then p.templateSaves else 0
	end },
	{ id = "sold200", text = "商品を200個売る", target = 200, reward = 400, progress = sold },
	{ id = "earned5000", text = "売上を合計5000コインにする", target = 5000, reward = 500, progress = earned },
} :: { Goal }

Goals.ById = {} :: { [string]: Goal }
for _, goal in Goals.List do
	Goals.ById[goal.id] = goal
end

function Goals.IsDone(goal: Goal, profile: any): boolean
	return goal.progress(profile) >= goal.target
end

-- 受け取れる報酬の数
function Goals.ClaimableCount(profile: any): number
	local n = 0
	for _, goal in Goals.List do
		if not profile.goalsClaimed[goal.id] and Goals.IsDone(goal, profile) then
			n += 1
		end
	end
	return n
end

return Goals
