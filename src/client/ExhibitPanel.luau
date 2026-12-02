--!strict
-- 広場の「みんなの作品コーナー」：展示台に近づいて押すと、飾る作品を選ぶ画面が開く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local State = require(script.Parent:WaitForChild("State"))
local UI = require(script.Parent:WaitForChild("UI"))

local ExhibitPanel = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local panel: Frame
local list: ScrollingFrame
local currentIndex = 0
local currentMine = false
local busy = false

local function send(designId: string?)
	if busy then
		return
	end
	busy = true
	local setRemote = Net.Function("SetExhibit")
	local ok, result, message = pcall(function()
		return setRemote:InvokeServer(currentIndex, designId)
	end)
	busy = false
	if not ok then
		UI.Toast(playerGui, "通信に失敗しました", UI.Colors.Accent)
		return
	end
	UI.Toast(playerGui, tostring(message), if result then UI.Colors.Good else UI.Colors.Accent)
	if result then
		ExhibitPanel.Close()
	end
end

local function render()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if currentMine then
		local remove = UI.Button(list, "飾っている作品を片付ける", UI.Colors.Muted, { Size = UDim2.new(1, -12, 0, 34), LayoutOrder = 0 })
		remove.Activated:Connect(function()
			send(nil)
		end)
	end
	local profile = State.profile
	local ids = {}
	if profile then
		for id, design in profile.designs do
			if not design.boughtFrom then
				table.insert(ids, id)
			end
		end
	end
	table.sort(ids, function(a, b)
		return (tonumber(string.sub(a, 2)) or 0) < (tonumber(string.sub(b, 2)) or 0)
	end)
	for i, id in ids do
		local button = UI.Button(list, (profile :: any).designs[id].name, UI.Colors.Good, { Size = UDim2.new(1, -12, 0, 38), LayoutOrder = i })
		button.Activated:Connect(function()
			send(id)
		end)
	end
	if #ids == 0 then
		UI.Label(list, "まだ作品がありません。工房で作りましょう", { Size = UDim2.new(1, -12, 0, 34), LayoutOrder = 1 })
	end
end

function ExhibitPanel.Open(index: number, mine: boolean)
	UI.CloseOtherPanels(ExhibitPanel.Close)
	currentIndex = index
	currentMine = mine
	panel.Visible = true
	render()
end

function ExhibitPanel.Close()
	panel.Visible = false
end

-- ほかの人が飾っている台のプロンプトは隠し、自分の台は「飾り替える」にする
local function watchPedestal(pedestal: Instance)
	local prompt = pedestal:WaitForChild("ExhibitPrompt", 10)
	if not prompt or not prompt:IsA("ProximityPrompt") then
		return
	end
	local like = pedestal:WaitForChild("ExhibitLikePrompt", 10)
	local visit = pedestal:WaitForChild("ExhibitVisitPrompt", 10)
	local function refresh()
		local owner = pedestal:GetAttribute("OwnerUserId")
		prompt.Enabled = owner == nil or owner == player.UserId
		prompt.ActionText = if owner == player.UserId then "飾り替える" else "作品を飾る"
		-- いいねは、ほかの人の作品が飾られているときだけ
		if like and like:IsA("ProximityPrompt") then
			like.Enabled = owner ~= nil and owner ~= player.UserId
		end
		if visit and visit:IsA("ProximityPrompt") then
			visit.Enabled = owner ~= nil and owner ~= player.UserId
		end
	end
	pedestal:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
	refresh()
end

function ExhibitPanel.Start()
	UI.RegisterPanel(ExhibitPanel.Close)
	local gui = Instance.new("ScreenGui")
	gui.Name = "ExhibitPanel"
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
	constraint.MaxSize = Vector2.new(420, 440)
	constraint.Parent = panel
	UI.Label(panel, "作品コーナーに飾る", {
		Size = UDim2.new(1, -80, 0, 34),
		Position = UDim2.new(0, 16, 0, 8),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local close = UI.Button(panel, "×", UI.Colors.Accent, { Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(1, -50, 0, 6) })
	close.Activated:Connect(ExhibitPanel.Close)

	list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, -24, 1, -62)
	list.Position = UDim2.new(0, 12, 0, 50)
	list.BackgroundColor3 = UI.Colors.PanelDark
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	UI.Corner(list, 12)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = list
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = list
	list.Parent = panel

	Net.Event("ExhibitPick").OnClientEvent:Connect(function(index: number, mine: boolean)
		ExhibitPanel.Open(index, mine)
	end)

	local folder = workspace:WaitForChild("Exhibits")
	-- 飾られた作品をゆっくり回す（見た目だけ、各自の画面で）
	local base: { [Model]: CFrame } = {}
	local angle = 0
	RunService.RenderStepped:Connect(function(dt)
		angle = (angle + dt * 0.5) % (2 * math.pi)
		for _, item in folder:GetChildren() do
			if item.Name == "ExhibitItem" and item:IsA("Model") then
				if not base[item] then
					base[item] = item:GetPivot()
				end
				item:PivotTo(base[item] * CFrame.Angles(0, angle, 0))
			end
		end
		for item in base do
			if not item.Parent then
				base[item] = nil
			end
		end
	end)
	for _, child in folder:GetChildren() do
		if child:GetAttribute("ExhibitIndex") then
			task.spawn(watchPedestal, child)
		end
	end
	folder.ChildAdded:Connect(function(child)
		task.wait()
		if child:GetAttribute("ExhibitIndex") then
			watchPedestal(child)
		end
	end)
end

return ExhibitPanel
