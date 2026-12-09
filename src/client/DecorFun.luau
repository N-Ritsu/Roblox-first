--!strict
-- 自宅で遊べる：飾ったアイテムに近づくと、ぴょんと跳ねて光る（見た目だけ。自分の画面の中だけで動く）

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Sounds = require(script.Parent:WaitForChild("Sounds"))

local DecorFun = {}

local TOUCH_RANGE = 3.5 -- この距離まで近づくと反応する
local COOLDOWN = 1.5 -- 同じアイテムが続けて反応しない時間
local BOUNCE_TIME = 0.45
local BOUNCE_HEIGHT = 1.2

local lastBounce: { [Model]: number } = {}
local bouncing: { [Model]: boolean } = {}
local wasNear: { [Model]: boolean } = {} -- 近づいた瞬間だけ反応させる（そばに立ち続けても跳ね続けない）

local function sparkle(model: Model)
	local _, size = model:GetBoundingBox()
	local holder = Instance.new("Part")
	holder.Name = "DecorSparkle"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(1, 1, 1)
	holder.CFrame = model:GetPivot() * CFrame.new(0, size.Y / 2, 0)
	local light = Instance.new("PointLight")
	light.Range = 8
	light.Brightness = 2
	light.Color = Color3.fromRGB(255, 230, 150)
	light.Parent = holder
	local particles = Instance.new("ParticleEmitter")
	particles.Rate = 0
	particles.Lifetime = NumberRange.new(0.5, 0.9)
	particles.Speed = NumberRange.new(3, 6)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Size = NumberSequence.new(0.35, 0)
	particles.Color = ColorSequence.new(Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 180, 220))
	particles.LightEmission = 1
	particles.Parent = holder
	holder.Parent = workspace
	particles:Emit(14)
	task.delay(1, function()
		holder:Destroy()
	end)
end

local function bounce(model: Model)
	if bouncing[model] then
		return
	end
	bouncing[model] = true
	lastBounce[model] = os.clock()
	local base = model:GetPivot()
	sparkle(model)
	Sounds.Play("click")
	local started = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - started) / BOUNCE_TIME
		if t >= 1 or not model.Parent then
			if model.Parent then
				model:PivotTo(base)
			end
			bouncing[model] = nil
			if connection then
				connection:Disconnect()
			end
			return
		end
		-- 上に跳ねて、少しだけ回る
		local height = math.sin(t * math.pi) * BOUNCE_HEIGHT
		model:PivotTo(base * CFrame.new(0, height, 0) * CFrame.Angles(0, math.sin(t * math.pi) * 0.4, 0))
	end)
end

-- 屋根の上の看板商品をゆっくり回す（見た目だけ）
local function spinFeatured(plots: Instance)
	local base: { [Model]: CFrame } = {}
	local angle = 0
	RunService.RenderStepped:Connect(function(dt)
		angle = (angle + dt * 0.8) % (2 * math.pi)
		for _, plot in plots:GetChildren() do
			local displays = plot:FindFirstChild("Displays")
			local item = displays and displays:FindFirstChild("Featured")
			if item and item:IsA("Model") then
				if not base[item] then
					base[item] = item:GetPivot()
				end
				item:PivotTo(base[item] * CFrame.new(0, math.sin(angle * 2) * 0.3, 0) * CFrame.Angles(0, angle, 0))
			end
		end
		for item in base do
			if not item.Parent then
				base[item] = nil
			end
		end
	end)
end

-- 自宅の灯りが「パーティー」なら、灯りの色をゆっくり虹色に変える。「キャンドル」なら明るさと色をゆらゆら揺らす（見た目だけ）
local function partyLights(plots: Instance)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local hue = (os.clock() * 0.15) % 1
			for _, plot in plots:GetChildren() do
				local home = plot:FindFirstChild("Home")
				local mode = home and home:GetAttribute("LightMode")
				if home and mode == "party" then
					local color = Color3.fromHSV(hue, 0.45, 1)
					for _, lamp in home:GetChildren() do
						if lamp.Name == "Lamp" and lamp:IsA("BasePart") then
							lamp.Color = color
							local light = lamp:FindFirstChildOfClass("PointLight")
							if light then
								light.Color = color
							end
						end
					end
				end
				if home then
					for i, lamp in home:GetChildren() do
						local light = (lamp.Name == "Lamp" or lamp.Name == "CandleFlame") and lamp:FindFirstChildOfClass("PointLight") -- ソファのキャンドルの火も揺らす
						if light then
							-- サーバーは明るさを変えないので、はじめの明るさを覚えておき、キャンドルをやめたら戻す
							local base = light:GetAttribute("BaseBrightness")
							if type(base) ~= "number" then
								base = light.Brightness
								light:SetAttribute("BaseBrightness", base)
							end
							if mode == "candle" then
								-- 2つの波を重ねて、ろうそくの炎のように不規則に揺らす（灯りごとに少しずらす）
								local t = os.clock() * 3 + i * 1.7
								local flicker = 0.5 + 0.3 * math.sin(t) + 0.2 * math.sin(t * 2.9 + 1.3)
								light.Brightness = (base :: number) * (0.7 + 0.45 * flicker)
								light.Color = Color3.fromRGB(255, 140, 55):Lerp(Color3.fromRGB(255, 190, 110), flicker)
							elseif light.Brightness ~= base then
								light.Brightness = base :: number
							end
						end
					end
				end
			end
		end
	end)
end

-- 夜の窓（見た目だけ・自分の画面の中だけ）：夜になるとお店の窓があたたかい色に光り、自宅の窓の外が夜空の色になる。お店の看板の上のライトも光る
-- 自宅の窓はサーバーが冬の空の色に塗るので、色は変えずに、窓のすぐ内側に夜空の板を重ねて濃さだけ変える
local NIGHT_SKY = Color3.fromRGB(25, 35, 80)
local WARM_GLOW = Color3.fromRGB(255, 205, 130)
local function nightFactor(clock: number): number
	if clock >= 19 or clock < 5 then
		return 1
	elseif clock >= 17.5 then
		return (clock - 17.5) / 1.5
	elseif clock < 6.5 then
		return 1 - (clock - 5) / 1.5
	end
	return 0
end

local function nightWindows(plots: Instance)
	local Lighting = game:GetService("Lighting")
	local panes: { [BasePart]: BasePart } = {}
	local paneFolder = Instance.new("Folder")
	paneFolder.Name = "NightWindowPanes"
	paneFolder.Parent = workspace
	local function makePane(window: BasePart, floor: BasePart): BasePart
		local right = window.CFrame.RightVector
		local inward = if (floor.Position - window.Position):Dot(right) > 0 then right else -right
		local part = Instance.new("Part")
		part.Name = "NightPane"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = NIGHT_SKY
		part.Size = Vector3.new(0.05, window.Size.Y, window.Size.Z)
		part.CFrame = window.CFrame + inward * 0.13 -- 窓（厚さ0.2）の内側の面のすぐ手前。冬の雪（0.3）より奥
		part.Transparency = 1
		part.Parent = paneFolder
		return part
	end
	-- お店の看板の上の小さなライト2つ（夜は電球が光り、看板を照らす）
	local signLamps: { [BasePart]: { BasePart } } = {}
	local function makeSignLamps(sign: BasePart): { BasePart }
		local bulbs = {}
		for _, x in { -5, 5 } do
			-- 看板の正面（-Z）の上のふちから手前へ出した腕と、その先の電球
			local arm = Instance.new("Part")
			arm.Name = "SignLampArm"
			arm.Anchored = true
			arm.CanCollide = false
			arm.CanQuery = false
			arm.CanTouch = false
			arm.Material = Enum.Material.Metal
			arm.Color = Color3.fromRGB(45, 45, 50)
			arm.Size = Vector3.new(0.15, 0.15, 1.2)
			arm.CFrame = sign.CFrame * CFrame.new(x, sign.Size.Y / 2 + 0.1, -sign.Size.Z / 2 - 0.6)
			arm.Parent = paneFolder
			local bulb = Instance.new("Part")
			bulb.Name = "SignLampBulb"
			bulb.Anchored = true
			bulb.CanCollide = false
			bulb.CanQuery = false
			bulb.CanTouch = false
			bulb.CastShadow = false
			bulb.Material = Enum.Material.SmoothPlastic
			bulb.Color = Color3.fromRGB(70, 70, 75)
			bulb.Size = Vector3.new(0.7, 0.3, 0.5)
			bulb.CFrame = sign.CFrame * CFrame.new(x, sign.Size.Y / 2 - 0.05, -sign.Size.Z / 2 - 1.2)
			local spot = Instance.new("SpotLight")
			spot.Face = Enum.NormalId.Back -- 看板の方（+Z）を照らす
			spot.Angle = 80
			spot.Range = 7
			spot.Brightness = 0
			spot.Color = WARM_GLOW
			spot.Parent = bulb
			bulb.Parent = paneFolder
			table.insert(bulbs, arm)
			table.insert(bulbs, bulb)
		end
		return bulbs
	end
	task.spawn(function()
		while true do
			local f = nightFactor(Lighting.ClockTime)
			for _, plot in plots:GetChildren() do
				local sign = plot:FindFirstChild("Sign")
				if sign and sign:IsA("BasePart") then
					local parts = signLamps[sign] or makeSignLamps(sign)
					signLamps[sign] = parts
					for _, part in parts do
						local spot = part:FindFirstChildOfClass("SpotLight")
						if spot then
							spot.Brightness = f * 2
							part.Color = Color3.fromRGB(70, 70, 75):Lerp(WARM_GLOW, f)
							part.Material = if f > 0.6 then Enum.Material.Neon else Enum.Material.SmoothPlastic
						end
					end
				end
			end
			for sign, parts in signLamps do
				if not sign.Parent then
					for _, part in parts do
						part:Destroy()
					end
					signLamps[sign] = nil
				end
			end
			for _, plot in plots:GetChildren() do
				-- お店の窓（ガラス）：はじめの色を覚えておき、夜はあたたかい色に。暗いあいだはネオンで光らせる
				for _, window in plot:GetChildren() do
					if window.Name == "Window" and window:IsA("BasePart") then
						local base = window:GetAttribute("DayColor")
						if typeof(base) ~= "Color3" then
							base = window.Color
							window:SetAttribute("DayColor", base)
							window:SetAttribute("DayMaterial", window.Material.Name)
						end
						window.Color = (base :: Color3):Lerp(WARM_GLOW, f)
						if f > 0.6 then
							window.Material = Enum.Material.Neon
						else
							local ok, material = pcall(function()
								return (Enum.Material :: any)[window:GetAttribute("DayMaterial")]
							end)
							window.Material = if ok and material then material else Enum.Material.Glass
						end
					end
				end
				-- 自宅の窓：窓のすぐ内側（部屋の真ん中の側）に夜空の板を重ねる
				local home = plot:FindFirstChild("Home")
				local floor = home and home:FindFirstChild("Floor")
				if home and floor and floor:IsA("BasePart") then
					for _, window in home:GetChildren() do
						if window.Name == "Window" and window:IsA("BasePart") then
							local pane = panes[window] or makePane(window, floor)
							panes[window] = pane
							pane.Transparency = 1 - f * 0.85
						end
					end
				end
			end
			-- 消えた窓の板を片付ける
			for window, pane in panes do
				if not window.Parent then
					pane:Destroy()
					panes[window] = nil
				end
			end
			task.wait(1)
		end
	end)
end

function DecorFun.Start()
	local player = Players.LocalPlayer
	local plots = workspace:WaitForChild("Plots")
	spinFeatured(plots)
	partyLights(plots)
	nightWindows(plots)
	while true do
		task.wait(0.15)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local position = root.Position
			for _, plot in plots:GetChildren() do
				local home = plot:FindFirstChild("Home")
				local decor = home and home:FindFirstChild("Decor")
				if decor then
					for _, item in decor:GetChildren() do
						if item:IsA("Model") and not bouncing[item] then
							local pivot = item:GetPivot().Position
							local flat = Vector3.new(pivot.X - position.X, 0, pivot.Z - position.Z).Magnitude
							local near = flat < TOUCH_RANGE and math.abs(pivot.Y - position.Y) < 6
							if near and not wasNear[item] and os.clock() - (lastBounce[item] or 0) > COOLDOWN then
								bounce(item)
							end
							wasNear[item] = near or nil
						end
					end
				end
			end
			-- 消えたアイテムの記録を片付ける
			for item in lastBounce do
				if not item.Parent then
					lastBounce[item] = nil
				end
			end
			for item in wasNear do
				if not item.Parent then
					wasNear[item] = nil
				end
			end
		end
	end
end

return DecorFun
