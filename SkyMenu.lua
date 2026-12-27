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
	make("UIStroke", obj, {Color = Color3.new(1, 1, 1), Transparency = 0.55, Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function sheen(obj)
	make("UIGradient", obj, {Rotation = 60, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(150, 170, 220))})
end

local function button(parent, text, props)
	local b = make("TextButton", parent, {Text = text, Font = Enum.Font.GothamMedium,
		TextSize = 13, TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82})
	for k, v in pairs(props or {}) do b[k] = v end
	glass(b, UDim.new(0, 10))
	return b
end

local open = button(gui, "☀ Sky", {Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(70, 34)})
local panel = make("ScrollingFrame", gui, {AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(320, 250), Visible = false,
	BackgroundColor3 = rgb(60, 75, 115), BackgroundTransparency = 0.45, BorderSizePixel = 0,
	ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
glass(panel, UDim.new(0, 18))
sheen(panel)
make("UIPadding", panel, {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8)})
make("UIListLayout", panel, {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Center})
local hint = make("TextLabel", gui, {AnchorPoint = Vector2.new(0.5, 0), Visible = false,
	Position = UDim2.new(0.5, 0, 0.45, 128), Size = UDim2.fromOffset(120, 20),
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

local function isFloor(part)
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
graphics.Activated:Connect(function()
	highGraphics = not highGraphics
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
	Lighting.ShadowSoftness = highGraphics and 0.1 or softness
	if highGraphics then
		Lighting.GlobalShadows = true
		Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 1, 1
		Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(Color3.new(0, 0, 0), 0.4)
		Lighting.Brightness *= 1.35
		color.Contrast += 0.12
		color.Saturation += t[2] > -1 and 0.08 or 0
		sunRays.Intensity = 0.15
		bloom.Intensity += 0.2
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

	task.wait(0.1)
end
