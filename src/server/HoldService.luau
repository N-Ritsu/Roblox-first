--!strict
-- 作ったアイテムを手に持って歩ける（見た目だけの道具。持ち物の数や在庫は変えない）
-- 工房で保存済みのデザインを選んで「手に持つ」→ 小さくしたモデルを道具（Tool）にして持ち物に入れる

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local ItemBuilder = require(Shared:WaitForChild("ItemBuilder"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local HoldService = {}

HoldService.ItemSize = 2.2 -- 持ったときの一番長い辺
HoldService.Cooldown = 1

local lastUse: { [Player]: number } = {}

-- 前に持たせたアイテムを片付ける（持ち物と手の両方）
local function removeHeld(player: Player)
	for _, container in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		if container then
			for _, child in container:GetChildren() do
				if child:IsA("Tool") and child:GetAttribute("HeldItem") then
					child:Destroy()
				end
			end
		end
	end
end

local function makeTool(player: Player, design: any): Tool
	local tool = Instance.new("Tool")
	tool.Name = design.name
	tool.ToolTip = if design.boughtFrom then "買った・もらったアイテム" else "自分で作ったアイテム"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("HeldItem", true)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.6, 0.6, 0.6)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.Massless = true
	handle.Parent = tool
	-- アイテムは手のすぐ前（少し上）に来るよう、持ち手の位置に中心を合わせる
	local model = ItemBuilder.BuildFitted(design, HoldService.ItemSize)
	local center = model:GetBoundingBox()
	local offset = center:Inverse() * model:GetPivot()
	model:PivotTo(handle.CFrame * CFrame.new(0, 0.3, -0.6) * offset)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.Massless = true
			part.CanCollide = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
		end
	end
	model.Parent = tool
	-- まわりの人に見えるよう、アイテムの上に小さな名札（名前はデザイン保存時にフィルター済み）
	local tag = Instance.new("BillboardGui")
	tag.Name = "HeldTag"
	tag.Size = UDim2.new(0, 180, 0, 26)
	tag.StudsOffset = Vector3.new(0, HoldService.ItemSize / 2 + 1, 0)
	tag.MaxDistance = 45
	tag.AlwaysOnTop = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(255, 250, 235)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.fromRGB(70, 55, 40)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	-- 買った・もらったものは作った人の名前を出す（持っている人の作品に見えないように）
	label.Text = if type(design.boughtFrom) == "string"
		then ("「%s」（作：%sさん）"):format(design.name, design.boughtFrom)
		else ("%sさんの「%s」"):format(player.DisplayName, design.name)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = label
	label.Parent = tag
	tag.Adornee = handle
	tag.Parent = handle
	return tool
end

function HoldService.Hold(player: Player, designId: any)
	local now = os.clock()
	if now - (lastUse[player] or 0) < HoldService.Cooldown then
		return
	end
	lastUse[player] = now
	local profile = DataService.Get(player)
	if not profile or type(designId) ~= "string" then
		return
	end
	local design = profile.designs[designId]
	if not design then
		return
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	removeHeld(player)
	local tool = makeTool(player, design)
	tool.Parent = backpack
	-- すぐ手に持たせる
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid:EquipTool(tool)
	end
	DataService.AddTodayStat(profile, "held", 1) -- 今日のおねがい用
	DataService.Changed(player)
end

function HoldService.Start()
	local holdEvent = Net.Event("HoldItem")
	holdEvent.OnServerEvent:Connect(function(player, designId)
		local ok, err = pcall(HoldService.Hold, player, designId)
		if not ok then
			warn("[HoldService] エラー:", err)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
	end)
end

return HoldService
