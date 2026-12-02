--!strict
-- 広場の「みんなの作品コーナー」：噴水のまわりの展示台6つに、各自1つまで自分の作品を飾れる
-- 飾っているのはサーバーにいる間だけ（セーブしない）。見た目だけで在庫は減らない

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local ItemBuilder = require(Shared:WaitForChild("ItemBuilder"))
local Build = require(script.Parent:WaitForChild("Build"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local TravelService = require(script.Parent:WaitForChild("TravelService"))

local ExhibitService = {}

ExhibitService.Count = 6
ExhibitService.Radius = 10.5 -- 噴水（半径8）と通行人の道（半径12〜）の間
ExhibitService.ItemSize = 3

type Slot = { player: Player, designId: string, model: Model }

local pedestals: { BasePart } = {}
local slots: { [number]: Slot } = {}
local lastUse: { [Player]: number } = {}
-- いいねした人の記録（このサーバーにいる間だけ）。キーは「作者の UserId:デザインID」で、飾り直しても同じ作品には1回まで
local likedBy: { [string]: { [number]: boolean } } = {}
-- 今日（日本時間）作品コーナーでもらったいいねの数（このサーバーの中だけ）。作者が抜けても今日の間は残す
type TodayEntry = { count: number, at: number, author: string, name: string }
local todayLikes: { [string]: TodayEntry } = {}
local todayDay = 0
local todayTopKey: string? = nil

local function currentDay(): number
	return math.floor((os.time() + 9 * 3600) / 86400) -- DataService.AddToday と同じ日付の区切り
end

-- 今日いちばんいいねされた作品（同じ数なら先にその数になった方）。なければ nil
function ExhibitService.TodayTop(): (TodayEntry?, string?)
	if todayDay ~= currentDay() then
		return nil, nil
	end
	local best: TodayEntry? = nil
	local bestKey: string? = nil
	for key, entry in todayLikes do
		if not best or entry.count > best.count or (entry.count == best.count and entry.at < best.at) then
			best, bestKey = entry, key
		end
	end
	return best, bestKey
end

local function slotOf(player: Player): number?
	for i, slot in slots do
		if slot.player == player then
			return i
		end
	end
	return nil
end

local function setLabel(index: number, text: string, top: boolean?)
	local pedestal = pedestals[index]
	local gui = pedestal:FindFirstChild("NameTag")
	local label = gui and gui:FindFirstChild("Text")
	if label and label:IsA("TextLabel") then
		-- 空いている台には案内を、うすい色で出す。今日の人気No.1は王冠と金色の札
		local empty = text == ""
		label.Text = if empty then "ここに作品を飾れます" elseif top then "👑 " .. text else text
		label.TextColor3 = if empty then Color3.fromRGB(150, 135, 120) else Color3.fromRGB(70, 55, 40)
		label.BackgroundColor3 = if top and not empty then Color3.fromRGB(255, 215, 90) else Color3.fromRGB(255, 250, 235)
		label.BackgroundTransparency = if empty then 0.5 else 0.15
	end
	-- 台のふちの金色の輪（今日の人気No.1のときだけ見える）
	local ring = pedestal.Parent and pedestal.Parent:FindFirstChild("TopRing" .. index)
	if ring and ring:IsA("BasePart") then
		ring.Transparency = if top and not empty then 0 else 1
	end
end

local function clear(index: number)
	local slot = slots[index]
	if slot then
		slot.model:Destroy()
		slots[index] = nil
	end
	local pedestal = pedestals[index]
	pedestal:SetAttribute("OwnerUserId", nil)
	local prompt = pedestal:FindFirstChild("ExhibitPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.ObjectText = "みんなの作品コーナー"
	end
	setLabel(index, "")
end

-- 名札の文字（いいねがあれば数も）
local function tagText(player: Player, design: any, designId: string): string
	local likers = likedBy[("%d:%s"):format(player.UserId, designId)]
	local count = 0
	for _ in likers or {} do
		count += 1
	end
	local text = ("%sさんの「%s」"):format(player.DisplayName, design.name) -- 名前は保存時にフィルター済み
	return if count > 0 then ("%s ♥%d"):format(text, count) else text
end

-- その作品が今日の人気No.1か（いいね2つ以上）
local function isTop(player: Player, designId: string): boolean
	local top, topKey = ExhibitService.TodayTop()
	return top ~= nil and top.count >= 2 and topKey == ("%d:%s"):format(player.UserId, designId)
end

-- 飾られている全部の台の名札を今の状態に（1位が入れかわったとき・日付が変わったとき）
local function refreshLabels()
	for index, slot in slots do
		local profile = DataService.Get(slot.player)
		local design = profile and profile.designs[slot.designId]
		if design then
			setLabel(index, tagText(slot.player, design, slot.designId), isTop(slot.player, slot.designId))
		end
	end
end

local function place(index: number, player: Player, design: any, designId: string)
	clear(index)
	local pedestal = pedestals[index]
	local model = ItemBuilder.BuildFitted(design, ExhibitService.ItemSize)
	model.Name = "ExhibitItem"
	model:PivotTo(pedestal.CFrame * CFrame.new(0, pedestal.Size.Y / 2 + 0.05, 0))
	model.Parent = pedestal.Parent
	slots[index] = { player = player, designId = designId, model = model }
	pedestal:SetAttribute("OwnerUserId", player.UserId)
	local prompt = pedestal:FindFirstChild("ExhibitPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.ObjectText = ("%s さんの作品"):format(player.DisplayName)
	end
	setLabel(index, tagText(player, design, designId), isTop(player, designId))
end

-- 飾る（designId が nil なら片付ける）
function ExhibitService.Set(player: Player, index: any, designId: any): (boolean, string)
	local now = os.clock()
	if now - (lastUse[player] or 0) < 1 then
		return false, "少し待ってからもう一度"
	end
	lastUse[player] = now
	if type(index) ~= "number" or index ~= math.floor(index) or index < 1 or index > ExhibitService.Count then
		return false, "その展示台は使えません"
	end
	local slot = slots[index]
	if slot and slot.player ~= player then
		return false, "ほかの人の作品が飾られています"
	end
	if designId == nil then
		if slot then
			clear(index)
			return true, "片付けました"
		end
		return false, "飾っている作品はありません"
	end
	local profile = DataService.Get(player)
	if not profile or type(designId) ~= "string" then
		return false, "データを読み込み中です"
	end
	local design = profile.designs[designId]
	if not design or design.boughtFrom then
		return false, "自分で作った作品だけ飾れます"
	end
	-- 1人1つまで：ほかの台に飾っていたら片付けてから
	local current = slotOf(player)
	if current and current ~= index then
		clear(current)
	end
	place(index, player, design, designId)
	DataService.AddTodayStat(profile, "exhibited", 1) -- 今日のおねがい用
	DataService.Changed(player)
	return true, "作品コーナーに飾りました！ サーバーにいる間、みんなが見られます"
end

function ExhibitService.Like(liker: Player, index: number)
	local slot = slots[index]
	if not slot then
		return
	end
	local noticeEvent = Net.Event("Notice")
	if slot.player == liker then
		noticeEvent:FireClient(liker, "自分の作品にはいいねできません")
		return
	end
	local key = ("%d:%s"):format(slot.player.UserId, slot.designId)
	local likers = likedBy[key] or {}
	likedBy[key] = likers
	if likers[liker.UserId] then
		noticeEvent:FireClient(liker, "この作品にはもういいねしました")
		return
	end
	local profile = DataService.Get(slot.player)
	if not profile then
		return
	end
	likers[liker.UserId] = true
	profile.exhibitLikes = (profile.exhibitLikes or 0) + 1
	DataService.Changed(slot.player)
	local design = profile.designs[slot.designId]
	-- 今日の数（日付が変わっていたら数え直す）
	local day = currentDay()
	if todayDay ~= day then
		todayDay = day
		todayLikes = {}
		todayTopKey = nil
	end
	local entry = todayLikes[key]
	if not entry then
		entry = { count = 0, at = 0, author = slot.player.DisplayName, name = if design then design.name else "作品" }
		todayLikes[key] = entry
	end
	entry.count += 1
	entry.at = os.clock()
	if design then
		entry.name = design.name
	end
	refreshLabels()
	noticeEvent:FireClient(liker, "いいねしました！")
	noticeEvent:FireClient(slot.player, ("%s さんが作品コーナーの「%s」にいいねしてくれた！"):format(liker.DisplayName, if design then design.name else "作品"))
	-- 今日の人気No.1が入れかわったら（いいね2つ以上から）、作者に知らせる。広場の掲示板にも出る
	local top, topKey = ExhibitService.TodayTop()
	if top and topKey and topKey ~= todayTopKey and top.count >= 2 then
		todayTopKey = topKey
		if topKey == key then
			noticeEvent:FireClient(slot.player, ("「%s」が今日の作品コーナーの人気No.1に！ 広場の掲示板にのりました"):format(entry.name))
			-- 目標用に、人気No.1になった日を数える（同じ日に何度入れかわっても1回）
			if (tonumber(profile.exhibitTopDay) or 0) ~= day then
				profile.exhibitTopDay = day
				profile.exhibitTopCount = (tonumber(profile.exhibitTopCount) or 0) + 1
				DataService.Changed(slot.player)
			end
		end
	end
end

local function buildPedestals(parent: Instance)
	for i = 1, ExhibitService.Count do
		local angle = (i - 0.5) / ExhibitService.Count * math.pi * 2 -- ベンチと同じ向き（店への通り道をよける）
		local position = Vector3.new(math.sin(angle) * ExhibitService.Radius, 0, math.cos(angle) * ExhibitService.Radius)
		local facing = CFrame.lookAt(position, Vector3.new(position.X * 2, 0, position.Z * 2)) -- 外側を向く
		Build.Part(parent, { Name = "ExhibitBase", Size = Vector3.new(3, 0.4, 3), CFrame = facing * CFrame.new(0, 0.6, 0), Color = Color3.fromRGB(120, 85, 60), Material = Enum.Material.Wood })
		local pedestal = Build.Part(parent, { Name = "Pedestal" .. i, Size = Vector3.new(2.4, 2.2, 2.4), CFrame = facing * CFrame.new(0, 1.9, 0), Color = Color3.fromRGB(240, 235, 225), Material = Enum.Material.Marble })
		pedestal:SetAttribute("ExhibitIndex", i)
		local ring = Build.Part(parent, { Name = "TopRing" .. i, Size = Vector3.new(0.25, 3, 3), CFrame = facing * CFrame.new(0, 2.85, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 205, 70), Material = Enum.Material.Neon, Shape = Enum.PartType.Cylinder, Transparency = 1, CanCollide = false })
		ring.CanQuery = false
		pedestals[i] = pedestal
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ExhibitPrompt"
		prompt.ActionText = "作品を飾る"
		prompt.ObjectText = "みんなの作品コーナー"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.Parent = pedestal
		local like = Instance.new("ProximityPrompt")
		like.Name = "ExhibitLikePrompt"
		like.ActionText = "いいね"
		like.ObjectText = "作品"
		like.HoldDuration = 0
		like.MaxActivationDistance = 10
		like.RequiresLineOfSight = false
		like.KeyboardKeyCode = Enum.KeyCode.F
		-- 出す・隠すは各自の画面で切り替える（ほかの人の作品が飾られているときだけ出す）。サーバーで切り替えると上書きし合うため
		like.UIOffset = Vector2.new(0, 60)
		like.Parent = pedestal
		local visit = Instance.new("ProximityPrompt")
		visit.Name = "ExhibitVisitPrompt"
		visit.ActionText = "作者のお店へ"
		visit.ObjectText = "作品"
		visit.HoldDuration = 0.3
		visit.MaxActivationDistance = 10
		visit.RequiresLineOfSight = false
		visit.KeyboardKeyCode = Enum.KeyCode.G
		visit.UIOffset = Vector2.new(0, 120)
		visit.Parent = pedestal
		-- 名札（台の上、作品より上）
		local gui = Instance.new("BillboardGui")
		gui.Name = "NameTag"
		gui.Size = UDim2.new(0, 190, 0, 26)
		gui.StudsOffset = Vector3.new(0, 1.1 + ExhibitService.ItemSize + 0.8, 0) -- 回っても作品にかからない高さ
		gui.MaxDistance = 60
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(255, 250, 235)
		label.BackgroundTransparency = 0.15
		label.TextColor3 = Color3.fromRGB(70, 55, 40)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.Text = "ここに作品を飾れます"
		label.TextColor3 = Color3.fromRGB(150, 135, 120)
		label.BackgroundTransparency = 0.5
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = label
		label.Parent = gui
		gui.Parent = pedestal
	end
end

function ExhibitService.Start()
	local folder = Instance.new("Folder")
	folder.Name = "Exhibits"
	buildPedestals(folder)
	folder.Parent = workspace

	local pickEvent = Net.Event("ExhibitPick")
	local setRemote = Net.Function("SetExhibit")
	for i, pedestal in pedestals do
		local prompt = pedestal:FindFirstChild("ExhibitPrompt") :: ProximityPrompt
		prompt.Triggered:Connect(function(player)
			local slot = slots[i]
			if slot and slot.player ~= player then
				return -- ほかの人の台（クライアント側でもプロンプトを隠している）
			end
			pickEvent:FireClient(player, i, slot ~= nil)
		end)
		local like = pedestal:FindFirstChild("ExhibitLikePrompt") :: ProximityPrompt
		local visit = pedestal:FindFirstChild("ExhibitVisitPrompt") :: ProximityPrompt
		visit.Triggered:Connect(function(player)
			local slot = slots[i]
			if not slot or slot.player == player then
				return
			end
			local ok, moved, message = pcall(TravelService.Travel, player, slot.player.UserId)
			if ok and not moved then
				Net.Event("Notice"):FireClient(player, message)
			elseif not ok then
				warn("[ExhibitService] ワープのエラー:", moved)
			end
		end)
		like.Triggered:Connect(function(player)
			local ok, err = pcall(ExhibitService.Like, player, i)
			if not ok then
				warn("[ExhibitService] いいねのエラー:", err)
			end
		end)
	end
	setRemote.OnServerInvoke = function(player, index, designId)
		local ok, result, message = pcall(ExhibitService.Set, player, index, designId)
		if not ok then
			warn("[ExhibitService] エラー:", result)
			return false, "うまくいきませんでした"
		end
		return result, message
	end
	-- 日付が変わったら王冠を外す（1分ごとに確かめる）
	task.spawn(function()
		while true do
			task.wait(60)
			local ok, err = pcall(refreshLabels)
			if not ok then
				warn("[ExhibitService] 名札のエラー:", err)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
		local index = slotOf(player)
		if index then
			clear(index)
		end
	end)
end

return ExhibitService
