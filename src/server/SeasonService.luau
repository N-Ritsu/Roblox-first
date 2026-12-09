--!strict
-- 季節イベントの飾り（冬：広場に雪とツリー）。期間は1分ごとに判定する

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Season = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Season"))
local Build = require(script.Parent:WaitForChild("Build"))
local WorldService = require(script.Parent:WaitForChild("WorldService"))
local PlotService = require(script.Parent:WaitForChild("PlotService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local ShopService = require(script.Parent:WaitForChild("ShopService"))

local SeasonService = {}

local function buildTree(parent: Instance, position: Vector3)
	local tree = Instance.new("Model")
	tree.Name = "WinterTree"
	-- 幹
	Build.Part(tree, {
		Name = "Trunk",
		Size = Vector3.new(3, 1.6, 1.6),
		CFrame = CFrame.new(position + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(110, 70, 40),
		Material = Enum.Material.Wood,
		Shape = Enum.PartType.Cylinder,
	})
	-- 葉（円柱を小さくしながら重ねて円すいのように見せる）
	local layers = { { 9, 3 }, { 7, 6 }, { 5, 9 }, { 3, 11.5 } }
	for _, layer in layers do
		local diameter, height = layer[1], layer[2]
		Build.Part(tree, {
			Name = "Leaves",
			Size = Vector3.new(3, diameter, diameter),
			CFrame = CFrame.new(position + Vector3.new(0, height + 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(40, 130, 70),
			Material = Enum.Material.Grass,
			Shape = Enum.PartType.Cylinder,
		})
	end
	-- 飾りの玉
	local colors = { Color3.fromRGB(230, 50, 60), Color3.fromRGB(250, 210, 60), Color3.fromRGB(80, 150, 240), Color3.fromRGB(250, 250, 255) }
	local random = Random.new(7)
	for i = 1, 18 do
		local layer = layers[(i - 1) % #layers + 1]
		local angle = random:NextNumber() * math.pi * 2
		local radius = layer[1] / 2
		Build.Part(tree, {
			Name = "Ornament",
			Size = Vector3.new(0.7, 0.7, 0.7),
			CFrame = CFrame.new(position + Vector3.new(math.cos(angle) * radius, layer[2] + 1.5 + random:NextNumber(-1, 1), math.sin(angle) * radius)),
			Color = colors[(i - 1) % #colors + 1],
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			CanCollide = false,
		})
	end
	-- てっぺんの星
	local star = Build.Part(tree, {
		Name = "Star",
		Size = Vector3.new(1.6, 1.6, 1.6),
		CFrame = CFrame.new(position + Vector3.new(0, 15, 0)) * CFrame.Angles(0, 0, math.rad(45)),
		Color = Color3.fromRGB(255, 220, 80),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Range = 16
	light.Color = Color3.fromRGB(255, 220, 140)
	light.Parent = star
	tree.Parent = parent
end

local function buildSnow(parent: Instance)
	local cloud = Build.Part(parent, {
		Name = "SnowCloud",
		Size = Vector3.new(260, 1, 260),
		CFrame = CFrame.new(0, 70, 0),
		Transparency = 1,
		CanCollide = false,
	})
	cloud.CanQuery = false
	local snow = Instance.new("ParticleEmitter")
	snow.Color = ColorSequence.new(Color3.new(1, 1, 1))
	snow.LightEmission = 0.3
	snow.Size = NumberSequence.new(0.35)
	snow.Transparency = NumberSequence.new(0.1)
	snow.Speed = NumberRange.new(6, 9)
	snow.SpreadAngle = Vector2.new(10, 10)
	snow.Lifetime = NumberRange.new(9, 11)
	snow.Rate = 220
	snow.RotSpeed = NumberRange.new(-40, 40)
	snow.EmissionDirection = Enum.NormalId.Bottom
	snow.Parent = cloud
end

-- ツリーのまわりの雪だるまとプレゼント箱（position は地面の高さ）
local function buildExtras(parent: Instance, position: Vector3)
	local extras = Instance.new("Model")
	extras.Name = "WinterExtras"
	-- 通路をふさがないよう、広場の中心から見て横（外周に沿う向き）に雪だるまを置く
	local outward = Vector3.new(position.X, 0, position.Z)
	outward = if outward.Magnitude > 0 then outward.Unit else Vector3.new(0, 0, 1)
	local side = Vector3.new(-outward.Z, 0, outward.X)
	for _, sign in { -1, 1 } do
		local at = position + side * (7.5 * sign)
		local face = CFrame.lookAt(at, at - outward) -- 広場の中心を向く
		Build.Part(extras, { Name = "SnowBody", Size = Vector3.new(3.4, 3.4, 3.4), CFrame = face * CFrame.new(0, 1.6, 0), Color = Color3.fromRGB(250, 252, 255), Material = Enum.Material.Snow, Shape = Enum.PartType.Ball })
		Build.Part(extras, { Name = "SnowHead", Size = Vector3.new(2.3, 2.3, 2.3), CFrame = face * CFrame.new(0, 4.1, 0), Color = Color3.fromRGB(250, 252, 255), Material = Enum.Material.Snow, Shape = Enum.PartType.Ball })
		for _, x in { -0.4, 0.4 } do
			Build.Part(extras, { Name = "Eye", Size = Vector3.new(0.3, 0.3, 0.3), CFrame = face * CFrame.new(x, 4.4, -1.05), Color = Color3.fromRGB(30, 30, 35), Shape = Enum.PartType.Ball, CanCollide = false })
		end
		-- にんじんの鼻（前に向けた細い円柱）
		Build.Part(extras, { Name = "Nose", Size = Vector3.new(0.8, 0.3, 0.3), CFrame = face * CFrame.new(0, 4.1, -1.35) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(245, 140, 40), Shape = Enum.PartType.Cylinder, CanCollide = false })
		-- マフラー
		Build.Part(extras, { Name = "Scarf", Size = Vector3.new(0.5, 2.3, 2.3), CFrame = face * CFrame.new(0, 3.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = if sign < 0 then Color3.fromRGB(200, 40, 50) else Color3.fromRGB(40, 120, 70), Material = Enum.Material.Fabric, Shape = Enum.PartType.Cylinder, CanCollide = false })
	end
	-- プレゼント箱（ツリーの下）
	local giftColors = { Color3.fromRGB(200, 40, 55), Color3.fromRGB(60, 130, 220), Color3.fromRGB(250, 205, 70), Color3.fromRGB(40, 140, 80), Color3.fromRGB(170, 90, 210) }
	local random = Random.new(12)
	for i = 1, 5 do
		local angle = (i - 1) / 5 * math.pi * 2 + 0.4
		local size = random:NextNumber(1.2, 1.9)
		local cf = CFrame.new(position + Vector3.new(math.cos(angle) * 3.3, size / 2, math.sin(angle) * 3.3)) * CFrame.Angles(0, random:NextNumber(0, math.pi), 0)
		Build.Part(extras, { Name = "Gift", Size = Vector3.new(size, size, size), CFrame = cf, Color = giftColors[i], Material = Enum.Material.SmoothPlastic })
		Build.Part(extras, { Name = "Ribbon", Size = Vector3.new(size + 0.05, size + 0.05, 0.25), CFrame = cf, Color = Color3.fromRGB(250, 250, 250), Material = Enum.Material.SmoothPlastic, CanCollide = false })
		Build.Part(extras, { Name = "Ribbon", Size = Vector3.new(0.25, size + 0.05, size + 0.05), CFrame = cf, Color = Color3.fromRGB(250, 250, 250), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	end
	-- プレゼントを開ける場所（見えない箱。1日1回コインがもらえる）
	local giftSpot = Build.Part(extras, { Name = "GiftSpot", Size = Vector3.new(4, 2, 4), CFrame = CFrame.new(position + Vector3.new(0, 1, 0)), Transparency = 1, CanCollide = false })
	giftSpot.CanQuery = false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "WinterGiftPrompt"
	prompt.ActionText = "プレゼントを開ける"
	prompt.ObjectText = "ツリーの下（1日1回）"
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = giftSpot
	prompt.Triggered:Connect(function(player)
		local ok, err = pcall(SeasonService.OpenGift, player)
		if not ok then
			warn("[SeasonService] プレゼントのエラー:", err)
		end
	end)
	extras.Parent = parent
end

-- 店の屋根と、ひさしの上のふち（壁ぎわ）に積もった雪。位置は PlotService の屋根・ひさしに合わせる
-- ひさしの色の縞が見えなくならないよう、ひさしは壁ぎわの細い帯だけにする
local SNOW = Color3.fromRGB(248, 251, 255)
local function buildRoofSnow(parent: Instance)
	for _, plot in PlotService.All() do
		local origin = plot.origin
		Build.Part(parent, { Name = "RoofSnow", Size = Vector3.new(31.4, 0.5, 23.4), CFrame = origin * CFrame.new(0, 14.15, 6), Color = SNOW, Material = Enum.Material.Snow, CanCollide = false })
		Build.Part(parent, {
			Name = "AwningSnow",
			Size = Vector3.new(28.2, 0.3, 1.6),
			CFrame = origin * CFrame.new(0, 11.5, -6.6) * CFrame.Angles(math.rad(-20), 0, 0) * CFrame.new(0, 0.3, 1.7),
			Color = SNOW,
			Material = Enum.Material.Snow,
			CanCollide = false,
		})
		-- 店の前の歩道（幅30・奥行11.5、上面の高さ0.6）の左右と手前の端にうっすら積もった雪。真ん中は歩けるようにあけておく
		local edges = {
			{ Vector3.new(1.4, 0.12, 11.5), CFrame.new(-14.3, 0.66, -10.75) },
			{ Vector3.new(1.4, 0.12, 11.5), CFrame.new(14.3, 0.66, -10.75) },
			{ Vector3.new(27.2, 0.12, 1), CFrame.new(0, 0.66, -16) },
		}
		for _, edge in edges do
			local strip = Build.Part(parent, { Name = "SidewalkSnow", Size = edge[1], CFrame = origin * edge[2], Color = SNOW, Material = Enum.Material.Snow, Transparency = 0.15, CanCollide = false })
			strip.CanQuery = false
		end
		-- 入口の上（正面の壁の上の部分、ひさしの下）にリース。緑の玉を輪に並べ、赤い実とリボン
		local wreathCenter = origin * CFrame.new(0, 10.95, -5.25)
		for i = 1, 12 do
			local angle = i / 12 * math.pi * 2
			Build.Part(parent, { Name = "Wreath", Size = Vector3.new(0.6, 0.6, 0.6), CFrame = wreathCenter * CFrame.new(math.cos(angle) * 0.75, math.sin(angle) * 0.75, 0), Color = Color3.fromRGB(35, 115, 60), Material = Enum.Material.Grass, Shape = Enum.PartType.Ball, CanCollide = false })
		end
		for _, a in { 0.5, 1.6, 2.6 } do
			Build.Part(parent, { Name = "WreathBerry", Size = Vector3.new(0.3, 0.3, 0.3), CFrame = wreathCenter * CFrame.new(math.cos(a) * 0.75, math.sin(a) * 0.75, -0.3), Color = Color3.fromRGB(210, 30, 45), Material = Enum.Material.SmoothPlastic, Shape = Enum.PartType.Ball, CanCollide = false })
		end
		for _, sign in { -1, 1 } do
			Build.Part(parent, { Name = "WreathBow", Size = Vector3.new(0.5, 0.35, 0.15), CFrame = wreathCenter * CFrame.new(0.25 * sign, -0.8, -0.35) * CFrame.Angles(0, 0, math.rad(20 * sign)), Color = Color3.fromRGB(200, 25, 40), Material = Enum.Material.Fabric, CanCollide = false })
		end
	end
end

-- お正月の門松（ランキング掲示板の手前に左右1つずつ）
local function buildKadomatsu(parent: Instance, position: Vector3)
	local model = Instance.new("Model")
	model.Name = "Kadomatsu"
	local bamboo = Color3.fromRGB(90, 160, 80)
	local up = CFrame.Angles(0, 0, math.rad(90)) -- 円柱を縦に
	-- 台（わらを巻いた鉢）
	Build.Part(model, { Name = "Pot", Size = Vector3.new(2, 2.6, 2.6), CFrame = CFrame.new(position + Vector3.new(0, 1, 0)) * up, Color = Color3.fromRGB(200, 165, 100), Material = Enum.Material.Fabric, Shape = Enum.PartType.Cylinder })
	-- 竹3本（高さちがい）
	local stalks = { { 0, -0.45, 4.6 }, { -0.45, 0.35, 3.8 }, { 0.45, 0.35, 3.2 } }
	for _, s in stalks do
		local height = s[3]
		Build.Part(model, { Name = "Bamboo", Size = Vector3.new(height, 0.7, 0.7), CFrame = CFrame.new(position + Vector3.new(s[1], 2 + height / 2, s[2])) * up, Color = bamboo, Material = Enum.Material.SmoothPlastic, Shape = Enum.PartType.Cylinder })
		-- 切り口（明るい色のふた）
		Build.Part(model, { Name = "Cut", Size = Vector3.new(0.1, 0.72, 0.72), CFrame = CFrame.new(position + Vector3.new(s[1], 2 + height + 0.05, s[2])) * up, Color = Color3.fromRGB(230, 220, 150), Material = Enum.Material.SmoothPlastic, Shape = Enum.PartType.Cylinder, CanCollide = false })
	end
	-- 松の葉と、赤い実
	for i = 1, 4 do
		local angle = i / 4 * math.pi * 2
		Build.Part(model, { Name = "Pine", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(position + Vector3.new(math.cos(angle) * 1.1, 2.4, math.sin(angle) * 1.1)), Color = Color3.fromRGB(40, 110, 55), Material = Enum.Material.Grass, Shape = Enum.PartType.Ball, CanCollide = false })
	end
	Build.Part(model, { Name = "Berry", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = CFrame.new(position + Vector3.new(1.2, 2.9, 0)), Color = Color3.fromRGB(210, 30, 40), Shape = Enum.PartType.Ball, CanCollide = false })
	model.Parent = parent
end

local newYearDecor: Folder? = nil
local function setNewYear(active: boolean)
	if active and not newYearDecor then
		local folder = Instance.new("Folder")
		folder.Name = "NewYearDecor"
		local spot = WorldService.SpotPosition(WorldService.RankingSpot, 18.5) + Vector3.new(0, 0.4, 0) -- 掲示板（半径22）の手前
		local outward = Vector3.new(spot.X, 0, spot.Z).Unit
		local side = Vector3.new(-outward.Z, 0, outward.X)
		for _, sign in { -1, 1 } do
			buildKadomatsu(folder, spot + side * (5 * sign))
		end
		folder.Parent = workspace
		newYearDecor = folder
	elseif not active and newYearDecor then
		newYearDecor:Destroy()
		newYearDecor = nil
	end
end

-- バレンタインの飾り（冬のツリーと同じ場所に、大きなハートと小さなハート）
local valentineDecor: Folder? = nil
local function buildHeart(parent: Instance, center: CFrame, size: number, color: Color3)
	-- 45°回した正方形の上の2辺に、辺と同じ太さの球をのせるとハートになる
	Build.Part(parent, { Name = "Heart", Size = Vector3.new(size, size, size * 0.3), CFrame = center * CFrame.Angles(0, 0, math.rad(45)), Color = color, Material = Enum.Material.SmoothPlastic, CanCollide = false })
	local d = size * math.sqrt(2) / 4
	for _, sign in { -1, 1 } do
		Build.Part(parent, { Name = "Heart", Size = Vector3.new(size, size, size), CFrame = center * CFrame.new(d * sign, d, 0), Color = color, Material = Enum.Material.SmoothPlastic, Shape = Enum.PartType.Ball, CanCollide = false })
	end
end

local function setValentine(active: boolean)
	if active and not valentineDecor then
		local folder = Instance.new("Folder")
		folder.Name = "ValentineDecor"
		local spot = WorldService.SpotPosition(WorldService.SeasonSpot, 22) + Vector3.new(0, 0.4, 0)
		local face = CFrame.lookAt(spot, Vector3.new(0, spot.Y, 0)) -- 広場の中心を向く
		Build.Part(folder, { Name = "HeartPole", Size = Vector3.new(3.4, 0.8, 0.8), CFrame = face * CFrame.new(0, 1.7, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(250, 245, 240), Material = Enum.Material.Marble, Shape = Enum.PartType.Cylinder })
		buildHeart(folder, face * CFrame.new(0, 6.6, 0), 5, Color3.fromRGB(240, 85, 140))
		local glow = Build.Part(folder, { Name = "HeartGlow", Size = Vector3.new(1, 1, 1), CFrame = face * CFrame.new(0, 7, -2), Transparency = 1, CanCollide = false })
		glow.CanQuery = false
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 140, 190)
		light.Range = 18
		light.Brightness = 1.5
		light.Parent = glow
		-- 左右に小さなハート
		for _, sign in { -1, 1 } do
			buildHeart(folder, face * CFrame.new(5.5 * sign, 2.2, 0), 1.6, Color3.fromRGB(250, 170, 200))
		end
		folder.Parent = workspace
		valentineDecor = folder
		WorldService.SetLampColor(Color3.fromRGB(255, 170, 210), Color3.fromRGB(255, 150, 200))
	elseif not active and valentineDecor then
		valentineDecor:Destroy()
		valentineDecor = nil
		WorldService.SetLampColor(nil, nil)
	end
end

-- 春の飾り（冬のツリーと同じ場所に、さくらの木と舞う花びら）
local springDecor: Folder? = nil
local function setSpring(active: boolean)
	if active and not springDecor then
		local folder = Instance.new("Folder")
		folder.Name = "SpringDecor"
		local spot = WorldService.SpotPosition(WorldService.SeasonSpot, 22) + Vector3.new(0, 0.4, 0)
		Build.Part(folder, { Name = "Trunk", Size = Vector3.new(7, 1.6, 1.6), CFrame = CFrame.new(spot + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(110, 75, 55), Material = Enum.Material.Wood, Shape = Enum.PartType.Cylinder })
		-- 枝のかわりに、花のかたまり（大小の球）
		local random = Random.new(3)
		local blossoms = { { 0, 8.5, 0, 7 }, { -3, 7.5, 1, 4.5 }, { 3, 7.5, -1, 4.5 }, { 1, 10.5, 1.5, 4 }, { -1.5, 9.5, -2, 4 } }
		for _, b in blossoms do
			local tint = Color3.fromRGB(250, 190 + random:NextInteger(-10, 10), 210 + random:NextInteger(-10, 10))
			Build.Part(folder, { Name = "Blossom", Size = Vector3.new(b[4], b[4], b[4]), CFrame = CFrame.new(spot + Vector3.new(b[1], b[2], b[3])), Color = tint, Material = Enum.Material.Grass, Shape = Enum.PartType.Ball, CanCollide = false })
		end
		-- 舞う花びら（木のまわりだけ）
		local emitterPart = Build.Part(folder, { Name = "PetalCloud", Size = Vector3.new(10, 1, 10), CFrame = CFrame.new(spot + Vector3.new(0, 10, 0)), Transparency = 1, CanCollide = false })
		emitterPart.CanQuery = false
		local petals = Instance.new("ParticleEmitter")
		petals.Color = ColorSequence.new(Color3.fromRGB(255, 200, 220))
		petals.LightEmission = 0.2
		petals.Size = NumberSequence.new(0.25)
		petals.Speed = NumberRange.new(1, 2)
		petals.Acceleration = Vector3.new(0.6, -1.2, 0.3)
		petals.Lifetime = NumberRange.new(6, 8)
		petals.Rate = 12
		petals.Rotation = NumberRange.new(0, 360)
		petals.RotSpeed = NumberRange.new(-90, 90)
		petals.SpreadAngle = Vector2.new(60, 60)
		petals.EmissionDirection = Enum.NormalId.Bottom
		petals.Parent = emitterPart
		folder.Parent = workspace
		springDecor = folder
	elseif not active and springDecor then
		springDecor:Destroy()
		springDecor = nil
	end
end

-- 自宅の窓の外に降る雪（窓のすぐ内側から下へ短く降らせて、窓の高さの中だけに見せる）と、冬の夕方の空の色
local WINTER_WINDOW = Color3.fromRGB(150, 180, 225)
local function setHomeWindows(parent: Instance?, active: boolean)
	for _, plot in PlotService.All() do
		local home = plot.model:FindFirstChild("Home")
		if not home then
			continue
		end
		local center = (plot.origin * PlotService.HomeOffset).Position
		for _, window in home:GetChildren() do
			if window.Name ~= "Window" or not window:IsA("BasePart") then
				continue
			end
			if window:GetAttribute("DefaultColor") == nil then
				window:SetAttribute("DefaultColor", window.Color)
			end
			local default = window:GetAttribute("DefaultColor")
			window.Color = if active then WINTER_WINDOW elseif typeof(default) == "Color3" then default else window.Color
			if active and parent then
				local right = window.CFrame.RightVector
				local inward = if (center - window.Position):Dot(right) > 0 then right else -right
				local snow = Build.Part(parent, {
					Name = "WindowSnow",
					Size = Vector3.new(0.05, 0.2, window.Size.Z - 0.6),
					CFrame = window.CFrame * CFrame.new(0, window.Size.Y / 2 - 0.2, 0) + inward * 0.3,
					Transparency = 1,
					CanCollide = false,
				})
				snow.CanQuery = false
				local emitter = Instance.new("ParticleEmitter")
				emitter.Color = ColorSequence.new(Color3.new(1, 1, 1))
				emitter.LightEmission = 0.3
				emitter.Size = NumberSequence.new(0.14)
				emitter.Speed = NumberRange.new(3.5, 4.5)
				emitter.Lifetime = NumberRange.new(1, 1.1) -- 約4.5スタッド＝窓の高さ（5）の中で消える
				emitter.Rate = 25
				emitter.EmissionDirection = Enum.NormalId.Bottom
				emitter.Parent = snow
				-- 窓の下のふちに積もった雪
				Build.Part(parent, {
					Name = "WindowSill",
					Size = Vector3.new(0.3, 0.35, window.Size.Z),
					CFrame = window.CFrame * CFrame.new(0, -window.Size.Y / 2 + 0.18, 0) + inward * 0.2,
					Color = Color3.fromRGB(248, 251, 255),
					Material = Enum.Material.Snow,
					CanCollide = false,
				})
			end
		end
		-- 窓わくの植木鉢の上にも小さな雪
		if active and parent then
			for _, plant in home:GetChildren() do
				if plant.Name == "SillPlant" and plant:IsA("BasePart") then
					Build.Part(parent, {
						Name = "SillPlantSnow",
						Size = Vector3.new(0.4, 0.4, 0.4),
						CFrame = plant.CFrame * CFrame.new(0, plant.Size.Y / 2 - 0.05, 0),
						Color = Color3.fromRGB(248, 251, 255),
						Material = Enum.Material.Snow,
						Shape = Enum.PartType.Ball,
						CanCollide = false,
					})
				end
			end
		end
	end
end

local decor: Folder? = nil

local function setDecor(active: boolean)
	if active and not decor then
		local folder = Instance.new("Folder")
		folder.Name = "WinterDecor"
		local spot = WorldService.SpotPosition(WorldService.SeasonSpot, 22) + Vector3.new(0, 0.4, 0) -- ベンチを置いていない外周の場所
		buildTree(folder, spot)
		buildExtras(folder, spot)
		buildRoofSnow(folder)
		setHomeWindows(folder, true)
		buildSnow(folder)
		folder.Parent = workspace
		decor = folder
		WorldService.SetLampColor(Color3.fromRGB(225, 240, 255), Color3.fromRGB(215, 230, 255)) -- 雪の夜のような青白い灯り
	elseif not active and decor then
		decor:Destroy()
		decor = nil
		setHomeWindows(nil, false)
		WorldService.SetLampColor(nil, nil)
	end
end

-- クリスマス（12/24〜25）の間、ツリーの飾り玉と星をきらめかせる
local function twinkle(random: Random)
	local folder = decor
	local tree = folder and folder:FindFirstChild("WinterTree")
	if not tree then
		return
	end
	for _, part in tree:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Ornament" then
			part.Transparency = if random:NextNumber() < 0.35 then 0.6 else 0
		elseif part:IsA("BasePart") and part.Name == "Star" then
			local light = part:FindFirstChildOfClass("PointLight")
			if light then
				light.Brightness = random:NextNumber(1, 3)
			end
		end
	end
end

local function stopTwinkle()
	local tree = decor and decor:FindFirstChild("WinterTree")
	if not tree then
		return
	end
	for _, part in tree:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Ornament" then
			part.Transparency = 0
		elseif part:IsA("BasePart") and part.Name == "Star" then
			local light = part:FindFirstChildOfClass("PointLight")
			if light then
				light.Brightness = 1
			end
		end
	end
end

-- 大みそか（12/31）は、ツリーの星の上に「新年まであと○時間○分」
local function updateCountdown()
	local tree = decor and decor:FindFirstChild("WinterTree")
	local star = tree and tree:FindFirstChild("Star")
	if not star then
		return
	end
	local board = star:FindFirstChild("Countdown")
	if not Season.IsActive("omisoka") then
		if board then
			board:Destroy()
		end
		return
	end
	local label: TextLabel
	if board then
		label = board:FindFirstChild("Text") :: TextLabel
	else
		local gui = Instance.new("BillboardGui")
		gui.Name = "Countdown"
		gui.Size = UDim2.new(0, 260, 0, 46)
		gui.StudsOffset = Vector3.new(0, 4, 0)
		gui.MaxDistance = 220
		gui.LightInfluence = 0
		label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(30, 35, 70)
		label.BackgroundTransparency = 0.2
		label.TextColor3 = Color3.fromRGB(255, 225, 120)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = label
		label.Parent = gui
		gui.Parent = star
	end
	-- 日本時間の次の0時までの残り
	local left = 86400 - (math.floor(workspace:GetServerTimeNow()) + 9 * 3600) % 86400
	local hours = math.floor(left / 3600)
	local minutes = math.floor((left % 3600) / 60)
	label.Text = if left < 60 then ("新年まで あと %d 秒！"):format(left) else ("新年まで あと %d時間%02d分"):format(hours, minutes)
end

-- 広場のツリーの下のプレゼント（冬の間、日本時間で1日1回）
SeasonService.GiftMin = 20
SeasonService.GiftMax = 60
local giftRandom = Random.new()
local function notice(player: Player, text: string)
	local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
	local event = Net.Event("Notice")
	event:FireClient(player, text)
end

function SeasonService.OpenGift(player: Player)
	if not Season.IsActive("winter") then
		return
	end
	local profile = DataService.Get(player)
	if not profile then
		return
	end
	local day = math.floor((os.time() + 9 * 3600) / 86400) -- 日本時間の通し日数
	if (tonumber(profile.winterGiftDay) or 0) >= day then
		notice(player, "今日のプレゼントはもう開けたよ。また明日！")
		return
	end
	profile.winterGiftDay = day
	local amount = giftRandom:NextInteger(SeasonService.GiftMin, SeasonService.GiftMax)
	DataService.AddCoins(player, amount)
	notice(player, ("🎁 プレゼントの中に %d コイン！ また明日も開けられるよ"):format(amount))
end

local WINTER_NOTE = "冬のイベント開催中（1/7まで）！ 部品の限定色、サンタさんのお客さん、広場のツリーの下のプレゼント（1日1回）、「お店」画面から店の前に雪だるま"

function SeasonService.Start()
	local Players = game:GetService("Players")
	local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
	local noticeEvent = Net.Event("Notice")
	-- 飾りづくりが失敗しても、お知らせと1分ごとの判定は動くようにする
	local wasActive = Season.IsActive("winter")
	local okDecor, errDecor = pcall(setDecor, wasActive)
	if not okDecor then
		warn("[SeasonService] 冬の飾りの作成に失敗:", errDecor)
	end
	local wasValentine = Season.IsActive("valentine")
	local okValentine, errValentine = pcall(setValentine, wasValentine)
	if not okValentine then
		warn("[SeasonService] バレンタインの飾りの作成に失敗:", errValentine)
	end
	local wasSpring = Season.IsActive("spring")
	local okSpring, errSpring = pcall(setSpring, wasSpring)
	if not okSpring then
		warn("[SeasonService] 春の飾りの作成に失敗:", errSpring)
	end
	local wasNewYear = Season.IsActive("newyear")
	local okNewYear, errNewYear = pcall(setNewYear, wasNewYear)
	if not okNewYear then
		warn("[SeasonService] お正月の飾りの作成に失敗:", errNewYear)
	end
	-- 入ってきた人に、開催中なら一度だけ知らせる（ほかのお知らせと重ならないよう少し待つ）
	Players.PlayerAdded:Connect(function(player)
		task.delay(20, function()
			if player.Parent and Season.IsActive("christmas") then
				noticeEvent:FireClient(player, "メリークリスマス！ 広場のツリーがきらめいています（冬のイベントは1/7まで）")
			elseif player.Parent and Season.IsActive("newyear") then
				noticeEvent:FireClient(player, if Season.IsActive("hatsuuri")
					then "あけましておめでとう！ 1/3までは初売りでお客さんが多め。広場には門松も"
					else "あけましておめでとう！ 広場に門松が立っています（冬のイベントも1/7まで）")
			elseif player.Parent and Season.IsActive("winter") then
				noticeEvent:FireClient(player, WINTER_NOTE)
			elseif player.Parent and Season.IsActive("spring") then
				noticeEvent:FireClient(player, "春のイベント（3/14まで）！ 部品に限定色「さくら」「若葉」、工房に見本、広場にさくらの木")
			elseif player.Parent and Season.IsActive("valentine") then
				noticeEvent:FireClient(player, "バレンタイン（2/14まで）！ 部品に限定色「チョコ」「ハートピンク」、工房に見本、広場に大きなハート")
			end
		end)
	end)
	-- 大みそかのカウントダウン（最後の1分は秒まで出すので1秒ごと、それ以外は10秒ごと）
	-- 0時になった瞬間に、門松を出してお祝いのお知らせ（1分ごとの判定を待たない）
	task.spawn(function()
		local wasOmisoka = Season.IsActive("omisoka")
		while true do
			pcall(updateCountdown)
			local omisoka = Season.IsActive("omisoka")
			if wasOmisoka and not omisoka and Season.IsActive("newyear") and not wasNewYear then
				wasNewYear = true
				pcall(setNewYear, true)
				noticeEvent:FireAllClients("あけましておめでとう！ 新しい年になりました。1/3までは初売りでお客さんが多め")
			end
			wasOmisoka = omisoka
			local left = 86400 - (math.floor(workspace:GetServerTimeNow()) + 9 * 3600) % 86400
			task.wait(if Season.IsActive("omisoka") and left <= 70 then 1 else 10)
		end
	end)
	-- クリスマスのきらめき（日付の判定は1分ごとの処理で行う）
	local wasChristmas = Season.IsActive("christmas")
	task.spawn(function()
		local random = Random.new()
		while true do
			task.wait(0.6)
			if wasChristmas then
				pcall(twinkle, random)
			end
		end
	end)
	-- 長く動いているサーバーでも、日付が変わったら飾りを出し入れする（以前は起動時だけ判定していた）
	task.spawn(function()
		while true do
			task.wait(60)
			local ok, err = pcall(function()
				local newYear = Season.IsActive("newyear")
				if newYear ~= wasNewYear then
					wasNewYear = newYear
					setNewYear(newYear)
					if newYear then
						noticeEvent:FireAllClients("あけましておめでとう！ 広場に門松が立ちました。1/3までは初売りでお客さんが多め")
					end
				end
				local christmas = Season.IsActive("christmas")
				if christmas ~= wasChristmas then
					wasChristmas = christmas
					if christmas then
						noticeEvent:FireAllClients("メリークリスマス！ 広場のツリーがきらめき始めました")
					else
						stopTwinkle()
					end
				end
				local valentine = Season.IsActive("valentine")
				if valentine ~= wasValentine then
					wasValentine = valentine
					setValentine(valentine)
					if valentine then
						noticeEvent:FireAllClients("バレンタインが始まりました！ 部品に限定色「チョコ」「ハートピンク」、広場に大きなハート")
					else
						noticeEvent:FireAllClients("バレンタインはおしまい。解放した限定色はこれからも使えるよ")
					end
				end
				local spring = Season.IsActive("spring")
				if spring ~= wasSpring then
					wasSpring = spring
					setSpring(spring)
					noticeEvent:FireAllClients(if spring
						then "春のイベントが始まりました！ 部品に限定色「さくら」「若葉」、広場にさくらの木"
						else "春のイベントはおしまい。解放した限定色はこれからも使えるよ")
				end
				local active = Season.IsActive("winter")
				if active ~= wasActive then
					wasActive = active
					setDecor(active)
					ShopService.RenderAll() -- 店の前の雪だるまの出し入れ
					if active then
						noticeEvent:FireAllClients("冬のイベントが始まりました！ 広場に雪とツリー、部品に限定色が登場")
					else
						noticeEvent:FireAllClients("冬のイベントはおしまい。解放した限定色はこれからも使えるよ")
					end
				end
			end)
			if not ok then
				warn("[SeasonService] エラー:", err)
			end
		end
	end)
end

return SeasonService
