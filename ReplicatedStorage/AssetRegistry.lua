-- ReplicatedStorage/AssetRegistry.lua
local AssetRegistry = {}

AssetRegistry.Textures = {
	MasterHeroSheet = "rbxassetid://129006027561994",
	UIKitAtlas = "rbxassetid://100180332817277",
	BossSheets = {
		Fire = "rbxassetid://0",   -- ใส่ ID บอสไฟเมื่ออัปโหลดแล้ว
		Water = "rbxassetid://0",  -- ใส่ ID บอสน้ำเมื่ออัปโหลดแล้ว
		Wind = "rbxassetid://0",   -- ใส่ ID บอสลมเมื่ออัปโหลดแล้ว
		Light = "rbxassetid://0",  -- ใส่ ID บอสแสงเมื่ออัปโหลดแล้ว
		Dark = "rbxassetid://0",   -- ใส่ ID บอสมืดเมื่ออัปโหลดแล้ว
	},
}

-- พิกัดสไปรท์ชีทตัวละครหลัก (15 แถว x 5 คอลัมน์)
AssetRegistry.HeroGrid = {
	Rows = 15,
	Cols = 5,
	StartX = 185,
	StartY = 8,
	CellWidth = 115,
	CellHeight = 67,
}

-- พิกัดเจาะชิ้นส่วนจาก UI Kit Atlas (อ้างอิงขนาด 1024 x 576 px ใน Roblox)
AssetRegistry.UIAtlas = {
	-- 1. กรอบหน้าต่างหลัก
	MainModal = { Offset = Vector2.new(34, 132), Size = Vector2.new(311, 180) },
	VictoryModal = { Offset = Vector2.new(355, 168), Size = Vector2.new(163, 144) },

	-- 2. การ์ดเลือกโหมด 3 ใบ
	ModeExpedition = { Offset = Vector2.new(552, 132), Size = Vector2.new(130, 180) },
	ModeElementalTrial = { Offset = Vector2.new(693, 124), Size = Vector2.new(139, 192) },
	ModeVoidTower = { Offset = Vector2.new(843, 132), Size = Vector2.new(130, 180) },

	-- 3. ปุ่มพิเศษและเมนูด้านข้าง
	SummonEmblem = { Offset = Vector2.new(42, 372), Size = Vector2.new(116, 150) },
	BtnConfirm = { Offset = Vector2.new(170, 374), Size = Vector2.new(124, 40) },
	BtnCancel = { Offset = Vector2.new(170, 422), Size = Vector2.new(124, 36) },
	ToggleAuto = { Offset = Vector2.new(172, 468), Size = Vector2.new(118, 26) },
	ToggleSpeed = { Offset = Vector2.new(172, 500), Size = Vector2.new(118, 26) },
	IconSettings = { Offset = Vector2.new(325, 376), Size = Vector2.new(26, 26) },
	IconStages = { Offset = Vector2.new(325, 412), Size = Vector2.new(26, 26) },
	IconRoster = { Offset = Vector2.new(325, 448), Size = Vector2.new(26, 26) },
	IconAudio = { Offset = Vector2.new(325, 482), Size = Vector2.new(26, 26) },
	IconHelp = { Offset = Vector2.new(325, 514), Size = Vector2.new(26, 26) },

	-- 4. แถบเลือดบอสและเกจ
	BossHudFrame = { Offset = Vector2.new(382, 376), Size = Vector2.new(206, 56) },
	UltimateReadyBar = { Offset = Vector2.new(388, 496), Size = Vector2.new(134, 30) },
	WaveRing = { Offset = Vector2.new(526, 468), Size = Vector2.new(66, 64) },

	-- 5. ไอคอน 6 บทบาท (Role Diamond Badges)
	Roles = {
		Fighter = { Offset = Vector2.new(636, 378), Size = Vector2.new(40, 40) },
		Tank = { Offset = Vector2.new(684, 378), Size = Vector2.new(40, 40) },
		Marksman = { Offset = Vector2.new(732, 378), Size = Vector2.new(40, 40) },
		Support = { Offset = Vector2.new(636, 426), Size = Vector2.new(40, 40) },
		Magician = { Offset = Vector2.new(684, 426), Size = Vector2.new(40, 40) },
		Assassin = { Offset = Vector2.new(732, 426), Size = Vector2.new(40, 40) },
	},

	-- 6. ลูกแก้ว 5 ธาตุ (Element Orbs)
	Elements = {
		Fire = { Offset = Vector2.new(634, 492), Size = Vector2.new(28, 28) },
		Water = { Offset = Vector2.new(664, 492), Size = Vector2.new(28, 28) },
		Wind = { Offset = Vector2.new(694, 492), Size = Vector2.new(28, 28) },
		Light = { Offset = Vector2.new(724, 492), Size = Vector2.new(28, 28) },
		Dark = { Offset = Vector2.new(754, 492), Size = Vector2.new(28, 28) },
	},

	-- 7. แถบค่าเงินและช่องไอเทม
	CurrencyGems = { Offset = Vector2.new(804, 376), Size = Vector2.new(74, 24) },
	CurrencyGold = { Offset = Vector2.new(884, 376), Size = Vector2.new(84, 24) },
	CurrencyShards = { Offset = Vector2.new(804, 408), Size = Vector2.new(78, 24) },
	ItemSlot1 = { Offset = Vector2.new(812, 444), Size = Vector2.new(42, 42) },
	ItemSlot2 = { Offset = Vector2.new(864, 444), Size = Vector2.new(42, 42) },
	ItemSlot3 = { Offset = Vector2.new(916, 444), Size = Vector2.new(42, 42) },
	ItemSlot4 = { Offset = Vector2.new(812, 492), Size = Vector2.new(42, 42) },
	ItemSlot5 = { Offset = Vector2.new(864, 492), Size = Vector2.new(42, 42) },
	ItemSlot6 = { Offset = Vector2.new(916, 492), Size = Vector2.new(42, 42) },
}

-- ฟังก์ชันสร้าง ImageLabel / ImageButton จากแผ่น UI Kit Atlas ทันที
function AssetRegistry.CreateAtlasSlice(parent: Instance, sliceData: { Offset: Vector2, Size: Vector2 }, size: UDim2, pos: UDim2, isButton: boolean?)
	local obj = Instance.new(isButton and "ImageButton" or "ImageLabel")
	obj.BackgroundTransparency = 1
	obj.Image = AssetRegistry.Textures.UIKitAtlas
	obj.ImageRectOffset = sliceData.Offset
	obj.ImageRectSize = sliceData.Size
	obj.ScaleType = Enum.ScaleType.Fit
	obj.ResamplerMode = Enum.ResamplerMode.Default
	obj.Size = size
	obj.Position = pos
	obj.Parent = parent
	return obj
end

return AssetRegistry

