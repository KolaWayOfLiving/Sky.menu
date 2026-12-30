-- LocalScript: put in StarterPlayer > StarterPlayerScripts
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local DAY_MINUTES = 12
local rgb = Color3.fromRGB

local function make(class, parent, props)
	local obj = Instance.new(class)
	for k, v in pairs(props or {}) do obj[k] = v end
	obj.Parent = parent
	return obj
end

local function effect(class, props)
	local obj = Lighting:FindFirstChildOfClass(class) or Instance.new(class)
	for k, v in pairs(props) do obj[k] = v end
	obj.Parent = Lighting
	return obj
end

-- painted pictures, downloaded once from your repository into the workspace folder
local ASSETS = "https://raw.githubusercontent.com/KolaWayOfLiving/Sky.menu/main/"
local function picture(name)
	if not (getcustomasset and writefile and isfile) then
		warn("This executor cannot use custom pictures")
		return nil
	end
	local ok, result = pcall(function()
		if not isfile(name) then
			local data = game:HttpGet(ASSETS .. name)
			assert(data:sub(2, 4) == "PNG", "not a PNG")
			writefile(name, data)
		end
		return getcustomasset(name)
	end)
	if not ok then warn("Missing picture " .. name .. ": upload it next to SkyMenu.lua") end
	return ok and result or nil
end

local atmosphere = effect("Atmosphere", {Offset = 0.2, Glare = 0.2})
local color = effect("ColorCorrectionEffect", {})
local bloom = effect("BloomEffect", {Size = 16, Threshold = 1.5})
effect("SunRaysEffect", {Intensity = 0.05, Spread = 0.6})
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or make("Clouds", workspace.Terrain)

local times = { -- in order; nil hour = automatic cycle
	{"Auto"}, {"Dawn", 5.3}, {"Sunrise", 6.3}, {"Morning", 8}, {"Forenoon", 10.5},
	{"Noon", 12}, {"Afternoon", 15}, {"Dusk", 17.8}, {"Twilight", 18.4},
	{"Evening", 19.3}, {"Night", 22}, {"Midnight", 0},
}

-- name, cloud cover, haze density, light level, particle type, rate
local weathers = {
	{"Clear", 0.2, 0.28, 1}, {"Cloudy", 0.65, 0.32, 0.9}, {"Overcast", 0.95, 0.38, 0.7},
	{"Drizzly", 0.8, 0.38, 0.75, "rain", 60}, {"Showery", 0.75, 0.36, 0.8, "rain", 130},
	{"Rainy", 0.85, 0.4, 0.7, "rain", 200}, {"Heavy Rain", 0.95, 0.45, 0.6, "rain", 350},
	{"Storm", 1, 0.48, 0.5, "rain", 320}, {"Thunderstorm", 1, 0.5, 0.45, "rain", 350},
	{"Snowy", 0.85, 0.42, 0.9, "snow", 220}, {"Sleet", 0.9, 0.42, 0.75, "rain", 120},
	{"Snow Storm", 0.95, 0.52, 0.75, "snow", 250}, {"Blizzard", 1, 0.65, 0.7, "snow", 350},
	{"Rainbow", 0.4, 0.3, 1}, {"Autumn", 0.45, 0.33, 0.95, "leaf", 25},
	{"Aurora", 0.1, 0.2, 1}, {"Meteor Shower", 0.05, 0.2, 1},
}

-- name, saturation, contrast, bloom, tint
local themes = {
	{"Normal", 0.1, 0.1, 0.3, rgb(255, 255, 255)},
	{"Anemoia", -0.25, -0.05, 0.7, rgb(255, 232, 205)},
	{"Vivid", 0.45, 0.2, 0.4, rgb(255, 255, 255)},
	{"Cinematic", -0.08, 0.25, 0.5, rgb(255, 238, 220)},
	{"Noir", -1, 0.35, 0.2, rgb(235, 235, 235)},
	{"Gothic", -0.45, 0.25, 0.3, rgb(190, 175, 210)},
	{"Frozen", -0.2, 0.1, 0.8, rgb(190, 225, 255)},
	{"Wasteland", -0.35, 0.2, 0.25, rgb(220, 185, 140)},
	{"Cyberpunk", 0.4, 0.35, 1, rgb(215, 160, 255)},
}

local enhanced = false
local pick = {time = times[1], weather = weathers[1], theme = themes[1]}

-- one emitter that follows the camera
local sky = make("Part", nil, {Anchored = true, CanCollide = false, CanQuery = false,
	CanTouch = false, Transparency = 1, Size = Vector3.new(100, 1, 100)})
local emitter = make("ParticleEmitter", sky, {EmissionDirection = Enum.NormalId.Bottom, Rate = 0})
sky.Parent = workspace

local kinds = {
	rain = {color = rgb(180, 200, 230), size = 0.25, speed = 70, life = 0.8, squash = 2.5, spread = 3},
	snow = {color = rgb(255, 255, 255), size = 0.3, speed = 12, life = 4, squash = 0, spread = 25},
	leaf = {color = rgb(215, 110, 35), size = 0.45, speed = 7, life = 6, squash = 0.5, spread = 40},
}

local function setParticles(weather)
	local k = kinds[weather[5]]
	emitter:Clear()
	emitter.Rate = k and weather[6] * (enhanced and 1.4 or 1) or 0
	if not k then return end
	emitter.Color = ColorSequence.new(k.color)
	emitter.Size = NumberSequence.new(k.size)
	emitter.Speed = NumberRange.new(k.speed)
	emitter.Lifetime = NumberRange.new(k.life)
	emitter.Squash = NumberSequence.new(k.squash)
	emitter.SpreadAngle = Vector2.new(k.spread, k.spread)
	emitter.Transparency = NumberSequence.new(0.3)
	if weather[1] == "Blizzard" or weather[1] == "Snow Storm" then
		emitter.Acceleration = Vector3.new(15, 0, 0)
	else
		emitter.Acceleration = Vector3.zero
	end
end

-- rainbow made of 6 curved beams
local bow = make("Part", nil, {Anchored = true, CanCollide = false, CanQuery = false,
	CanTouch = false, Transparency = 1, Size = Vector3.one})
local beams = {}
local bandColors = {rgb(255,60,60), rgb(255,150,40), rgb(255,230,60),
	rgb(80,210,90), rgb(60,140,255), rgb(150,90,220)}
for i, c in ipairs(bandColors) do
	local r = 320 - i * 9
	local a = make("Attachment", bow, {Position = Vector3.new(-r, 0, 0), Axis = Vector3.yAxis})
	local b = make("Attachment", bow, {Position = Vector3.new(r, 0, 0), Axis = -Vector3.yAxis})
	beams[i] = make("Beam", bow, {Attachment0 = a, Attachment1 = b, CurveSize0 = r * 1.2,
		CurveSize1 = r * 1.2, Width0 = 9, Width1 = 9, Segments = 30, FaceCamera = true,
		Color = ColorSequence.new(c), Transparency = NumberSequence.new(0.65), Enabled = false})
end
bow.Parent = workspace

-- aurora: two swirling curtains of thin and bright streaks
effect("Sky", {StarCount = 5000})
local aurora = make("Part", nil, {Anchored = true, CanCollide = false, CanQuery = false,
	CanTouch = false, Transparency = 1, Size = Vector3.one})
local rays = {}

local function gradient(low, middle, high)
	return ColorSequence.new({ColorSequenceKeypoint.new(0, low),
		ColorSequenceKeypoint.new(0.35, middle), ColorSequenceKeypoint.new(1, high)})
end
local looks = {
	gradient(rgb(210, 255, 90), rgb(40, 255, 110), rgb(170, 50, 90)), -- green with red tips
	gradient(rgb(255, 80, 200), rgb(160, 80, 255), rgb(50, 200, 190)), -- pink and purple
}

for layer = 1, 2 do
	for n = 0, 47 do
		local strength = math.random() ^ 2 -- a few rays are much brighter
		local a = make("Attachment", aurora)
		local b = make("Attachment", aurora)
		local beam = make("Beam", aurora, {Attachment0 = a, Attachment1 = b,
			Width0 = 150, Width1 = 150, Segments = 10, -- equal widths: no triangles
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			TextureMode = Enum.TextureMode.Stretch, TextureLength = 1, TextureSpeed = 0, FaceCamera = true,
			LightEmission = 1, LightInfluence = 0, Enabled = false, Color = looks[layer],
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.2, 0.55 - strength * 0.4),
				NumberSequenceKeypoint.new(0.55, 0.65 - strength * 0.3),
				NumberSequenceKeypoint.new(1, 1),
			})})
		table.insert(rays, {a = a, b = b, beam = beam, layer = layer, n = n, strength = strength})
	end
end
aurora.Parent = workspace

local auroraOn = false
local level, shown = 0, -1 -- level: 0 = hidden, 1 = fully visible

-- soft ends on the curtain, scaled by the fade level
local function applyFade()
	for _, ray in ipairs(rays) do
		local edge = math.clamp(math.sin(ray.n / 47 * math.pi) * 1.6, 0, 1)
		local k = level * edge
		local function alpha(base) return 1 - (1 - base) * k end
		ray.beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, alpha(0.55 - ray.strength * 0.4)),
			NumberSequenceKeypoint.new(0.55, alpha(0.65 - ray.strength * 0.3)),
			NumberSequenceKeypoint.new(1, 1),
		})
		ray.beam.Enabled = level > 0
	end
end

game:GetService("RunService").RenderStepped:Connect(function(dt)
	-- about 3 seconds to fade in or out
	level = math.clamp(level + (auroraOn and dt or -dt) / 3, 0, 1)
	if math.abs(level - shown) > 0.02 or ((level == 0 or level == 1) and level ~= shown) then
		shown = level
		applyFade()
	end
	if level == 0 then return end
	aurora.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position)
	local t = os.clock() * 0.6
	for _, ray in ipairs(rays) do
		local u, l = ray.n / 47, ray.layer
		-- S-shaped swirl that sweeps from the horizon toward overhead
		local x = (u - 0.5) * 1300 + math.sin(u * 14 + t + l) * 40
		local z = -650 + l * 90 + math.sin(u * 7 + t * 0.7 + l * 2) * 180
		local y = 110 + l * 70 + u * 170 + math.sin(u * 10 - t) * 45
		local height = 170 + ray.strength * 200 + math.sin(u * 25 + t * 2) * 40
		ray.a.Position = Vector3.new(x, y, z)
		ray.b.Position = Vector3.new(x + 60, y + height, z + 120)
	end
end)

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local function meteor(origin)
	local start = origin + Vector3.new(math.random(-500, 500), math.random(250, 400), math.random(-500, 500))
	local rock = make("Part", nil, {Anchored = true, CanCollide = false, CanQuery = false,
		CanTouch = false, CastShadow = false, Material = Enum.Material.Neon,
		Color = rgb(255, 220, 170), Size = Vector3.new(3, 3, 3), Position = start})
	local top = make("Attachment", rock, {Position = Vector3.new(0, 1.5, 0)})
	local bottom = make("Attachment", rock, {Position = Vector3.new(0, -1.5, 0)})
	make("Trail", rock, {Attachment0 = top, Attachment1 = bottom, Lifetime = 0.5,
		LightEmission = 1, FaceCamera = true, Color = ColorSequence.new(rgb(255, 170, 90)),
		Transparency = NumberSequence.new(0, 1)})
	rock.Parent = workspace
	TweenService:Create(rock, TweenInfo.new(1.5, Enum.EasingStyle.Linear),
		{Position = start + Vector3.new(250, -150, 80)}):Play()
	Debris:AddItem(rock, 2)
end

-- UI
local gui = make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"),
	{Name = "SkyMenu", ResetOnSpawn = false})

local function glass(obj, radius)
	make("UICorner", obj, {CornerRadius = radius})
	make("UIStroke", obj, {Color = Color3.new(1, 1, 1), Transparency = 0.78, Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function sheen(obj)
	make("UIGradient", obj, {Rotation = 60, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(150, 170, 220))})
end

local function button(parent, text, props)
	local b = make("TextButton", parent, {Text = text, Font = Enum.Font.GothamMedium,
		TextSize = 13, TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.9})
	for k, v in pairs(props or {}) do b[k] = v end
	glass(b, UDim.new(0, 10))
	return b
end

local open = button(gui, "Shader", {Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(70, 34)})
local panel = make("ScrollingFrame", gui, {AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 50, 0.52, 0), Size = UDim2.fromOffset(320, 260), Visible = false,
	BackgroundColor3 = rgb(14, 17, 28), BackgroundTransparency = 0.3, BorderSizePixel = 0,
	ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
glass(panel, UDim.new(0, 18))
make("UIPadding", panel, {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8)})
make("UIListLayout", panel, {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Center})
local hint = make("TextLabel", gui, {AnchorPoint = Vector2.new(0.5, 0), Visible = false,
	Position = UDim2.new(0.5, 50, 0.52, 134), Size = UDim2.fromOffset(120, 20),
	BackgroundTransparency = 1, Text = "▲ swipe ▼", Font = Enum.Font.GothamBold,
	TextSize = 13, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5})
open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	hint.Visible = panel.Visible
end)

local enhance = button(panel, "✨ Enhance: OFF",
	{LayoutOrder = 0, Size = UDim2.fromOffset(300, 34)})
enhance.Activated:Connect(function()
	enhanced = not enhanced
	enhance.Text = enhanced and "✨ Enhance: ON" or "✨ Enhance: OFF"
	enhance.BackgroundColor3 = enhanced and rgb(90, 140, 255) or Color3.new(1, 1, 1)
	setParticles(pick.weather)
end)
-- tiny FPS / ping pill, drag it sideways
local pill = make("TextLabel", gui, {AnchorPoint = Vector2.new(0.5, 0), Active = true,
	Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(160, 22),
	BackgroundColor3 = rgb(60, 75, 115), BackgroundTransparency = 0.45,
	Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Color3.new(1, 1, 1),
	Text = "◀ FPS -- | -- ms ▶"})
glass(pill, UDim.new(1, 0))
sheen(pill)

local UIS = game:GetService("UserInputService")
local dragging, startX, startOffset
pill.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging, startX, startOffset = input, input.Position.X, pill.Position.X.Offset
	end
end)
UIS.InputChanged:Connect(function(input)
	local mouse = dragging and dragging.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseMovement
	if input == dragging or mouse then
		local limit = (gui.AbsoluteSize.X - pill.AbsoluteSize.X) / 2
		local x = math.clamp(startOffset + input.Position.X - startX, -limit, limit)
		pill.Position = UDim2.new(0.5, x, 0, 4)
	end
end)
UIS.InputEnded:Connect(function(input)
	if input == dragging then dragging = nil end
end)

local frames, since = 0, os.clock()
game:GetService("RunService").RenderStepped:Connect(function()
	frames += 1
	local passed = os.clock() - since
	if passed >= 0.5 then
		local ping = math.floor(Players.LocalPlayer:GetNetworkPing() * 2000 + 0.5)
		pill.Text = string.format("◀ FPS %d | %d ms ▶", math.floor(frames / passed + 0.5), ping)
		frames, since = 0, os.clock()
	end
end)


local function section(order, title, key, options)
	make("TextLabel", panel, {LayoutOrder = order, Size = UDim2.fromOffset(300, 24),
		BackgroundTransparency = 1, Text = title, Font = Enum.Font.GothamBold,
		TextSize = 15, TextColor3 = Color3.new(1, 1, 1)})
	local grid = make("Frame", panel, {LayoutOrder = order + 1, BackgroundTransparency = 1,
		Size = UDim2.fromOffset(300, math.ceil(#options / 3) * 38)})
	make("UIGridLayout", grid, {CellSize = UDim2.fromOffset(96, 32),
		CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder})
	local all = {}
	for i, option in ipairs(options) do
		all[i] = button(grid, option[1], {LayoutOrder = i})
		all[i].Activated:Connect(function()
			pick[key] = option
			for j, b in ipairs(all) do
				b.BackgroundColor3 = j == i and rgb(90, 140, 255) or Color3.new(1, 1, 1)
			end
			if key == "weather" then setParticles(option) end
		end)
	end
	all[1].BackgroundColor3 = rgb(90, 140, 255)
end

section(1, "TIME", "time", times)
section(3, "WEATHER", "weather", weathers)
section(5, "THEME", "theme", themes)

-- particles move with the camera, so speed can't outrun them
emitter.LockedToPart = true
game:GetService("RunService").RenderStepped:Connect(function()
	local pos = workspace.CurrentCamera.CFrame.Position
	sky.CFrame = CFrame.new(pos + Vector3.new(0, 30, 0))
end)

-- advanced lighting: -5 (darker) to +5 (brighter)
local lightLevel = 0
make("TextLabel", panel, {LayoutOrder = 7, Size = UDim2.fromOffset(300, 24),
	BackgroundTransparency = 1, Text = "LIGHTING", Font = Enum.Font.GothamBold,
	TextSize = 15, TextColor3 = Color3.new(1, 1, 1)})
local row = make("Frame", panel, {LayoutOrder = 8, BackgroundTransparency = 1,
	Size = UDim2.fromOffset(300, 36)})
local minus = button(row, "−", {Size = UDim2.fromOffset(60, 34), TextSize = 22})
local value = button(row, "Normal", {Position = UDim2.fromOffset(68, 0), Size = UDim2.fromOffset(164, 34)})
local plus = button(row, "+", {Position = UDim2.fromOffset(240, 0), Size = UDim2.fromOffset(60, 34), TextSize = 22})

local function setLight(new)
	lightLevel = math.clamp(new, -5, 5)
	value.Text = lightLevel == 0 and "Normal" or string.format("%+d", lightLevel)
	Lighting.ExposureCompensation = lightLevel * 0.2
end
minus.Activated:Connect(function() setLight(lightLevel - 1) end)
plus.Activated:Connect(function() setLight(lightLevel + 1) end)
value.Activated:Connect(function() setLight(0) end) -- tap to reset
setLight(0)

-- wet and snow floors restyle the map's own floor parts; ripples go on top of the wet one
local rings = make("Folder", workspace, {Name = "WeatherRipples"})
local mode, groundParams = nil, nil

-- calmer "Snowy" snowfall; Snow Storm and Blizzard stay heavy
kinds.snow.size = 0.4
for _, weather in ipairs(weathers) do
	if weather[1] == "Snowy" then
		weather[6] = 90
	elseif weather[5] == "snow" then
		weather[6] *= 2.2
	end
end

local baseParticles = setParticles
setParticles = function(weather)
	baseParticles(weather)
	if weather[1] == "Snowy" then
		emitter.Size = NumberSequence.new(0.22)
		emitter.Speed = NumberRange.new(6)
		emitter.Lifetime = NumberRange.new(8)
		emitter.SpreadAngle = Vector2.new(8, 8)
		emitter.Transparency = NumberSequence.new(0.45)
	end
end

-- height of flat, dry ground under (x, z), or nil
local function probe(x, z, fromY, length, params)
	local hit = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -length, 0), params)
	if not hit or hit.Normal.Y < 0.95 or hit.Material == Enum.Material.Water then return nil end
	return hit.Position.Y
end

local RADIUS = {wet = 1900, snow = 1200}
local wetParts, wetCenter = {}, nil

local greened = {} -- greenery restyled by High Graphics -> original look

local function isFloor(part)
	if greened[part] then return false end
	if not part:IsA("BasePart") or part:IsA("Terrain") then return false end
	if not part.CanCollide or part.Transparency > 0.5 or part.CFrame.UpVector.Y < 0.95 then return false end
	local size = part.Size
	if size.X < 4 or size.Z < 4 or size.Y > math.min(size.X, size.Z) then return false end
	local model = part:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then return false end
	local away = (part.Position - wetCenter) * Vector3.new(1, 0, 1)
	return away.Magnitude - math.max(size.X, size.Z) / 2 <= RADIUS[mode]
end

local function soak(part)
	if not wetCenter or wetParts[part] or not isFloor(part) then return end
	local old = {material = part.Material, color = part.Color, reflectance = part.Reflectance}
	if mode == "snow" then
		part.Material = Enum.Material.Snow
		part.Color = rgb(224, 230, 240)
		part.Reflectance = 0
	else
		part.Material = Enum.Material.SmoothPlastic
		part.Color = old.color:Lerp(rgb(20, 26, 34), 0.35)
		part.Reflectance = math.max(old.reflectance, 0.22)
	end
	old.wetColor = part.Color
	wetParts[part] = old
end

local function dry()
	wetCenter = nil
	for part, old in pairs(wetParts) do
		part.Material, part.Reflectance = old.material, old.reflectance
		if part.Color == old.wetColor then part.Color = old.color end -- keep repaints
	end
	table.clear(wetParts)
end

workspace.DescendantAdded:Connect(function(item)
	if wetCenter and item:IsA("BasePart") then task.defer(soak, item) end
end)

local floorOn = true

task.spawn(function()
	while true do
		local kind = pick.weather[5]
		local wantedMode = nil
		if floorOn and kind == "rain" then
			wantedMode = "wet"
		elseif floorOn and kind == "snow" then
			wantedMode = "snow"
		end

		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local skip = {rings}
			for _, other in ipairs(Players:GetPlayers()) do
				if other.Character then table.insert(skip, other.Character) end
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = skip
			params.RespectCanCollide = true
			groundParams = params

			if wantedMode ~= mode then
				dry()
				mode = wantedMode
				if mode then
					wetCenter = root.Position
					for _, item in ipairs(workspace:GetDescendants()) do soak(item) end
				end
			end
		end
		task.wait(0.2)
	end
end)

make("TextLabel", panel, {LayoutOrder = 11, Size = UDim2.fromOffset(300, 24),
	BackgroundTransparency = 1, Text = "EXTRAS", Font = Enum.Font.GothamBold,
	TextSize = 15, TextColor3 = Color3.new(1, 1, 1)})

local floorButton = button(panel, "Floor: ON",
	{LayoutOrder = 12, Size = UDim2.fromOffset(300, 34), BackgroundColor3 = rgb(90, 140, 255)})
floorButton.Activated:Connect(function()
	floorOn = not floorOn
	floorButton.Text = floorOn and "Floor: ON" or "Floor: OFF"
	floorButton.BackgroundColor3 = floorOn and rgb(90, 140, 255) or Color3.new(1, 1, 1)
end)

-- motion blur: stronger the faster the camera turns
local blurOn = false
local blur = make("BlurEffect", Lighting, {Name = "SkyMotionBlur", Size = 0})
local lastLook = workspace.CurrentCamera.CFrame.LookVector
local blurButton = button(panel, "Motion Blur: OFF", {LayoutOrder = 15, Size = UDim2.fromOffset(300, 34)})
blurButton.Activated:Connect(function()
	blurOn = not blurOn
	blurButton.Text = blurOn and "Motion Blur: ON" or "Motion Blur: OFF"
	blurButton.BackgroundColor3 = blurOn and rgb(90, 140, 255) or Color3.new(1, 1, 1)
end)
game:GetService("RunService").RenderStepped:Connect(function(dt)
	local look = workspace.CurrentCamera.CFrame.LookVector
	local turn = math.acos(math.clamp(look:Dot(lastLook), -1, 1)) / math.max(dt, 1 / 240)
	lastLook = look
	local target = blurOn and math.clamp((turn - 0.3) * 4, 0, 14) or 0
	blur.Size += (target - blur.Size) * math.min(dt * 15, 1)
end)

local ripplesOn = true
local ripple = button(panel, "◎ Ripples: ON",
	{LayoutOrder = 13, Size = UDim2.fromOffset(300, 34), BackgroundColor3 = rgb(90, 140, 255)})
ripple.Activated:Connect(function()
	ripplesOn = not ripplesOn
	ripple.Text = ripplesOn and "◎ Ripples: ON" or "◎ Ripples: OFF"
	ripple.BackgroundColor3 = ripplesOn and rgb(90, 140, 255) or Color3.new(1, 1, 1)
end)

local highGraphics, softness = false, Lighting.ShadowSoftness
local graphics = button(panel, "High Graphics: OFF", {LayoutOrder = 14, Size = UDim2.fromOffset(300, 34)})
-- shadow extras: remember the map's own settings so OFF puts them back
local baseAmbient, baseShadows = Lighting.Ambient, Lighting.GlobalShadows
local forcedShadows, baseTechnology = {}, nil

local function setShadowExtras(on)
	if on then
		for _, part in ipairs(workspace:GetDescendants()) do
			if part:IsA("BasePart") and not part:IsA("Terrain")
				and part.Transparency < 0.5 and not part.CastShadow then
				part.CastShadow = true
				table.insert(forcedShadows, part)
			end
		end
		-- "Future" lighting has the sharpest shadows; only some executors allow this
		pcall(function()
			baseTechnology = gethiddenproperty(Lighting, "Technology")
			sethiddenproperty(Lighting, "Technology", Enum.Technology.Future)
		end)
	else
		for _, part in ipairs(forcedShadows) do part.CastShadow = false end
		table.clear(forcedShadows)
		Lighting.Ambient, Lighting.GlobalShadows = baseAmbient, baseShadows
		if baseTechnology then
			pcall(sethiddenproperty, Lighting, "Technology", baseTechnology)
		end
	end
end

graphics.Activated:Connect(function()
	highGraphics = not highGraphics
	setShadowExtras(highGraphics)
	graphics.Text = highGraphics and "High Graphics: ON" or "High Graphics: OFF"
	graphics.BackgroundColor3 = highGraphics and rgb(90, 140, 255) or Color3.new(1, 1, 1)
end)

local function ring(position)
	local radius = 0.4 + math.random() * 0.7
	local line = make("CylinderHandleAdornment", nil, {Adornee = workspace.Terrain,
		CFrame = CFrame.new(position) * CFrame.Angles(math.pi / 2, 0, 0),
		Height = 0.01, Radius = 0.08, InnerRadius = 0.05, Transparency = 0.35,
		Color3 = atmosphere.Color:Lerp(Color3.new(1, 1, 1), 0.45)})
	line.Parent = rings
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(line, info,
		{Radius = radius, InnerRadius = radius * 0.92, Transparency = 1}):Play()
	Debris:AddItem(line, 0.9)
end

task.spawn(function()
	while true do
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if ripplesOn and mode == "wet" and root and groundParams then
			for _ = 1, 6 do
				local x = root.Position.X + math.random(-300, 300) / 10
				local z = root.Position.Z + math.random(-300, 300) / 10
				local y = probe(x, z, root.Position.Y + 60, 200, groundParams)
				if y then ring(Vector3.new(x, y + 0.07, z)) end
			end
		end
		task.wait(0.1)
	end
end)

-- fog slider: 1 = the weather's own fog, 0.1 = almost clear, 5 = very thick
local fog = 1
make("TextLabel", panel, {LayoutOrder = 9, Size = UDim2.fromOffset(300, 24),
	BackgroundTransparency = 1, Text = "FOG", Font = Enum.Font.GothamBold,
	TextSize = 15, TextColor3 = Color3.new(1, 1, 1)})
local bar = button(panel, "", {LayoutOrder = 10, Size = UDim2.fromOffset(300, 34), AutoButtonColor = false})
local fill = make("Frame", bar, {BackgroundColor3 = rgb(90, 140, 255), BorderSizePixel = 0,
	Size = UDim2.fromScale((1 - 0.1) / 4.9, 1)})
make("UICorner", fill, {CornerRadius = UDim.new(0, 10)})
local fogText = make("TextLabel", bar, {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
	ZIndex = 2, Text = "1.0", Font = Enum.Font.GothamMedium, TextSize = 13,
	TextColor3 = Color3.new(1, 1, 1)})

local fogDrag
local function setFog(screenX)
	local alpha = math.clamp((screenX - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
	fog = math.round((0.1 + alpha * 4.9) * 10) / 10
	fill.Size = UDim2.fromScale((fog - 0.1) / 4.9, 1)
	fogText.Text = string.format("%.1f", fog)
end
bar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
		fogDrag = input
		panel.ScrollingEnabled = false -- stops the menu scrolling while you slide
		setFog(input.Position.X)
	end
end)
UIS.InputChanged:Connect(function(input)
	local mouse = fogDrag and fogDrag.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseMovement
	if input == fogDrag or mouse then setFog(input.Position.X) end
end)
UIS.InputEnded:Connect(function(input)
	if input == fogDrag then
		fogDrag = nil
		panel.ScrollingEnabled = true
	end
end)

-- SHADER tab: presets, sliders, screen effects and saved settings
local HttpService = game:GetService("HttpService")
local SAVE_FILE = "shader_settings.json"
local SHADER = {contrast = 0, saturation = 0, warmth = 0, bloom = 0, rays = 0, dof = 0, vignette = 0}
local sliders = {}

local dof = make("DepthOfFieldEffect", Lighting, {Name = "ShaderDepth", FocusDistance = 25,
	InFocusRadius = 40, NearIntensity = 0, FarIntensity = 0, Enabled = false})

-- vignette and movie bars
local screen = make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"),
	{Name = "ShaderScreen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -1})
pcall(function()
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ClipToDeviceSafeArea = false
end)
local shades = {}
local themeVignette = 0
for _, side in ipairs({
	{Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.3), 90},
	{Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.fromScale(1, 0.3), 270},
	{Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(0.22, 1), 0},
	{Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.fromScale(0.22, 1), 180},
}) do
	local frame = make("Frame", screen, {AnchorPoint = side[1], Position = side[2], Size = side[3],
		BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Visible = false})
	make("UIGradient", frame, {Rotation = side[4], Transparency = NumberSequence.new(0, 1)})
	table.insert(shades, frame)
end
local bars = {}
for _, edge in ipairs({0, 1}) do
	table.insert(bars, make("Frame", screen, {AnchorPoint = Vector2.new(0, edge),
		Position = UDim2.fromScale(0, edge), Size = UDim2.fromScale(1, 0.1),
		BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Visible = false}))
end

local function applyVignette()
	for _, frame in ipairs(shades) do
		local amount = math.max(SHADER.vignette, themeVignette)
		frame.Visible = amount > 0
		frame.BackgroundTransparency = 1 - amount
	end
end

local order = 20
local function nextOrder()
	order += 1
	return order
end
local function title(text)
	make("TextLabel", panel, {LayoutOrder = nextOrder(), Size = UDim2.fromOffset(300, 22),
		BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamBold, TextSize = 14,
		TextColor3 = Color3.new(1, 1, 1)})
end

local sliding
local function slider(key, label, low, high)
	local bar = button(panel, "", {LayoutOrder = nextOrder(), Size = UDim2.fromOffset(300, 32),
		AutoButtonColor = false})
	local fill = make("Frame", bar, {BackgroundColor3 = rgb(90, 140, 255),
		BackgroundTransparency = 0.35, BorderSizePixel = 0})
	make("UICorner", fill, {CornerRadius = UDim.new(0, 10)})
	local text = make("TextLabel", bar, {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
		ZIndex = 2, Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Color3.new(1, 1, 1)})
	local function show(value)
		SHADER[key] = math.clamp(value, low, high)
		fill.Size = UDim2.fromScale((SHADER[key] - low) / (high - low), 1)
		text.Text = string.format("%s  %.2f", label, SHADER[key])
		if key == "vignette" then applyVignette() end
	end
	local function drag(screenX)
		local alpha = math.clamp((screenX - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		show(low + alpha * (high - low))
	end
	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1 then
			sliding = {input = input, drag = drag}
			panel.ScrollingEnabled = false
			drag(input.Position.X)
		end
	end)
	sliders[key] = show
	show(0)
end
UIS.InputChanged:Connect(function(input)
	if not sliding then return end
	local mouse = sliding.input.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseMovement
	if input == sliding.input or mouse then sliding.drag(input.Position.X) end
end)
UIS.InputEnded:Connect(function(input)
	if sliding and input == sliding.input then
		sliding = nil
		panel.ScrollingEnabled = true
	end
end)

-- contrast, saturation, warmth, bloom, rays, depth, vignette
local presets = {
	{"Off", 0, 0, 0, 0, 0, 0, 0},
	{"Realistic", 0.08, 0.05, 0.1, 0.15, 0.06, 0.08, 0.2},
	{"Cinematic", 0.2, -0.1, 0.15, 0.3, 0.08, 0.2, 0.5},
	{"Golden Hour", 0.12, 0.18, 0.7, 0.5, 0.2, 0.05, 0.3},
	{"Cold Night", 0.15, -0.15, -0.7, 0.35, 0, 0.1, 0.45},
	{"Vivid", 0.18, 0.45, 0.05, 0.3, 0.1, 0, 0.1},
	{"Dreamy", -0.08, 0.1, 0.25, 1.1, 0.15, 0.3, 0.25},
	{"Horror", 0.3, -0.6, -0.25, 0, 0, 0.15, 0.8},
}
local keys = {"contrast", "saturation", "warmth", "bloom", "rays", "dof", "vignette"}

title("PRESETS")
local grid = make("Frame", panel, {LayoutOrder = nextOrder(), BackgroundTransparency = 1,
	Size = UDim2.fromOffset(300, math.ceil(#presets / 3) * 38)})
make("UIGridLayout", grid, {CellSize = UDim2.fromOffset(96, 32),
	CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder})
local presetButtons = {}
for i, preset in ipairs(presets) do
	presetButtons[i] = button(grid, preset[1], {LayoutOrder = i})
end

title("FINE TUNE")
slider("contrast", "Contrast", -0.3, 0.5)
slider("saturation", "Saturation", -1, 1)
slider("warmth", "Warmth", -1, 1)
slider("bloom", "Glow", 0, 2)
slider("rays", "Sun Rays", 0, 0.4)
slider("dof", "Background Blur", 0, 1)
slider("vignette", "Vignette", 0, 1)

for i, preset in ipairs(presets) do
	presetButtons[i].Activated:Connect(function()
		for index, key in ipairs(keys) do sliders[key](preset[index + 1]) end
		for j, other in ipairs(presetButtons) do
			other.BackgroundColor3 = j == i and rgb(90, 140, 255) or Color3.new(1, 1, 1)
		end
	end)
end

local barsButton = button(panel, "Movie Bars: OFF", {LayoutOrder = nextOrder(), Size = UDim2.fromOffset(300, 34)})
barsButton.Activated:Connect(function()
	local on = not bars[1].Visible
	for _, frame in ipairs(bars) do frame.Visible = on end
	barsButton.Text = on and "Movie Bars: ON" or "Movie Bars: OFF"
end)

local saveButton = button(panel, "Save Shader Settings", {LayoutOrder = nextOrder(), Size = UDim2.fromOffset(300, 34)})
saveButton.Activated:Connect(function()
	local ok = writefile and pcall(writefile, SAVE_FILE, HttpService:JSONEncode(SHADER))
	saveButton.Text = ok and "Saved" or "Your executor cannot save files"
	task.delay(2, function() saveButton.Text = "Save Shader Settings" end)
end)

if isfile and readfile and isfile(SAVE_FILE) then
	local ok, saved = pcall(function() return HttpService:JSONDecode(readfile(SAVE_FILE)) end)
	if ok and type(saved) == "table" then
		for _, key in ipairs(keys) do
			if type(saved[key]) == "number" then sliders[key](saved[key]) end
		end
	end
end

local cloudCover -- set by the custom clouds
local RunService = game:GetService("RunService")
-- CUSTOM CLOUDS: shaped from smoke beams and balls that follow the camera
do
	local types = {{"Auto"}, {"Off"}, {"Cumulus"}, {"Storm Tower"}, {"Cirrus"}, {"Fish Scale"},
		{"Halo"}, {"Stratus"}, {"Stratocumulus"}, {"Altostratus"}, {"Mammatus"}, {"Sun Rays"},
		{"Storm Front"}, {"Night Shine"}}
	local auto = {Clear = "Cumulus", Cloudy = "Stratocumulus", Overcast = "Altostratus",
		Drizzly = "Stratus", Showery = "Stratocumulus", Rainy = "Stratocumulus",
		["Heavy Rain"] = "Storm Front", Storm = "Mammatus", Thunderstorm = "Storm Tower",
		Snowy = "Altostratus", Sleet = "Stratus", ["Snow Storm"] = "Altostratus",
		Blizzard = "Altostratus", Rainbow = "Cumulus", Autumn = "Cirrus"}
	-- Roblox's own cloud cover behind each shape
	local cover = {Cumulus = 0.2, ["Storm Tower"] = 0.5, Cirrus = 0, ["Fish Scale"] = 0, Halo = 0.15,
		Stratus = 0.55, Stratocumulus = 0.6, Altostratus = 0.8, Mammatus = 0.75, ["Sun Rays"] = 0.7,
		["Storm Front"] = 0.85, ["Night Shine"] = 0}
	pick.cloud = types[1]
	section(16, "CLOUDS", "cloud", types)

	local anchor, halo, balls, shown = nil, nil, {}, nil
	local bolts = {}
	local R = Random.new(7)
	local function r(a, b) return R:NextNumber(a, b) end

	local function hidden()
		local part = make("Part", nil, {Anchored = true, CanCollide = false, CanQuery = false,
			CanTouch = false, Transparency = 1, Size = Vector3.one})
		part.Parent = workspace
		return part
	end

	local SCALE = 0.55 -- closer clouds look the same size but are not lost in haze
	local function streak(parent, from, to, width, color3, alpha, curve, glow)
		from, to, width = from * SCALE, to * SCALE, width * SCALE
		curve, alpha = curve and curve * SCALE, alpha * 0.7
		local a = make("Attachment", parent, {Position = from})
		local b = make("Attachment", parent, {Position = to})
		return make("Beam", parent, {Attachment0 = a, Attachment1 = b, Width0 = width, Width1 = width,
			Texture = "rbxasset://textures/particles/smoke_main.dds", TextureMode = Enum.TextureMode.Stretch,
			TextureLength = 1, TextureSpeed = 0, FaceCamera = true, Segments = curve and 12 or 2,
			CurveSize0 = curve or 0, CurveSize1 = -(curve or 0), Color = ColorSequence.new(color3),
			LightInfluence = 0, LightEmission = glow or 0,
			Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.3, alpha), NumberSequenceKeypoint.new(0.7, alpha),
				NumberSequenceKeypoint.new(1, 1)})})
	end

	local mist = picture("cloud_mist.png")
	local function puff(pos, width, color3, alpha, height, tilt)
		local w, h = width * SCALE * 1.35, (height or width * 0.75) * SCALE * 1.35
		local part = make("Part", nil, {Anchored = true, CanCollide = false, CanQuery = false,
			CanTouch = false, CastShadow = false, Transparency = 1, Size = Vector3.one})
		if mist then
			local board = make("BillboardGui", part, {Size = UDim2.fromScale(w, h), LightInfluence = 0,
				Brightness = 1})
			make("ImageLabel", board, {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
				Image = mist, ImageColor3 = color3, ImageTransparency = math.clamp(alpha * 0.8, 0, 0.9),
				Rotation = tilt or R:NextInteger(-8, 8)})
		else -- plain shape if the picture is missing
			part.Transparency, part.Color, part.Size = math.clamp(alpha, 0.05, 0.9), color3, Vector3.new(w, h, w) * 0.7
			make("SpecialMesh", part, {MeshType = Enum.MeshType.Sphere})
		end
		part.Parent = workspace
		table.insert(balls, {part = part, offset = pos * SCALE})
	end

	local function around(low, high, y)
		local angle, radius = r(0, math.pi * 2), math.sqrt(r((low / high) ^ 2, 1)) * high
		return Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius)
	end

	local function build(name, phase)
		if anchor then anchor:Destroy() end
		if halo then halo:Destroy() halo = nil end
		for _, ball in ipairs(balls) do ball.part:Destroy() end
		table.clear(balls)
		table.clear(bolts)
		anchor = nil
		if not name then return end
		anchor = hidden()

		local sunset, night = phase == "sunset", phase == "night"
		local white = night and rgb(70, 82, 118) or sunset and rgb(255, 172, 122) or rgb(255, 255, 255)
		local shade = night and rgb(40, 48, 76) or sunset and rgb(150, 92, 132) or rgb(176, 188, 208)
		local dark = night and rgb(22, 28, 48) or sunset and rgb(108, 70, 108) or rgb(96, 110, 134)

		if name == "Cumulus" then
			for _ = 1, 14 do
				local middle = around(260, 800, r(240, 320))
				for _ = 1, 6 do -- glowing gold underside at sunset
					puff(middle + Vector3.new(r(-80, 80), 0, r(-80, 80)), r(80, 120),
						sunset and rgb(255, 164, 62) or shade, sunset and 0.25 or 0.15)
				end
				for _ = 1, 9 do
					puff(middle + Vector3.new(r(-60, 60), r(22, 80), r(-60, 60)), r(70, 120),
						sunset and rgb(82, 72, 98) or white, 0.08)
				end
			end
		elseif name == "Storm Tower" then
			local middle = Vector3.new(0, 0, -720)
			for _ = 1, 110 do
				local h = r(0, 1)
				local spread = h > 0.8 and 300 or 90 + h * 70
				local y = 150 + h * 420
				puff(middle + Vector3.new(r(-spread, spread), y, r(-90, 90)), r(120, 190),
					h < 0.25 and dark or h < 0.55 and shade or white, 0.12)
			end
			for i = -3, 3 do
				local x = i * 38 + r(-15, 15)
				streak(anchor, middle + Vector3.new(x, 160, 0), middle + Vector3.new(x - 25, 0, 0), 60, dark, 0.55)
			end
			local from = middle + Vector3.new(30, 170, 40)
			for _ = 1, 5 do
				local to = from + Vector3.new(r(-35, 35), -34, 0)
				local bolt = streak(anchor, from, to, 14, rgb(230, 235, 255), 0, nil, 1)
				bolt.Enabled = false
				table.insert(bolts, bolt)
				from = to
			end
		elseif name == "Cirrus" or name == "Night Shine" then
			local glowing = name == "Night Shine"
			for _ = 1, 24 do
				local start = around(100, 750, r(380, 470))
				local tilt = r(-30, -12)
				for i = 0, 4 do
					puff(start + Vector3.new(i * 55, i * 9, i * 12), r(150, 240),
						glowing and rgb(150, 205, 255) or white, 0.35 + i * 0.1, r(28, 50), tilt)
				end
			end
		elseif name == "Fish Scale" then
			for x = -9, 9 do
				for z = -9, 9 do
					if r(0, 1) > 0.12 then
						puff(Vector3.new(x * 58 + r(-10, 10), 400, z * 58 + r(-10, 10)), r(34, 52), white, 0.25, 26)
					end
				end
			end
		elseif name == "Halo" then
			for _ = 1, 30 do puff(around(0, 750, r(430, 470)), r(260, 380), white, 0.88, 80) end
			halo = hidden()
			for _, ring in ipairs({{196, rgb(255, 170, 130)}, {205, rgb(255, 245, 210)}, {214, rgb(150, 190, 255)}}) do
				for i = 1, 40 do
					local a, b = (i - 1) / 40 * math.pi * 2, (i + 0.4) / 40 * math.pi * 2
					streak(halo, Vector3.new(math.cos(a), math.sin(a), 0) * ring[1] + Vector3.new(0, 0, -500),
						Vector3.new(math.cos(b), math.sin(b), 0) * ring[1] + Vector3.new(0, 0, -500),
						9, ring[2], 0.45, nil, 1)
				end
			end
		elseif name == "Stratus" then
			for _ = 1, 75 do
				puff(around(0, 800, r(300, 370)), r(330, 520), r(0, 1) > 0.5 and white or shade, 0.4, r(55, 90), 0)
			end
		elseif name == "Stratocumulus" or name == "Altostratus" then
			local soft = name == "Altostratus"
			for _ = 1, soft and 60 or 110 do
				local pos = around(0, 800, r(330, 370))
				puff(pos, soft and r(300, 420) or r(120, 200), soft and shade or (r(0, 1) > 0.5 and white or dark),
					soft and 0.7 or 0.2, soft and 110 or 70)
			end
		elseif name == "Mammatus" then
			local lows = sunset and {rgb(255, 140, 80), rgb(255, 112, 92), rgb(232, 130, 122)}
				or {dark, shade, dark:Lerp(shade, 0.5)}
			for x = -6, 6 do
				for z = -6, 6 do
					local size = r(48, 96)
					local offset = Vector3.new(x * 70 + r(-22, 22), 400 + r(-12, 12), z * 70 + r(-22, 22))
					puff(offset, size * 1.15, lows[R:NextInteger(1, 3)], 0.05, size)
				end
			end
			for _ = 1, 55 do puff(around(0, 650, r(430, 450)), r(220, 320), sunset and rgb(128, 84, 140) or shade, 0.25, 90) end
		elseif name == "Sun Rays" then
			for _ = 1, 100 do
				local pos = around(0, 800, r(340, 390))
				if (pos - Vector3.new(0, pos.Y, -500)).Magnitude > 170 then puff(pos, r(160, 240), dark, 0.15, 80) end
			end
			for _ = 1, 14 do
				local top = Vector3.new(r(-90, 90), 370, -500 + r(-60, 60))
				streak(anchor, top, top + Vector3.new(top.X * 2 + r(-90, 90), -390, r(-40, 90)),
					r(20, 60), rgb(235, 240, 250), 0.8, nil, 1)
			end
		elseif name == "Storm Front" then
			local deep, mid = rgb(32, 52, 92), rgb(68, 96, 142)
			for _ = 1, 130 do
				local pos = around(0, 800, 0)
				local far = pos.Magnitude / 800
				puff(pos + Vector3.new(0, 390 - far * 190 + r(-25, 25), 0), r(150, 240), far > 0.55 and deep or mid, 0.1, 100)
			end
			for i = 1, 60 do -- rosy rain curtains on the horizon
				local a = i / 60 * math.pi * 2
				local top = Vector3.new(math.cos(a) * 760, 170, math.sin(a) * 760)
				streak(anchor, top, top - Vector3.new(r(-30, 30), 180, 0), r(45, 90), rgb(214, 132, 176), 0.6, nil, 0.5)
			end
		end
	end

	local nextBolt = 0
	RunService.RenderStepped:Connect(function()
		if not anchor then return end
		local camera = workspace.CurrentCamera.CFrame.Position
		anchor.CFrame = CFrame.new(camera)
		if #balls > 0 then
			local parts, frames = {}, {}
			for i, ball in ipairs(balls) do
				parts[i], frames[i] = ball.part, CFrame.new(camera + ball.offset)
			end
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
		if halo then
			local sun = Lighting:GetSunDirection()
			halo.CFrame = CFrame.lookAt(camera, camera + sun)
		end
		if #bolts > 0 and os.clock() > nextBolt then
			for _, bolt in ipairs(bolts) do bolt.Enabled = true end
			local flashing = table.clone(bolts)
			task.delay(0.18, function()
				for _, bolt in ipairs(flashing) do bolt.Enabled = false end
			end)
			nextBolt = os.clock() + R:NextNumber(3, 8)
		end
	end)

	task.spawn(function()
		while true do
			local name = pick.cloud[1]
			if name == "Auto" then name = auto[pick.weather[1]] end
			if name == "Off" then name = nil end
			local hour = pick.time[2] or (workspace:GetServerTimeNow() / (DAY_MINUTES * 60) * 24) % 24
			local phase = (hour < 5 or hour > 19.5) and "night"
				or (hour <= 7.5 or hour >= 16.5) and "sunset" or "day"
			local key = name and (name .. phase) or "none"
			if key ~= shown then
				shown = key
				local ok, problem = pcall(build, name, phase)
				if ok then
					print("Clouds built:", name or "none", "parts:", #balls)
				else
					warn("Cloud error:", problem)
				end
				cloudCover = name and cover[name]
			end
			task.wait(0.5)
		end
	end)
end

-- SCREEN EFFECTS: theme extras, film grain, sun glare and sun reflection
local finishTheme
do
	local white = Color3.new(1, 1, 1)
	local veil = make("Frame", screen, {Size = UDim2.fromScale(1, 1), BorderSizePixel = 0,
		BackgroundColor3 = rgb(160, 156, 170), BackgroundTransparency = 1})
	local grain, scratches, flare = {}, {}, {}
	for i = 1, 90 do
		grain[i] = make("Frame", screen, {Size = UDim2.fromOffset(2, 2), BorderSizePixel = 0,
			BackgroundTransparency = 0.6, Visible = false})
	end
	for i = 1, 3 do
		scratches[i] = make("Frame", screen, {Size = UDim2.new(0, 1, 1, 0), BorderSizePixel = 0,
			BackgroundColor3 = white, BackgroundTransparency = 0.75, Visible = false})
	end

	-- lens glare: one painted starburst plus a few small lens spots
	local flarePicture = picture("sun_flare.png")
	local burst
	if flarePicture then
		burst = make("ImageLabel", screen, {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
			Image = flarePicture, Visible = false})
		table.insert(flare, {frame = burst, along = 0})
		for _, spot in ipairs({{0.62, 10, 13, rgb(140, 200, 255), 0.6}, {1.1, 22, 16, rgb(90, 220, 210), 0.84},
			{1.6, 52, 21, rgb(90, 220, 200), 0.88}}) do
			local frame = make("Frame", screen, {AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0,
				Size = UDim2.fromOffset(spot[2], spot[3]), BackgroundColor3 = spot[4],
				BackgroundTransparency = spot[5], Visible = false})
			make("UICorner", frame, {CornerRadius = UDim.new(1, 0)})
			table.insert(flare, {frame = frame, along = spot[1]})
		end
	end

	local glints = make("Folder", workspace, {Name = "SunReflection"})
	local strip = {}
	for i = 1, 110 do
		strip[i] = make("Part", nil, {Anchored = true, CanCollide = false, CanQuery = false,
			CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Transparency = 1,
			Color = rgb(255, 208, 140), Size = Vector3.new(1, 0.05, 1)})
		strip[i].Parent = glints
	end

	local glareOn, reflectOn = true, true
	local function toggle(order, label, apply)
		local state = true
		local b = button(panel, label .. ": ON", {LayoutOrder = order, Size = UDim2.fromOffset(300, 34),
			BackgroundColor3 = rgb(90, 140, 255)})
		b.Activated:Connect(function()
			state = not state
			apply(state)
			b.Text = label .. (state and ": ON" or ": OFF")
			b.BackgroundColor3 = state and rgb(90, 140, 255) or white
		end)
	end
	toggle(18, "Sun Glare", function(on) glareOn = on end)
	toggle(19, "Sun Reflection", function(on) reflectOn = on end)

	local function sunUp()
		local sun = Lighting:GetSunDirection()
		local wet = pick.weather[5] ~= nil or pick.weather[1] == "Overcast"
		return sun, highGraphics and sun.Y > 0.02 and not wet
	end

	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		local sun, lit = sunUp()
		local origin = camera.CFrame.Position
		local point, onScreen = camera:WorldToViewportPoint(origin + sun * 1000)
		local show = glareOn and lit and onScreen
		if show then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = {Players.LocalPlayer.Character, glints}
			show = workspace:Raycast(origin, sun * 1000, params) == nil
		end
		if burst then -- golden when the sun is low
			local size = camera.ViewportSize.Y * 1.7
			burst.Size = UDim2.fromOffset(size, size)
			burst.ImageColor3 = sun.Y < 0.3 and rgb(255, 196, 110) or white
		end
		local spot = Vector2.new(point.X, point.Y)
		local middle = camera.ViewportSize / 2
		for _, item in ipairs(flare) do
			item.frame.Visible = show
			local at = spot:Lerp(middle, item.along)
			item.frame.Position = UDim2.fromOffset(at.X, at.Y)
		end
	end)

	task.spawn(function()
		while true do
			local sun, lit = sunUp()
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local ahead = Vector3.new(sun.X, 0, sun.Z)
			local on = reflectOn and lit and sun.Y < 0.75 and root and groundParams and ahead.Magnitude > 0.1
			if on then ahead = ahead.Unit end
			for i, part in ipairs(strip) do
				local y
				if on then
					local distance = 4 + i * 1.6
					local x = root.Position.X + ahead.X * distance
					local z = root.Position.Z + ahead.Z * distance
					y = probe(x, z, root.Position.Y + 8, 60, groundParams)
					if y then
						part.Size = Vector3.new(0.5 + math.random() * (1.5 + i * 0.07), 0.05, 0.3)
						local side = Vector3.new(-ahead.Z, 0, ahead.X) * (math.random(-100, 100) / 100) * (0.5 + i * 0.03)
						local spot = Vector3.new(x, y + 0.07, z) + side
						part.CFrame = CFrame.lookAt(spot, spot + ahead)
					end
				end
				part.Transparency = y and 0.45 + math.random() * 0.45 or 1
			end
			task.wait(0.12)
		end
	end)

	-- blowing dust for Wasteland
	local dustPart = make("Part", nil, {Anchored = true, CanCollide = false, CanQuery = false,
		CanTouch = false, Transparency = 1, Size = Vector3.new(90, 20, 90)})
	local dust = make("ParticleEmitter", dustPart, {Rate = 0, Color = ColorSequence.new(rgb(176, 138, 90)),
		Size = NumberSequence.new(0.5, 2), Transparency = NumberSequence.new(0.7, 1),
		Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(1, 3),
		Acceleration = Vector3.new(9, 0, 3), SpreadAngle = Vector2.new(180, 180)})
	dustPart.Parent = workspace

	local muted = {} -- the game's own color filters, paused while Noir is on
	local nextGrain = 0

	-- runs last every tick, so the theme wins over weather, sliders and High Graphics
	finishTheme = function(name, sunRays)
		local noir, gothic, old = name == "Noir", name == "Gothic", name == "Anemoia"
		local waste = name == "Wasteland"

		if noir then
			for _, holder in ipairs({Lighting, workspace.CurrentCamera}) do
				for _, item in ipairs(holder:GetChildren()) do
					if item:IsA("ColorCorrectionEffect") and item ~= color and item.Enabled then
						muted[item] = true
						item.Enabled = false
					end
				end
			end
			color.Saturation, color.Contrast = -1, 0.42
			color.TintColor = rgb(236, 236, 236)
			color.Brightness += math.random(-15, 15) / 1000 -- old film flicker
			bloom.Intensity = 0.3
			sunRays.Intensity = 0
		elseif next(muted) then
			for item in pairs(muted) do item.Enabled = true end
			table.clear(muted)
		end

		if gothic then -- faded, matte and hazy
			color.Saturation, color.Contrast = -0.55, -0.12
			color.TintColor = rgb(212, 212, 222)
			color.Brightness = 0.02
			bloom.Intensity = 0.9
			atmosphere.Density, atmosphere.Haze = math.max(atmosphere.Density, 0.34), 2.2
			atmosphere.Color, atmosphere.Decay = rgb(172, 166, 184), rgb(108, 112, 120)
		elseif old then -- warm, soft memory
			color.Saturation, color.Contrast = -0.18, -0.1
			color.TintColor = rgb(255, 228, 198)
			color.Brightness = 0.04
			bloom.Intensity = 1
			atmosphere.Haze = 2
			atmosphere.Color = atmosphere.Color:Lerp(rgb(255, 206, 170), 0.6)
			atmosphere.Decay = rgb(118, 160, 165)
		elseif waste then
			color.Saturation, color.Contrast = -0.3, 0.22
			color.TintColor = rgb(255, 212, 156)
			atmosphere.Density, atmosphere.Haze = 0.42, 2.8
			atmosphere.Color, atmosphere.Decay = rgb(198, 152, 100), rgb(116, 82, 54)
			clouds.Color = rgb(170, 130, 92)
		end

		local camera = workspace.CurrentCamera
		dustPart.CFrame = CFrame.new(camera.CFrame.Position)
		dust.Rate = waste and 70 or 0
		veil.BackgroundTransparency = gothic and 0.9 or old and 0.95 or 1

		local strength = noir and 0.65 or gothic and 0.4 or old and 0.35 or waste and 0.35 or 0
		if strength ~= themeVignette then
			themeVignette = strength
			applyVignette()
		end

		if os.clock() < nextGrain then return end
		nextGrain = os.clock() + 0.09
		local size = camera.ViewportSize
		for _, speck in ipairs(grain) do
			speck.Visible = noir or gothic or old
			speck.Position = UDim2.fromOffset(math.random(0, size.X), math.random(0, size.Y))
			speck.BackgroundColor3 = math.random() > 0.5 and white or Color3.new(0, 0, 0)
		end
		for _, line in ipairs(scratches) do
			line.Visible = noir and math.random() > 0.6
			line.Position = UDim2.fromOffset(math.random(0, size.X), 0)
		end
	end
end

-- side tabs: each one shows its own rows of the menu
local tabs = {
	{"Shader", {{21, 99}}},
	{"☀ Time", {{1, 2}, {7, 8}}},
	{"☁ Weather", {{3, 4}, {9, 10}, {16, 17}}},
	{"◐ Themes", {{5, 6}}},
	{"Extras", {{0, 0}, {11, 15}, {18, 19}}},
}
local sidebar = make("Frame", gui, {AnchorPoint = Vector2.new(1, 0.5), Visible = false,
	Position = UDim2.new(0.5, -116, 0.52, 0), Size = UDim2.fromOffset(96, 260),
	BackgroundColor3 = rgb(14, 17, 28), BackgroundTransparency = 0.3})
glass(sidebar, UDim.new(0, 18))
make("UIListLayout", sidebar, {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center})

local tabButtons = {}
local function showTab(index)
	for _, child in ipairs(panel:GetChildren()) do
		if child:IsA("GuiObject") then
			local visible = false
			for _, range in ipairs(tabs[index][2]) do
				if child.LayoutOrder >= range[1] and child.LayoutOrder <= range[2] then visible = true end
			end
			child.Visible = visible
		end
	end
	panel.CanvasPosition = Vector2.zero
	for i, tab in ipairs(tabButtons) do
		tab.BackgroundColor3 = i == index and rgb(90, 140, 255) or Color3.new(1, 1, 1)
		tab.BackgroundTransparency = i == index and 0.35 or 0.9
	end
end
for i, tab in ipairs(tabs) do
	tabButtons[i] = button(sidebar, tab[1], {LayoutOrder = i, Size = UDim2.fromOffset(84, 40), TextSize = 12})
	tabButtons[i].Activated:Connect(function() showTab(i) end)
end
panel:GetPropertyChangedSignal("Visible"):Connect(function() sidebar.Visible = panel.Visible end)
showTab(1)

-- REFERENCE LOOKS: only active while High Graphics is ON
local LOOKS = {
	day = {density = 0.26, haze = 0.6, glare = 0.4, air = rgb(198, 214, 232), decay = rgb(120, 150, 196),
		ambient = rgb(128, 140, 158), brightness = 3, tint = rgb(255, 253, 248), sat = 0.04, con = 0.04,
		bloom = 0.25, rays = 0.22, cover = 0.62, cloudDensity = 0.72, cloud = rgb(255, 255, 255),
		leaf = {rgb(72, 148, 42), rgb(92, 166, 48)}, ground = rgb(84, 148, 46)},
	golden = {density = 0.3, haze = 1.6, glare = 1.2, air = rgb(255, 188, 112), decay = rgb(138, 118, 205),
		ambient = rgb(176, 138, 128), brightness = 2.6, tint = rgb(255, 230, 196), sat = 0.08, con = 0.06,
		bloom = 0.8, rays = 0.32, cover = 0.35, cloudDensity = 0.4, cloud = rgb(255, 214, 170),
		leaf = {rgb(150, 138, 40), rgb(184, 142, 36), rgb(108, 128, 42)}, ground = rgb(118, 122, 42)},
	rain = {density = 0.44, haze = 2.3, glare = 0, air = rgb(164, 192, 180), decay = rgb(92, 120, 110),
		ambient = rgb(112, 132, 126), brightness = 1.5, tint = rgb(226, 244, 236), sat = 0.06, con = 0.1,
		bloom = 0.3, rays = 0, cover = 1, cloudDensity = 0.75, cloud = rgb(150, 162, 168),
		leaf = {rgb(44, 102, 52), rgb(60, 124, 60)}, ground = rgb(50, 104, 52)},
	snow = {density = 0.46, haze = 2.6, glare = 0, air = rgb(214, 222, 232), decay = rgb(186, 198, 214),
		ambient = rgb(168, 176, 190), brightness = 1.8, tint = rgb(232, 240, 255), sat = -0.35, con = 0.02,
		bloom = 0.35, rays = 0, cover = 1, cloudDensity = 0.55, cloud = rgb(218, 224, 232),
		leaf = {rgb(232, 238, 248), rgb(206, 214, 226)}, ground = rgb(230, 236, 246)},
	autumn = {density = 0.38, haze = 2, glare = 0.3, air = rgb(255, 196, 148), decay = rgb(190, 120, 90),
		ambient = rgb(150, 110, 92), brightness = 2.3, tint = rgb(255, 226, 196), sat = 0.28, con = 0.14,
		bloom = 0.45, rays = 0.15, cover = 0.6, cloudDensity = 0.45, cloud = rgb(255, 228, 208),
		leaf = {rgb(196, 58, 28), rgb(226, 118, 26), rgb(236, 172, 38), rgb(160, 40, 30)},
		ground = rgb(156, 86, 38)},
}
LOOKS.wasteland = {density = 0.42, haze = 2.8, glare = 0.4, air = rgb(198, 152, 100), decay = rgb(116, 82, 54),
	ambient = rgb(140, 108, 80), brightness = 2.4, tint = rgb(255, 214, 160), sat = 0, con = 0.1,
	bloom = 0.2, rays = 0.1, cover = 0.4, cloudDensity = 0.4, cloud = rgb(170, 130, 92),
	leaf = {rgb(112, 82, 46), rgb(138, 104, 58), rgb(88, 66, 42)}, ground = rgb(150, 116, 74)}
LOOKS.gothic = {density = 0.34, haze = 2.2, glare = 0, air = rgb(172, 166, 184), decay = rgb(108, 112, 120),
	ambient = rgb(128, 126, 140), brightness = 1.6, tint = rgb(214, 212, 226), sat = 0, con = 0,
	bloom = 0.5, rays = 0.1, cover = 0.9, cloudDensity = 0.5, cloud = rgb(178, 172, 188),
	leaf = {rgb(70, 88, 70), rgb(86, 102, 82)}, ground = rgb(92, 104, 82)}
local TERRAIN = {Enum.Material.Grass, Enum.Material.LeafyGrass, Enum.Material.Ground}
local terrainColors = {}
for _, material in ipairs(TERRAIN) do terrainColors[material] = workspace.Terrain:GetMaterialColor(material) end
local flowers = make("Folder", workspace, {Name = "ShaderFlowers"})
local look, sceneName = nil, nil
local particleKey

local function isGreen(part)
	if not part:IsA("BasePart") or part:IsA("Terrain") or part.Transparency > 0.9 then return false end
	local model = part:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then return false end
	if part.Material == Enum.Material.Grass or part.Material == Enum.Material.LeafyGrass then return true end
	local name, c = part.Name:lower(), part.Color
	if name:find("leaf") or name:find("leaves") or name:find("bush") then return true end
	return c.G > c.R * 1.08 and c.G > c.B * 1.08
end

local function restoreScene()
	for part, old in pairs(greened) do
		part.Material, part.Reflectance = old.material, old.reflectance
		if part.Color == old.styled then part.Color = old.color end
	end
	table.clear(greened)
	for material, value in pairs(terrainColors) do workspace.Terrain:SetMaterialColor(material, value) end
	flowers:ClearAllChildren()
end

local function paintScene(center)
	for _, part in ipairs(workspace:GetDescendants()) do
		if isGreen(part) and ((part.Position - center) * Vector3.new(1, 0, 1)).Magnitude <= 1200 then
			local old = {material = part.Material, color = part.Color, reflectance = part.Reflectance}
			local size = part.Size
			local flat = size.Y <= math.min(size.X, size.Z) and math.max(size.X, size.Z) > 16
			local pick_ = (math.floor(part.Position.X) * 7 + math.floor(part.Position.Z) * 13) % #look.leaf + 1
			part.Color = flat and look.ground or look.leaf[pick_]
			if sceneName == "snow" then part.Material = Enum.Material.Snow end
			if sceneName == "rain" then part.Reflectance = math.max(old.reflectance, 0.08) end
			old.styled = part.Color
			greened[part] = old
		end
	end
	for material in pairs(terrainColors) do workspace.Terrain:SetMaterialColor(material, look.ground) end
end

-- flower beds on the grass around you, for the golden hour look
local BLOOMS = {rgb(232, 62, 108), rgb(255, 196, 36), rgb(214, 40, 52), rgb(255, 130, 176), rgb(255, 222, 70)}
local flowerCenter
local function plantFlowers(root)
	flowers:ClearAllChildren()
	flowerCenter = root.Position
	local skip = {flowers, rings}
	for _, other in ipairs(Players:GetPlayers()) do
		if other.Character then table.insert(skip, other.Character) end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	for _ = 1, 90 do -- clumps of up to four
		local x = root.Position.X + math.random(-60, 60)
		local z = root.Position.Z + math.random(-60, 60)
		local bloomColor = BLOOMS[math.random(#BLOOMS)]
		for _ = 1, 4 do
			local from = Vector3.new(x + math.random(-15, 15) / 10, root.Position.Y + 30,
				z + math.random(-15, 15) / 10)
			local hit = workspace:Raycast(from, Vector3.new(0, -80, 0), params)
			if hit and hit.Normal.Y > 0.9 and (greened[hit.Instance] or hit.Material == Enum.Material.Grass
				or hit.Material == Enum.Material.LeafyGrass) then
				local flower = make("Part", nil, {Shape = Enum.PartType.Ball, Anchored = true,
					CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
					Material = Enum.Material.SmoothPlastic, Color = bloomColor,
					Size = Vector3.one * (0.35 + math.random() * 0.25),
					Position = hit.Position + Vector3.new(0, 0.3, 0)})
				flower.Parent = flowers
			end
		end
	end
end

task.spawn(function()
	while true do
		local weather, name = pick.weather, nil
		if highGraphics then
			local hour = pick.time[2] or (workspace:GetServerTimeNow() / (DAY_MINUTES * 60) * 24) % 24
			if pick.theme[1] == "Wasteland" or pick.theme[1] == "Gothic" then
				name = pick.theme[1]:lower()
			elseif weather[5] == "rain" then
				name = "rain"
			elseif weather[5] == "snow" then
				name = "snow"
			elseif weather[1] == "Autumn" then
				name = "autumn"
			elseif weather[1] ~= "Aurora" and weather[1] ~= "Meteor Shower" then
				if (hour >= 5 and hour <= 7.5) or (hour >= 16.5 and hour <= 19.5) then
					name = "golden"
				elseif hour > 7.5 and hour < 16.5 then
					name = "day"
				end
			end
		end

		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and name ~= sceneName then
			dry() -- the floor loop restyles it again right after
			mode = nil
			restoreScene()
			flowerCenter = nil
			sceneName, look = name, name and LOOKS[name]
			if look then paintScene(root.Position) end
		end

		-- heavier, longer rain streaks to match the photos
		local key = weather[1] .. tostring(highGraphics) .. tostring(enhanced)
		if key ~= particleKey then
			particleKey = key
			setParticles(weather)
		else
			key = nil
		end
		if key and highGraphics and weather[5] == "rain" then
			emitter.Rate *= 1.8
			emitter.Squash = NumberSequence.new(3)
			emitter.Size = NumberSequence.new(0.3)
		end

		if root and sceneName == "golden"
			and (not flowerCenter or (root.Position - flowerCenter).Magnitude > 30) then
			plantFlowers(root)
		end
		task.wait(0.5)
	end
end)

local nextFlash = 0

while true do
	local hour = pick.time[2] or (workspace:GetServerTimeNow() / (DAY_MINUTES * 60) * 24) % 24
	local w, t = pick.weather, pick.theme
	local light = w[4]
	local sun = math.sin((hour - 6) / 12 * math.pi)
	local day = math.clamp(sun * 2 + 0.3, 0, 1)
	local sunset = math.clamp(1 - math.abs(sun) * 3, 0, 1) * light

	Lighting.ClockTime = hour
	Lighting.Brightness = (1 + day * 1.5) * light
	Lighting.OutdoorAmbient = rgb(70, 80, 110):Lerp(rgb(140, 140, 140), day)
	clouds.Cover, clouds.Density = w[2], 0.3 + w[2] * 0.4
	clouds.Color = rgb(90, 95, 105):Lerp(rgb(255, 255, 255), light)
	atmosphere.Density, atmosphere.Haze = w[3], 1 + w[2] * 1.5
	atmosphere.Color = rgb(60, 70, 100):Lerp(rgb(200, 210, 225), day):Lerp(rgb(255, 160, 100), sunset)
	atmosphere.Decay = rgb(30, 35, 60):Lerp(rgb(110, 125, 150), day)

	local tint = rgb(215, 225, 255):Lerp(rgb(255, 252, 245), day):Lerp(rgb(255, 225, 200), sunset)
	color.TintColor = Color3.new(tint.R * t[5].R, tint.G * t[5].G, tint.B * t[5].B)
	color.Saturation, color.Contrast = t[2], t[3]
	bloom.Intensity = t[4]
	local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	sunRays.Intensity = enhanced and 0.12 or 0.05
	Lighting.EnvironmentDiffuseScale = enhanced and 1 or 0.5
	Lighting.EnvironmentSpecularScale = (enhanced or w[5] == "rain" or mode == "wet") and 1 or 0.5
	if enhanced then
		if t[2] > -1 then color.Saturation += 0.15 end
		color.Contrast += 0.08
		bloom.Intensity += 0.25
	end

	color.Brightness = 0
	if w[1] == "Thunderstorm" and os.clock() > nextFlash then
		color.Brightness = 0.25 -- soft lightning flash
		nextFlash = os.clock() + math.random(7, 15)
	end

	local camera = workspace.CurrentCamera
	local pos = camera.CFrame.Position
	bow.CFrame = CFrame.new(pos + Vector3.new(0, -30, -600))
	for _, beam in ipairs(beams) do
		beam.Enabled = w[1] == "Rainbow" and day > 0.5
	end

	auroraOn = w[1] == "Aurora" and day < 0.5
	if w[1] == "Aurora" and day < 0.5 then -- clear starry sky, green glow on the ground
		atmosphere.Density, atmosphere.Haze = 0.12, 0
		clouds.Cover, clouds.Density = 0.62, 0.45
		clouds.Color = rgb(120, 140, 180) -- moonlit clouds
		Lighting.OutdoorAmbient = rgb(60, 130, 110)
	end
	-- high graphics: deeper, sharper shade and richer light
	Lighting.ShadowSoftness = highGraphics and 0.02 or softness
	if highGraphics then
		Lighting.GlobalShadows = true
		-- less fill light means darker shadows
		Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.3, 1
		Lighting.Ambient = rgb(20, 22, 30)
		Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(Color3.new(0, 0, 0), 0.6)
		Lighting.Brightness *= 1.7
		color.Contrast += 0.06
		color.Saturation += t[2] > -1 and 0.02 or 0
		sunRays.Intensity = 0.15
		bloom.Intensity += 0.2
	end

	-- reference look on top of the weather (High Graphics only)
	atmosphere.Glare = look and look.glare or 0.2
	if look then
		atmosphere.Density, atmosphere.Haze = look.density, look.haze
		atmosphere.Color, atmosphere.Decay = look.air, look.decay
		clouds.Cover, clouds.Density, clouds.Color = look.cover, look.cloudDensity, look.cloud
		Lighting.OutdoorAmbient, Lighting.Brightness = look.ambient, look.brightness
		Lighting.EnvironmentDiffuseScale = 0.6
		local base = color.TintColor
		color.TintColor = base:Lerp(look.tint, 0.7)
		color.Saturation += look.sat
		color.Contrast += look.con - 0.1
		bloom.Intensity += look.bloom
		sunRays.Intensity = look.rays
	end

	-- thin out the haze so the shaped clouds stay visible
	if cloudCover then
		clouds.Cover = cloudCover
		atmosphere.Density = math.min(atmosphere.Density, 0.18)
		atmosphere.Haze = math.min(atmosphere.Haze, 0.6)
	end

	-- darker shade: less fill light, stronger sun
	if highGraphics then
		Lighting.GlobalShadows = true
		if look then
			Lighting.OutdoorAmbient = look.ambient:Lerp(Color3.new(0, 0, 0), 0.2)
			Lighting.EnvironmentDiffuseScale = 0.4
			Lighting.Brightness = look.brightness * 1.3
		end
	end

	-- fog slider on top of whatever the weather set
	local density = atmosphere.Density
	if fog <= 1 then
		atmosphere.Density = density * fog
		atmosphere.Haze *= fog
	else
		local extra = (fog - 1) / 4
		atmosphere.Density = density + (0.8 - density) * extra
		atmosphere.Haze += extra * 3
	end

	if w[1] == "Meteor Shower" and day < 0.5 and math.random() < 0.2 then
		meteor(pos)
	end

	-- shader sliders sit on top of the time, weather and theme
	color.Contrast += SHADER.contrast
	color.Saturation += SHADER.saturation
	local base, warm = color.TintColor, SHADER.warmth
	color.TintColor = Color3.new(base.R * (1 - math.max(-warm, 0) * 0.22),
		base.G * (1 - math.abs(warm) * 0.06), base.B * (1 - math.max(warm, 0) * 0.25))
	bloom.Intensity += SHADER.bloom
	sunRays.Intensity += SHADER.rays
	dof.FarIntensity, dof.Enabled = SHADER.dof, SHADER.dof > 0.01

	finishTheme(t[1], sunRays)

	task.wait(0.1)
end
