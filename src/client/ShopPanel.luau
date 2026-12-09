--!strict
-- 「お店」画面：陳列台を増やす・壁と床の内装を選ぶ

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local ShopUpgrades = require(Shared:WaitForChild("ShopUpgrades"))
local Season = require(Shared:WaitForChild("Season"))
local Missions = require(Shared:WaitForChild("Missions"))
local State = require(script.Parent:WaitForChild("State"))
local UI = require(script.Parent:WaitForChild("UI"))

local ShopPanel = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local buySlotRemote = Net.Function("BuyShelfSlot")
local interiorRemote = Net.Function("SetInterior")
local featuredRemote = Net.Function("SetFeatured")
local sloganRemote = Net.Function("SetSlogan")
local flyerRemote = Net.Function("BuyFlyer")
local snowmanRemote = Net.Function("SetSnowman")
local flyerEnds = 0
local shopLog: { string } = {}
local render: () -> ()
local openSlogan: () -> () = function() end

local panel: Frame
local content: ScrollingFrame
local busy = false

local function invoke(remote: RemoteFunction, ...: any)
	if busy then
		return
	end
	busy = true
	local args = table.pack(...)
	local ok, result, message = pcall(function()
		return remote:InvokeServer(table.unpack(args, 1, args.n))
	end)
	busy = false
	if not ok then
		UI.Toast(playerGui, "通信に失敗しました", UI.Colors.Accent)
	else
		UI.Toast(playerGui, tostring(message), if result then UI.Colors.Good else UI.Colors.Accent)
	end
end

local function heading(text: string, order: number)
	UI.Label(content, text, {
		Size = UDim2.new(1, -12, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order,
	})
end

local function grid(order: number): Frame
	local frame = UI.Frame(content, {
		Size = UDim2.new(1, -12, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = order,
	})
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0, 140, 0, 40)
	layout.CellPadding = UDim2.new(0, 6, 0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	return frame
end

render = function()
	local profile = State.profile
	if not profile then
		return
	end
	for _, child in content:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	-- 今日の成績（日付が変わっていれば0として表示）
	local today = profile.today
	local day = math.floor((workspace:GetServerTimeNow() + 9 * 3600) / 86400)
	local isToday = type(today) == "table" and today.day == day
	local todayFrame = UI.Frame(content, {
		Size = UDim2.new(1, -12, 0, 54),
		BackgroundColor3 = Color3.fromRGB(255, 240, 190),
		LayoutOrder = -1,
	})
	UI.Corner(todayFrame, 8)
	UI.Label(
		todayFrame,
		("今日の成績　%d個売れた　売上 %d コイン　注文 %d回"):format(
			if isToday then today.sold else 0,
			if isToday then today.earned else 0,
			if isToday then today.orders else 0
		),
		{ Size = UDim2.new(1, -12, 0, 24), Position = UDim2.new(0, 6, 0, 3) }
	)
	-- 今日のおねがいの進み（受け取った数）
	local missions = Missions.ForDay(day)
	local claimedCount = 0
	for _, mission in missions do
		if Missions.IsClaimed(profile, mission, day) then
			claimedCount += 1
		end
	end
	UI.Label(
		todayFrame,
		if claimedCount >= #missions
			then "✨今日のおねがいをぜんぶかなえた！"
			else ("今日のおねがい %d/%d（「目標」画面で受け取れる）"):format(claimedCount, #missions),
		{ Size = UDim2.new(1, -12, 0, 22), Position = UDim2.new(0, 6, 0, 29), TextColor3 = Color3.fromRGB(200, 110, 30) }
	)

	local stars = math.clamp(1 + math.floor((profile.reputation or 0) / 25), 1, 5)
	heading(("お店の評判 %s%s"):format(string.rep("★", stars) .. string.rep("☆", 5 - stars), if stars < 5 then "（相場くらいの値段で売ると上がる）" else ""), 0)
	heading(("陳列台：%d / %d 台"):format(profile.shelfSlots, ShopUpgrades.BaseShelves + #ShopUpgrades.ShelfPrices), 1)
	local price = ShopUpgrades.NextShelfPrice(profile.shelfSlots)
	if price then
		local button = UI.Button(content, ("店頭に1台増やす（%d コイン）"):format(price), if profile.coins >= price then UI.Colors.Coin else UI.Colors.Muted, {
			Size = UDim2.new(1, -12, 0, 42),
			LayoutOrder = 2,
			TextColor3 = Color3.fromRGB(110, 70, 20),
		})
		button.Activated:Connect(function()
			invoke(buySlotRemote)
		end)
	else
		UI.Label(content, "陳列台はぜんぶ増やしました！", { Size = UDim2.new(1, -12, 0, 30), LayoutOrder = 2, TextColor3 = UI.Colors.Good })
	end

	-- チラシ
	local flyerLeft = math.max(0, math.floor(flyerEnds - os.clock()))
	local flyer = UI.Button(content, if flyerLeft > 0 then ("チラシ配布中（あと%d秒）"):format(flyerLeft) else "チラシを配る：3分間お客さんが増える（60）", if flyerLeft > 0 then UI.Colors.Muted else Color3.fromRGB(240, 150, 60), {
		Size = UDim2.new(1, -12, 0, 42),
		LayoutOrder = 3,
	})
	flyer.Activated:Connect(function()
		if flyerLeft <= 0 then
			invoke(flyerRemote)
		end
	end)

	-- 冬の間だけ：店の前の雪だるま（無料、置く・片付けるを切り替え）
	if Season.IsActive("winter") then
		local on = profile.shopSnowman == true
		local snowman = UI.Button(content, if on then "⛄ 店の前の雪だるまを片付ける" else "⛄ 店の前に雪だるまを置く（冬の間・無料）", if on then UI.Colors.Muted else Color3.fromRGB(110, 170, 230), {
			Size = UDim2.new(1, -12, 0, 42),
			LayoutOrder = 4,
		})
		snowman.Activated:Connect(function()
			invoke(snowmanRemote, not on)
		end)
	end

	-- 屋根の上の看板商品（自分で作ったデザインから）
	heading("屋根の上の看板商品（無料）", 90)
	local featuredGrid = grid(91)
	local noneCurrent = (profile.featured or "") == ""
	local none = UI.Button(featuredGrid, if noneCurrent then "なし ✓" else "なし", Color3.fromRGB(205, 150, 110), { LayoutOrder = 0 })
	if noneCurrent then
		UI.Stroke(none, UI.Colors.Good, 3)
	end
	none.Activated:Connect(function()
		if not noneCurrent then
			invoke(featuredRemote, "")
		end
	end)
	local ids = {}
	for id, design in profile.designs do
		if not design.boughtFrom then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		return (tonumber(string.sub(a, 2)) or 0) < (tonumber(string.sub(b, 2)) or 0)
	end)
	for j, id in ids do
		local isCurrent = profile.featured == id
		local name = profile.designs[id].name
		local button = UI.Button(featuredGrid, if isCurrent then name .. " ✓" else name, Color3.fromRGB(150, 110, 210), { LayoutOrder = j })
		if isCurrent then
			UI.Stroke(button, UI.Colors.Good, 3)
		end
		button.Activated:Connect(function()
			if not isCurrent then
				invoke(featuredRemote, id)
			end
		end)
	end

	-- お店の記録（一番下）
	heading("最近のお客さん", 100)
	if #shopLog == 0 then
		UI.Label(content, "まだ記録はありません", { Size = UDim2.new(1, -12, 0, 22), LayoutOrder = 101, TextColor3 = UI.Colors.Muted })
	end
	for i, line in shopLog do
		UI.Label(content, line, {
			Size = UDim2.new(1, -12, 0, 22),
			LayoutOrder = 100 + i,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end

	local sections = {
		{ kind = "wall", title = "壁の色", list = ShopUpgrades.Walls, current = profile.interior.wall },
		{ kind = "floor", title = "床", list = ShopUpgrades.Floors, current = profile.interior.floor },
		{ kind = "awning", title = "ひさしの色（店先のベンチ・冬の雪だるまのマフラーも同じ色）", list = ShopUpgrades.Awnings, current = profile.interior.awning or "Default" },
		{ kind = "sign", title = "看板の色", list = ShopUpgrades.Signs, current = profile.interior.sign or "Default" },
		{ kind = "front", title = "店先の飾り（入口の両わき・お客さんが少し増える）", list = ShopUpgrades.FrontDecors, current = profile.interior.front or "None" },
		{ kind = "homeWall", title = "自宅の壁（お店で買った色も使える）", list = ShopUpgrades.HomeWalls, current = profile.interior.homeWall or "Default" },
		{ kind = "homeFloor", title = "自宅の床", list = ShopUpgrades.HomeFloors, current = profile.interior.homeFloor or "Default" },
	}
	for i, section in sections do
		heading(section.title, 10 * i)
		local frame = grid(10 * i + 1)
		for j, entry in section.list do
			local owned = entry.price == 0 or profile.ownedInterior[ShopUpgrades.OwnedKind[section.kind] .. ":" .. entry.id] == true
			local isCurrent = section.current == entry.id
			local text = if isCurrent then entry.name .. " ✓" elseif owned then entry.name else ("%s %d"):format(entry.name, entry.price)
			local color = entry.color or Color3.fromRGB(205, 150, 110) -- ひさしの「はじめの色」は色なし
			local button = UI.Button(frame, text, color, { LayoutOrder = j })
			local luminance = color.R * 0.299 + color.G * 0.587 + color.B * 0.114
			button.TextColor3 = if luminance > 0.62 then UI.Colors.Text else Color3.new(1, 1, 1)
			if isCurrent then
				UI.Stroke(button, UI.Colors.Good, 3)
			end
			button.Activated:Connect(function()
				if not isCurrent then
					invoke(interiorRemote, section.kind, entry.id)
				end
			end)
		end
	end
end

function ShopPanel.Open()
	if not State.profile then
		UI.Toast(playerGui, "データを読み込み中です…")
		return
	end
	UI.CloseOtherPanels(ShopPanel.Close)
	panel.Visible = true
	openSlogan()
	render()
end

function ShopPanel.Close()
	panel.Visible = false
end

function ShopPanel.Start()
	UI.RegisterPanel(ShopPanel.Close)
	local gui = Instance.new("ScreenGui")
	gui.Name = "ShopPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 12
	gui.Parent = playerGui

	panel = UI.Frame(gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.9, 0.8),
		Visible = false,
	})
	UI.Corner(panel, 16)
	UI.Stroke(panel, nil, 3)
	local constraint = Instance.new("UISizeConstraint")
	constraint.MaxSize = Vector2.new(520, 540)
	constraint.Parent = panel

	UI.Label(panel, "お店の拡張・内装", {
		Size = UDim2.new(1, -80, 0, 34),
		Position = UDim2.new(0, 16, 0, 8),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local close = UI.Button(panel, "×", UI.Colors.Accent, { Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(1, -50, 0, 6) })
	close.Activated:Connect(ShopPanel.Close)

	content = Instance.new("ScrollingFrame")
	content.Size = UDim2.new(1, -24, 1, -112)
	content.Position = UDim2.new(0, 12, 0, 50)
	content.BackgroundColor3 = UI.Colors.PanelDark
	content.BorderSizePixel = 0
	content.ScrollBarThickness = 6
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.CanvasSize = UDim2.new()
	UI.Corner(content, 12)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = content
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.Parent = content
	content.Parent = panel

	-- キャッチコピー（一覧の作り直しで入力中の文字が消えないよう、一覧の外に置く）
	local sloganBox = Instance.new("TextBox")
	sloganBox.Size = UDim2.new(1, -130, 0, 40)
	sloganBox.Position = UDim2.new(0, 12, 1, -52)
	sloganBox.BackgroundColor3 = Color3.new(1, 1, 1)
	sloganBox.Font = UI.Font
	sloganBox.TextScaled = true
	sloganBox.TextColor3 = UI.Colors.Text
	sloganBox.PlaceholderText = "お店のキャッチコピー（20文字まで）"
	sloganBox.ClearTextOnFocus = false
	sloganBox.Text = ""
	UI.Corner(sloganBox, 10)
	UI.Stroke(sloganBox)
	sloganBox.Parent = panel
	local sloganButton = UI.Button(panel, "看板に出す", UI.Colors.Good, { Size = UDim2.new(0, 106, 0, 40), Position = UDim2.new(1, -118, 1, -52) })
	sloganButton.Activated:Connect(function()
		invoke(sloganRemote, sloganBox.Text)
	end)
	openSlogan = function()
		local profile = State.profile
		sloganBox.Text = if profile then profile.slogan or "" else ""
	end

	-- 画面左の「お店」ボタン（部品ボタンの下）
	local openButton = UI.SideButton(playerGui, "OpenShopPanel", "お店", Color3.fromRGB(150, 110, 210), Color3.fromRGB(100, 70, 150), 3)
	openButton.Activated:Connect(function()
		if panel.Visible then
			ShopPanel.Close()
		else
			ShopPanel.Open()
		end
	end)

	State.Changed:Connect(function()
		if panel.Visible then
			render()
		end
	end)
	Net.Event("ShopLog").OnClientEvent:Connect(function(list: { string })
		shopLog = list
		if panel.Visible then
			render()
		end
	end)
	Net.Event("FlyerUntil").OnClientEvent:Connect(function(seconds: number)
		flyerEnds = os.clock() + seconds
		if panel.Visible then
			render()
		end
	end)
	-- チラシの残り時間を1秒ごとに更新（終わった直後にも1回）
	task.spawn(function()
		local wasActive = false
		while true do
			task.wait(1)
			local isActive = flyerEnds > os.clock()
			if panel.Visible and (isActive or wasActive) then
				render()
			end
			wasActive = isActive
		end
	end)
end

return ShopPanel
