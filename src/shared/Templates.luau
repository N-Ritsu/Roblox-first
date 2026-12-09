--!strict
-- 工房の見本デザイン（needs がないものは最初から使える部品だけで作ってある）
-- needs = 保存に解放が必要な部品 { shapes = {...}, colors = {...} }（部品ショップで解放する動機づけ）
-- season = その季節の間だけ見せる（解放済みなら季節外でも見せる）
-- くさびは高い面が奥（+Z）で、手前に向かって下る。よこ回転4（180°）で向きが逆になる
-- 円柱は横向き（X方向）が基本なので、rot = {2, 2}（たて90°・よこ90°）で縦向きになる

local function p(shape: string, color: string, material: string, size: { number }, pos: { number }, rot: { number }?)
	return { shape = shape, color = color, material = material, size = size, pos = pos, rot = rot or { 0, 0 } }
end

local UP = { 2, 2 } -- 円柱を縦にする向き
local ALONG_Z = { 0, 2 } -- 円柱を前後方向にする向き

local Templates = {
	{
		name = "いす",
		parts = {
			p("Block", "Brown", "Wood", { 3, 0.5, 3 }, { 0, 1.5, 0 }),
			p("Block", "Brown", "Wood", { 3, 3, 0.5 }, { 0, 3, 1.5 }),
			p("Block", "Brown", "Wood", { 0.5, 1.5, 0.5 }, { -1, 0.5, -1 }),
			p("Block", "Brown", "Wood", { 0.5, 1.5, 0.5 }, { 1, 0.5, -1 }),
			p("Block", "Brown", "Wood", { 0.5, 1.5, 0.5 }, { -1, 0.5, 1 }),
			p("Block", "Brown", "Wood", { 0.5, 1.5, 0.5 }, { 1, 0.5, 1 }),
		},
	},
	{
		name = "つくえ",
		parts = {
			p("Block", "Brown", "Wood", { 4, 0.5, 3 }, { 0, 2.5, 0 }),
			p("Block", "Brown", "Wood", { 0.5, 2.5, 0.5 }, { -1.5, 1, -1 }),
			p("Block", "Brown", "Wood", { 0.5, 2.5, 0.5 }, { 1.5, 1, -1 }),
			p("Block", "Brown", "Wood", { 0.5, 2.5, 0.5 }, { -1.5, 1, 1 }),
			p("Block", "Brown", "Wood", { 0.5, 2.5, 0.5 }, { 1.5, 1, 1 }),
		},
	},
	{
		name = "木",
		parts = {
			p("Cylinder", "Brown", "Wood", { 2.5, 1, 1 }, { 0, 0, 0 }, UP),
			p("Ball", "Green", "Plastic", { 3, 3, 3 }, { 0, 2.5, 0 }),
			p("Ball", "Green", "Plastic", { 2, 2, 2 }, { 0.5, 3, 0.5 }),
		},
	},
	{
		name = "ランプ",
		parts = {
			p("Cylinder", "Black", "SmoothPlastic", { 0.5, 2, 2 }, { 0, 0, 0 }, UP),
			p("Cylinder", "Black", "SmoothPlastic", { 3, 0.5, 0.5 }, { 0, 1.5, 0 }, UP),
			p("Ball", "Yellow", "SmoothPlastic", { 2, 2, 2 }, { 0, 3, 0 }),
		},
	},
	{
		name = "くるま",
		parts = {
			p("Block", "Red", "SmoothPlastic", { 4, 1.5, 2 }, { 0, 1, 0 }),
			p("Block", "White", "SmoothPlastic", { 2, 1, 1.5 }, { -0.5, 2, 0 }),
			p("Cylinder", "Black", "Plastic", { 0.5, 1.5, 1.5 }, { -1.5, 0.5, -1 }, ALONG_Z),
			p("Cylinder", "Black", "Plastic", { 0.5, 1.5, 1.5 }, { 1.5, 0.5, -1 }, ALONG_Z),
			p("Cylinder", "Black", "Plastic", { 0.5, 1.5, 1.5 }, { -1.5, 0.5, 1 }, ALONG_Z),
			p("Cylinder", "Black", "Plastic", { 0.5, 1.5, 1.5 }, { 1.5, 0.5, 1 }, ALONG_Z),
		},
	},
	{
		name = "ゆきだるま",
		parts = {
			-- 位置は ±3 まで（こえると保存時に3へ寄せられ、帽子が頭にめりこむ）ので、全体を0.5下げてある
			p("Ball", "White", "SmoothPlastic", { 3, 3, 3 }, { 0, -0.5, 0 }),
			p("Ball", "White", "SmoothPlastic", { 2, 2, 2 }, { 0, 2, 0 }),
			p("Cylinder", "Black", "SmoothPlastic", { 1, 1.5, 1.5 }, { 0, 3, 0 }, UP),
		},
	},
	{
		name = "おうち",
		needs = { shapes = { "Wedge" } },
		parts = {
			p("Block", "White", "Plastic", { 4, 3, 4 }, { 0, 0, 0 }),
			p("Wedge", "Red", "Plastic", { 4, 2, 2 }, { 0, 2.5, -1 }),
			p("Wedge", "Red", "Plastic", { 4, 2, 2 }, { 0, 2.5, 1 }, { 0, 4 }),
			p("Block", "Brown", "Wood", { 1, 2, 0.5 }, { 0, -0.5, -2 }),
			p("Block", "Yellow", "SmoothPlastic", { 1, 1, 0.5 }, { -1.5, 0.5, -2 }),
			p("Block", "Yellow", "SmoothPlastic", { 1, 1, 0.5 }, { 1.5, 0.5, -2 }),
		},
	},
	{
		name = "すべり台",
		needs = { shapes = { "Wedge" } },
		parts = {
			p("Block", "Blue", "SmoothPlastic", { 2, 3, 2 }, { 0, 0, 1 }),
			p("Wedge", "Yellow", "SmoothPlastic", { 2, 3, 3 }, { 0, 0, -1.5 }),
			p("Block", "Red", "SmoothPlastic", { 0.5, 1, 2 }, { -1, 2, 1 }),
			p("Block", "Red", "SmoothPlastic", { 0.5, 1, 2 }, { 1, 2, 1 }),
		},
	},
	{
		name = "植木鉢",
		parts = {
			p("Cylinder", "Orange", "Plastic", { 1.5, 2, 2 }, { 0, 0, 0 }, UP),
			p("Ball", "Green", "Plastic", { 2.5, 2.5, 2.5 }, { 0, 1.5, 0 }),
		},
	},
	{
		name = "花のプランター",
		parts = {
			p("Block", "Brown", "Wood", { 3, 1, 1.5 }, { 0, 0, 0 }),
			p("Block", "Green", "Plastic", { 3, 0.5, 1 }, { 0, 0.5, 0 }),
			p("Ball", "Red", "SmoothPlastic", { 1, 1, 1 }, { -1, 1, 0 }),
			p("Ball", "Yellow", "SmoothPlastic", { 1, 1, 1 }, { 0, 1, 0 }),
			p("Ball", "White", "SmoothPlastic", { 1, 1, 1 }, { 1, 1, 0 }),
		},
	},
	{
		name = "まるい植木",
		parts = {
			p("Cylinder", "White", "SmoothPlastic", { 1.5, 1.5, 1.5 }, { 0, 0, 0 }, UP),
			p("Cylinder", "Brown", "Wood", { 1.5, 0.5, 0.5 }, { 0, 1.5, 0 }, UP),
			p("Ball", "Green", "Plastic", { 2, 2, 2 }, { 0, 2, 0 }),
			p("Ball", "Green", "Plastic", { 1.5, 1.5, 1.5 }, { 0, 3, 0 }),
		},
	},
	{
		name = "ちょうちん",
		parts = {
			p("Block", "Brown", "Wood", { 2, 0.5, 2 }, { 0, -2.5, 0 }),
			p("Cylinder", "Brown", "Wood", { 3, 0.5, 0.5 }, { 0, -1, 0 }, UP),
			p("Ball", "Red", "SmoothPlastic", { 2.5, 2.5, 2.5 }, { 0, 1.5, 0 }),
			p("Cylinder", "Black", "Plastic", { 0.5, 1.5, 1.5 }, { 0, 0.5, 0 }, UP),
			p("Cylinder", "Black", "Plastic", { 0.5, 1.5, 1.5 }, { 0, 2.5, 0 }, UP),
		},
	},
	{
		name = "ベンチ",
		parts = {
			p("Block", "Brown", "Wood", { 4, 0.5, 1.5 }, { 0, 1, 0 }),
			p("Block", "Brown", "Wood", { 4, 1.5, 0.5 }, { 0, 2, 0.5 }),
			p("Block", "Black", "Plastic", { 0.5, 1, 0.5 }, { -1.5, 0.5, -0.5 }),
			p("Block", "Black", "Plastic", { 0.5, 1, 0.5 }, { 1.5, 0.5, -0.5 }),
			p("Block", "Black", "Plastic", { 0.5, 1, 0.5 }, { -1.5, 0.5, 0.5 }),
			p("Block", "Black", "Plastic", { 0.5, 1, 0.5 }, { 1.5, 0.5, 0.5 }),
		},
	},
	{
		name = "ソファ",
		parts = {
			p("Block", "Blue", "Plastic", { 4, 1, 2 }, { 0, 0.5, 0 }),
			p("Block", "Blue", "Plastic", { 4, 1.5, 0.5 }, { 0, 1.5, 1 }),
			p("Block", "Blue", "Plastic", { 0.5, 1, 2 }, { -2, 1.5, 0 }),
			p("Block", "Blue", "Plastic", { 0.5, 1, 2 }, { 2, 1.5, 0 }),
			p("Block", "White", "Plastic", { 1.5, 0.5, 1.5 }, { -1, 1, -0.5 }),
			p("Block", "White", "Plastic", { 1.5, 0.5, 1.5 }, { 1, 1, -0.5 }),
		},
	},
	{
		name = "街灯",
		parts = {
			p("Block", "Black", "SmoothPlastic", { 2, 0.5, 2 }, { 0, -2.5, 0 }),
			p("Cylinder", "Black", "SmoothPlastic", { 4, 0.5, 0.5 }, { 0, -0.5, 0 }, UP),
			p("Cylinder", "Black", "SmoothPlastic", { 0.5, 1, 1 }, { 0, 1.5, 0 }, UP),
			p("Ball", "Yellow", "SmoothPlastic", { 1.5, 1.5, 1.5 }, { 0, 2, 0 }),
			p("Block", "Black", "SmoothPlastic", { 1.5, 0.5, 1.5 }, { 0, 3, 0 }),
		},
	},
	{
		name = "丸テーブル",
		parts = {
			p("Cylinder", "White", "SmoothPlastic", { 0.5, 4, 4 }, { 0, 2.5, 0 }, UP),
			p("Cylinder", "Brown", "Wood", { 2.5, 0.5, 0.5 }, { 0, 1, 0 }, UP),
			p("Cylinder", "Brown", "Wood", { 0.5, 2.5, 2.5 }, { 0, 0, 0 }, UP),
			p("Ball", "Red", "SmoothPlastic", { 1, 1, 1 }, { 0, 3, 0 }),
		},
	},
	{
		name = "本だな",
		parts = {
			p("Block", "Brown", "Wood", { 4, 4, 0.5 }, { 0, 1.5, 1 }),
			p("Block", "Brown", "Wood", { 4, 0.5, 2 }, { 0, 0, 0 }),
			p("Block", "Brown", "Wood", { 4, 0.5, 2 }, { 0, 2, 0 }),
			p("Block", "Red", "Plastic", { 1, 1.5, 1.5 }, { -1, 1, 0 }),
			p("Block", "Blue", "Plastic", { 1, 1.5, 1.5 }, { 0.5, 1, 0 }),
			p("Block", "Green", "Plastic", { 1.5, 1, 1.5 }, { 0, 3, 0 }),
		},
	},
	{
		name = "ピアノ",
		parts = {
			p("Block", "Black", "SmoothPlastic", { 4, 3, 1.5 }, { 0, 1.5, 0.5 }),
			p("Block", "White", "SmoothPlastic", { 4, 0.5, 1 }, { 0, 1.5, -0.5 }),
			p("Block", "Black", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { -1, 2, -0.5 }),
			p("Block", "Black", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, 2, -0.5 }),
			p("Block", "Black", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 1, 2, -0.5 }),
			p("Block", "Brown", "Wood", { 2, 1, 1 }, { 0, 0.5, -2 }),
		},
	},
	{
		name = "とけい",
		parts = {
			p("Cylinder", "Brown", "Wood", { 0.5, 4, 4 }, { 0, 2, 0 }, ALONG_Z),
			p("Cylinder", "White", "SmoothPlastic", { 0.5, 3.5, 3.5 }, { 0, 2, -0.5 }, ALONG_Z),
			p("Block", "Black", "SmoothPlastic", { 0.5, 1, 0.5 }, { 0, 2.5, -1 }),
			p("Block", "Black", "SmoothPlastic", { 1.5, 0.5, 0.5 }, { 0.5, 2, -1 }),
			p("Ball", "Red", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, 2, -1 }),
			p("Block", "Brown", "Wood", { 2, 0.5, 1.5 }, { 0, 0, 0 }),
		},
	},
	{
		name = "ギター",
		parts = {
			p("Cylinder", "Orange", "Wood", { 1, 3, 3 }, { 0, -2, 0 }, ALONG_Z),
			p("Cylinder", "Orange", "Wood", { 1, 2, 2 }, { 0, -0.5, 0 }, ALONG_Z),
			p("Cylinder", "Black", "SmoothPlastic", { 0.5, 1, 1 }, { 0, -0.5, -0.5 }, ALONG_Z),
			p("Block", "Brown", "Wood", { 1.5, 0.5, 0.5 }, { 0, -2, -0.5 }),
			p("Block", "Brown", "Wood", { 0.5, 3.5, 0.5 }, { 0, 1.5, 0 }),
			p("Block", "Black", "SmoothPlastic", { 1, 1, 0.5 }, { 0, 3, 0 }),
		},
	},
	{
		name = "キャンドル",
		parts = {
			p("Cylinder", "Brown", "Wood", { 0.5, 3.5, 3.5 }, { 0, -1.5, 0 }, UP),
			p("Cylinder", "White", "SmoothPlastic", { 3, 1.5, 1.5 }, { 0, 0, 0 }, UP),
			p("Ball", "White", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0.5, 1, -0.5 }),
			p("Block", "Black", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, 1.5, 0 }),
			p("Ball", "Orange", "SmoothPlastic", { 1, 1, 1 }, { 0, 2, 0 }),
			p("Ball", "Yellow", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, 2.5, 0 }),
		},
	},
	{
		name = "マグカップ",
		parts = {
			p("Cylinder", "Red", "SmoothPlastic", { 3, 3, 3 }, { 0, 0, 0 }, UP),
			p("Cylinder", "Brown", "SmoothPlastic", { 0.5, 2.5, 2.5 }, { 0, 1.5, 0 }, UP),
			p("Block", "Red", "SmoothPlastic", { 1, 0.5, 0.5 }, { 2, 1, 0 }),
			p("Block", "Red", "SmoothPlastic", { 1, 0.5, 0.5 }, { 2, -1, 0 }),
			p("Block", "Red", "SmoothPlastic", { 0.5, 2.5, 0.5 }, { 2.5, 0, 0 }),
			p("Ball", "White", "SmoothPlastic", { 1, 1, 1 }, { 0, 0, -1.5 }),
		},
	},
	{
		name = "サボテン",
		parts = {
			p("Cylinder", "Orange", "Plastic", { 1.5, 2.5, 2.5 }, { 0, -2, 0 }, UP),
			p("Cylinder", "Green", "Plastic", { 4, 1.5, 1.5 }, { 0, 0.5, 0 }, UP),
			p("Ball", "Green", "Plastic", { 1.5, 1.5, 1.5 }, { 0, 2.5, 0 }),
			p("Block", "Green", "Plastic", { 1, 0.5, 0.5 }, { -1, 0.5, 0 }),
			p("Cylinder", "Green", "Plastic", { 1.5, 1, 1 }, { -1.5, 1, 0 }, UP),
			p("Ball", "Red", "SmoothPlastic", { 1, 1, 1 }, { 0, 3, 0 }),
		},
	},
	{
		name = "テレビ",
		parts = {
			p("Block", "Black", "SmoothPlastic", { 4, 3.5, 0.5 }, { 0, 1, 0 }),
			p("Block", "Blue", "SmoothPlastic", { 3.5, 2, 0.5 }, { 0, 1.5, -0.5 }),
			p("Ball", "Yellow", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { -1, 2, -1 }),
			p("Ball", "Red", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 1.5, 0, -0.5 }),
			p("Block", "Black", "SmoothPlastic", { 0.5, 1, 0.5 }, { 0, -1, 0 }),
			p("Block", "Black", "SmoothPlastic", { 2, 0.5, 1.5 }, { 0, -1.5, 0 }),
		},
	},
	{
		name = "ねこ",
		parts = {
			p("Ball", "Orange", "Plastic", { 3, 3, 3 }, { 0, -1, 0 }),
			p("Ball", "Orange", "Plastic", { 2.5, 2.5, 2.5 }, { 0, 1, -0.5 }),
			p("Block", "Orange", "Plastic", { 0.5, 1, 0.5 }, { -1, 2, -0.5 }),
			p("Block", "Orange", "Plastic", { 0.5, 1, 0.5 }, { 1, 2, -0.5 }),
			p("Ball", "Black", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, 1, -2 }),
			p("Cylinder", "Orange", "Plastic", { 2.5, 0.5, 0.5 }, { 1.5, -0.5, 1 }, UP),
		},
	},
	{
		-- 金魚鉢：水色の鉢（球）の中は見えないので、金魚は鉢の手前に顔を出す形にした
		name = "金魚鉢",
		parts = {
			p("Cylinder", "Brown", "Wood", { 0.5, 3, 3 }, { 0, -2, 0 }, UP),
			p("Ball", "Blue", "SmoothPlastic", { 3.5, 3.5, 3.5 }, { 0, 0, 0 }),
			p("Cylinder", "White", "SmoothPlastic", { 0.5, 2.5, 2.5 }, { 0, 1.5, 0 }, UP),
			p("Ball", "Orange", "SmoothPlastic", { 1, 1, 1 }, { 0.5, 0, -1.5 }),
			p("Block", "Orange", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 1, 0, -1.5 }),
			p("Ball", "Black", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, 0, -2 }),
		},
	},
	{
		-- ふくろう：まるい茶色の体に、白い大きな目・黒いひとみ・オレンジのくちばし
		name = "ふくろう",
		parts = {
			p("Ball", "Brown", "Plastic", { 3.5, 3.5, 3.5 }, { 0, 0, 0 }),
			p("Ball", "White", "SmoothPlastic", { 1, 1, 1 }, { -0.5, 0.5, -1.5 }),
			p("Ball", "White", "SmoothPlastic", { 1, 1, 1 }, { 0.5, 0.5, -1.5 }),
			p("Ball", "Black", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { -0.5, 0.5, -2 }),
			p("Ball", "Black", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0.5, 0.5, -2 }),
			p("Block", "Orange", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, 0, -2 }),
		},
	},
	{
		-- くま：茶色の体と頭・まるい耳2つ・白い口もと・黒い鼻
		name = "くま",
		new = true, -- 最近足した見本（一覧の上に「NEW」で出す。次に見本を足すときに外す）
		parts = {
			p("Ball", "Brown", "Plastic", { 3, 3, 3 }, { 0, -1.5, 0 }),
			p("Ball", "Brown", "Plastic", { 2.5, 2.5, 2.5 }, { 0, 1, 0 }),
			p("Ball", "Brown", "Plastic", { 1, 1, 1 }, { -1, 2, 0 }),
			p("Ball", "Brown", "Plastic", { 1, 1, 1 }, { 1, 2, 0 }),
			p("Ball", "White", "SmoothPlastic", { 1, 1, 1 }, { 0, 0.5, -1 }),
			p("Ball", "Black", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, 0.5, -1.5 }),
		},
	},
	{
		-- ロケット：白い胴（縦の円柱）・赤い先・赤い羽2枚・青い窓・下にオレンジの火
		name = "ロケット",
		new = true, -- 最近足した見本（一覧の上に「NEW」で出す。次に見本を足すときに外す）
		parts = {
			p("Cylinder", "White", "SmoothPlastic", { 4, 1.5, 1.5 }, { 0, 0, 0 }, UP),
			p("Ball", "Red", "SmoothPlastic", { 1.5, 1.5, 1.5 }, { 0, 2, 0 }),
			p("Block", "Red", "SmoothPlastic", { 0.5, 1.5, 1.5 }, { -1, -1.5, 0 }),
			p("Block", "Red", "SmoothPlastic", { 0.5, 1.5, 1.5 }, { 1, -1.5, 0 }),
			p("Ball", "Blue", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, 0.5, -1 }),
			p("Ball", "Orange", "SmoothPlastic", { 1, 1, 1 }, { 0, -2.5, 0 }),
		},
	},
	{
		-- かさ：赤い円板を2段重ねた布と先の玉・黒い柄・J の形の持ち手
		name = "かさ",
		new = true, -- 最近足した見本（一覧の上に「NEW」で出す。次に見本を足すときに外す）
		parts = {
			p("Cylinder", "Red", "SmoothPlastic", { 0.5, 4, 4 }, { 0, 2, 0 }, UP),
			p("Cylinder", "Red", "SmoothPlastic", { 0.5, 2.5, 2.5 }, { 0, 2.5, 0 }, UP),
			p("Ball", "Black", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, 3, 0 }),
			p("Cylinder", "Black", "SmoothPlastic", { 4, 0.5, 0.5 }, { 0, 0, 0 }, UP),
			p("Block", "Black", "SmoothPlastic", { 1, 0.5, 0.5 }, { 0.5, -2, 0 }),
			p("Block", "Black", "SmoothPlastic", { 0.5, 1, 0.5 }, { 1, -1.5, 0 }),
		},
	},
	{
		name = "クリスマスツリー",
		needs = { colors = { "Holly", "Berry" } },
		season = "winter",
		parts = {
			p("Cylinder", "Brown", "Wood", { 1.5, 1, 1 }, { 0, -3, 0 }, UP),
			p("Ball", "Holly", "Plastic", { 3.5, 3.5, 3.5 }, { 0, -1.5, 0 }),
			p("Ball", "Holly", "Plastic", { 2.5, 2.5, 2.5 }, { 0, 0.5, 0 }),
			p("Ball", "Holly", "Plastic", { 1.5, 1.5, 1.5 }, { 0, 2, 0 }),
			p("Ball", "Yellow", "SmoothPlastic", { 1, 1, 1 }, { 0, 3, 0 }),
			p("Ball", "Berry", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 1.5, -1.5, -1 }),
		},
	},
	{
		name = "プレゼント箱",
		needs = { colors = { "Berry", "SnowWhite" } },
		season = "winter",
		parts = {
			p("Block", "Berry", "SmoothPlastic", { 3, 2.5, 3 }, { 0, 0, 0 }),
			p("Block", "SnowWhite", "SmoothPlastic", { 0.5, 3, 3.5 }, { 0, 0, 0 }),
			p("Block", "SnowWhite", "SmoothPlastic", { 3.5, 3, 0.5 }, { 0, 0, 0 }),
			p("Ball", "SnowWhite", "SmoothPlastic", { 1, 1, 1 }, { -0.5, 1.5, 0 }),
			p("Ball", "SnowWhite", "SmoothPlastic", { 1, 1, 1 }, { 0.5, 1.5, 0 }),
		},
	},
	{
		name = "そり",
		needs = { colors = { "Berry" } },
		season = "winter",
		parts = {
			p("Block", "Berry", "Wood", { 3, 0.5, 2 }, { 0.5, 1, 0 }),
			p("Block", "Berry", "Wood", { 0.5, 1.5, 2 }, { 2, 1.5, 0 }),
			p("Block", "Yellow", "SmoothPlastic", { 4, 0.5, 0.5 }, { 0, 0, -1 }),
			p("Block", "Yellow", "SmoothPlastic", { 4, 0.5, 0.5 }, { 0, 0, 1 }),
			p("Cylinder", "Yellow", "SmoothPlastic", { 2.5, 1, 1 }, { -2, 0.5, 0 }, ALONG_Z),
			p("Block", "Green", "SmoothPlastic", { 1, 1, 1 }, { 0.5, 1.5, 0 }),
		},
	},
	{
		name = "かまくら",
		needs = { colors = { "SnowWhite" } },
		season = "winter",
		parts = {
			p("Cylinder", "SnowWhite", "Plastic", { 0.5, 4, 4 }, { 0, -1.5, 0 }, UP),
			p("Ball", "SnowWhite", "Plastic", { 4, 4, 4 }, { 0, -0.5, 0 }),
			-- 位置は0.5きざみ（-1.8 だと保存時に -2 になり、灯りが入口の中に隠れていた）
			p("Block", "Black", "Plastic", { 1.5, 1.5, 0.5 }, { 0, -0.5, -2 }),
			p("Ball", "Yellow", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, -1, -2.5 }),
		},
	},
	{
		-- 雪うさぎ：白い体（球を2つ前後に並べて少し長く）・赤い目・緑の葉っぱの耳
		name = "雪うさぎ",
		season = "winter",
		parts = {
			p("Ball", "White", "SmoothPlastic", { 3, 3, 3 }, { 0, -1, 0 }),
			p("Ball", "White", "SmoothPlastic", { 2.5, 2.5, 2.5 }, { 0, -1.5, 1 }),
			p("Ball", "Red", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { -0.5, -0.5, -1.5 }),
			p("Ball", "Red", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0.5, -0.5, -1.5 }),
			p("Block", "Green", "Plastic", { 0.5, 1.5, 1 }, { -0.5, 1, 0 }),
			p("Block", "Green", "Plastic", { 0.5, 1.5, 1 }, { 0.5, 1, 0 }),
		},
	},
	{
		-- こたつ：木の天板・赤いふとん（天板より少し大きい箱）・木の台・上にみかん
		name = "こたつ",
		season = "winter",
		parts = {
			p("Block", "Red", "Plastic", { 4, 1.5, 4 }, { 0, -1, 0 }),
			p("Block", "Brown", "Wood", { 4, 0.5, 4 }, { 0, 0, 0 }),
			p("Block", "Brown", "Wood", { 3.5, 0.5, 3.5 }, { 0, -2, 0 }),
			p("Ball", "Orange", "SmoothPlastic", { 1, 1, 1 }, { -0.5, 0.5, 0 }),
			p("Ball", "Orange", "SmoothPlastic", { 1, 1, 1 }, { 0.5, 0.5, -0.5 }),
			p("Ball", "Green", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { -0.5, 1, 0 }),
		},
	},
	{
		-- スキー板：赤い板2枚（先は「たて45°」で手前が上に反る）と黒いストック2本
		name = "スキー板",
		season = "winter",
		parts = {
			p("Block", "Red", "SmoothPlastic", { 0.5, 0.5, 4 }, { -0.5, -2, 0.5 }),
			p("Block", "Red", "SmoothPlastic", { 0.5, 0.5, 4 }, { 0.5, -2, 0.5 }),
			p("Block", "Red", "SmoothPlastic", { 0.5, 0.5, 1 }, { -0.5, -1.5, -2 }, { 1, 0 }),
			p("Block", "Red", "SmoothPlastic", { 0.5, 0.5, 1 }, { 0.5, -1.5, -2 }, { 1, 0 }),
			p("Cylinder", "Black", "SmoothPlastic", { 3.5, 0.5, 0.5 }, { -1.5, -0.5, 0.5 }, UP),
			p("Cylinder", "Black", "SmoothPlastic", { 3.5, 0.5, 0.5 }, { 1.5, -0.5, 0.5 }, UP),
		},
	},
	{
		-- ペンギン：黒い体と頭・白いおなか・白い目・オレンジのくちばし
		name = "ペンギン",
		season = "winter",
		parts = {
			p("Ball", "Black", "SmoothPlastic", { 3, 3, 3 }, { 0, -1, 0 }),
			p("Ball", "White", "SmoothPlastic", { 2, 2, 2 }, { 0, -1, -1 }),
			p("Ball", "Black", "SmoothPlastic", { 2, 2, 2 }, { 0, 1, 0 }),
			p("Ball", "White", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { -0.5, 1.5, -1 }),
			p("Ball", "White", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0.5, 1.5, -1 }),
			p("Block", "Orange", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, 1, -1 }),
		},
	},
	{
		-- 正面を向いた8本の腕の結晶。ななめの棒は「よこ45°→たて90°」で正面の面の中のななめになる
		name = "雪の結晶",
		needs = { colors = { "SnowWhite" } },
		season = "winter",
		parts = {
			p("Block", "SnowWhite", "SmoothPlastic", { 4, 0.5, 0.5 }, { 0, 0, 0 }),
			p("Block", "SnowWhite", "SmoothPlastic", { 0.5, 4, 0.5 }, { 0, 0, 0 }),
			p("Block", "SnowWhite", "SmoothPlastic", { 3, 0.5, 0.5 }, { 0, 0, 0 }, { 2, 1 }),
			p("Block", "SnowWhite", "SmoothPlastic", { 3, 0.5, 0.5 }, { 0, 0, 0 }, { 2, 3 }),
			p("Ball", "Blue", "SmoothPlastic", { 1, 1, 1 }, { 0, 0, 0 }),
		},
	},
	{
		name = "手ぶくろ",
		needs = { colors = { "Berry", "SnowWhite" } },
		season = "winter",
		parts = {
			p("Block", "Berry", "Plastic", { 2.5, 3, 1 }, { 0, 0, 0 }),
			p("Cylinder", "Berry", "Plastic", { 1, 2.5, 2.5 }, { 0, 1.5, 0 }, ALONG_Z),
			p("Block", "Berry", "Plastic", { 1, 1.5, 1 }, { 1.5, 0, 0 }),
			p("Ball", "Berry", "Plastic", { 1, 1, 1 }, { 1.5, 0.5, 0 }),
			p("Block", "SnowWhite", "Plastic", { 3, 1, 1.5 }, { 0, -2, 0 }),
			p("Ball", "SnowWhite", "SmoothPlastic", { 1, 1, 1 }, { 0, 0, -0.5 }),
		},
	},
	{
		name = "鏡もち",
		season = "newyear",
		parts = {
			p("Block", "Brown", "Wood", { 4, 1, 4 }, { 0, -1.5, 0 }),
			p("Cylinder", "White", "SmoothPlastic", { 1.5, 3.5, 3.5 }, { 0, -0.5, 0 }, UP),
			p("Cylinder", "White", "SmoothPlastic", { 1.5, 2.5, 2.5 }, { 0, 1, 0 }, UP),
			p("Ball", "Orange", "SmoothPlastic", { 1, 1, 1 }, { 0, 2, 0 }),
			p("Block", "Green", "SmoothPlastic", { 1, 0.5, 0.5 }, { 0.5, 2.5, 0 }),
		},
	},
	{
		name = "門松",
		season = "newyear",
		parts = {
			p("Cylinder", "Brown", "Wood", { 2, 3, 3 }, { 0, -2, 0 }, UP),
			p("Cylinder", "Yellow", "Plastic", { 0.5, 3.5, 3.5 }, { 0, -1.5, 0 }, UP),
			p("Cylinder", "Green", "SmoothPlastic", { 4, 1, 1 }, { 0, 0, -0.5 }, UP),
			p("Cylinder", "Green", "SmoothPlastic", { 3.5, 1, 1 }, { -0.5, -0.5, 0.5 }, UP),
			p("Cylinder", "Green", "SmoothPlastic", { 3, 1, 1 }, { 0.5, -0.5, 0.5 }, UP),
		},
	},
	{
		name = "こま",
		season = "newyear",
		parts = {
			p("Cylinder", "Red", "SmoothPlastic", { 1, 3, 3 }, { 0, 0, 0 }, UP),
			p("Cylinder", "Yellow", "SmoothPlastic", { 0.5, 3.5, 3.5 }, { 0, 0, 0 }, UP),
			p("Cylinder", "Brown", "Wood", { 1, 1.5, 1.5 }, { 0, -1, 0 }, UP),
			p("Ball", "Black", "SmoothPlastic", { 0.5, 0.5, 0.5 }, { 0, -1.5, 0 }),
			p("Cylinder", "Brown", "Wood", { 1.5, 0.5, 0.5 }, { 0, 1, 0 }, UP),
		},
	},
	{
		-- ひし形（よこ45°→たて90°で正面の面の中で45°回した箱）の上の2辺に球をのせたハート
		name = "ハート",
		needs = { colors = { "HeartPink" } },
		season = "valentine",
		parts = {
			p("Block", "HeartPink", "SmoothPlastic", { 2.5, 1, 2.5 }, { 0, 0, 0 }, { 2, 1 }),
			p("Ball", "HeartPink", "SmoothPlastic", { 2.5, 2.5, 2.5 }, { -1, 1, 0 }),
			p("Ball", "HeartPink", "SmoothPlastic", { 2.5, 2.5, 2.5 }, { 1, 1, 0 }),
		},
	},
	{
		name = "チョコの箱",
		needs = { colors = { "Choco", "HeartPink" } },
		season = "valentine",
		parts = {
			p("Block", "HeartPink", "SmoothPlastic", { 4, 1, 3 }, { 0, -0.5, 0 }),
			p("Block", "Choco", "SmoothPlastic", { 1, 0.5, 1 }, { -1, 0.5, -0.5 }),
			p("Block", "Choco", "SmoothPlastic", { 1, 0.5, 1 }, { 0.5, 0.5, -0.5 }),
			p("Ball", "Choco", "SmoothPlastic", { 1, 1, 1 }, { -0.5, 0.5, 0.5 }),
			p("Ball", "Choco", "SmoothPlastic", { 1, 1, 1 }, { 1, 0.5, 0.5 }),
			p("Block", "White", "SmoothPlastic", { 4, 0.5, 0.5 }, { 0, 0, -1.5 }),
		},
	},
	{
		name = "さくらの木",
		needs = { colors = { "Sakura" } },
		season = "spring",
		parts = {
			p("Cylinder", "Brown", "Wood", { 2.5, 1, 1 }, { 0, -2, 0 }, UP),
			p("Ball", "Sakura", "Plastic", { 3, 3, 3 }, { 0, 0.5, 0 }),
			p("Ball", "Sakura", "Plastic", { 2, 2, 2 }, { -1.5, 0, 0.5 }),
			p("Ball", "Sakura", "Plastic", { 2, 2, 2 }, { 1.5, 0, -0.5 }),
			p("Ball", "Sakura", "Plastic", { 2, 2, 2 }, { 0, 1.5, 1 }),
		},
	},
	{
		name = "ひなだん",
		needs = { colors = { "Sakura", "Wakaba" } },
		season = "spring",
		parts = {
			p("Block", "Red", "Plastic", { 4, 1, 3 }, { 0, -1.5, 0 }),
			p("Block", "Red", "Plastic", { 3, 1, 2 }, { 0, -0.5, 0.5 }),
			p("Block", "Red", "Plastic", { 2, 1, 1 }, { 0, 0.5, 1 }),
			p("Ball", "Sakura", "SmoothPlastic", { 1, 1, 1 }, { -0.5, 1.5, 1 }),
			p("Ball", "Blue", "SmoothPlastic", { 1, 1, 1 }, { 0.5, 1.5, 1 }),
			p("Ball", "Wakaba", "SmoothPlastic", { 1, 1, 1 }, { 1, 0.5, 0 }),
		},
	},
}

return Templates
