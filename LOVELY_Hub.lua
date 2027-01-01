-- LOVELY Hub: Auto Mining, Auto Eat, Auto Forge, Auto Fish.
if not shared then
	return warn("No shared, no script.")
end

local SCAN_RADIUS = 60
local STOP_DISTANCE = 2.5
local MIN_DISTANCE = 1.5
local HIT_BOX_OFFSET = CFrame.new(0, 0, -2)
local HIT_BOX_SIZE = Vector3.new(3, 6, 4)
local WALK_TIMEOUT = 10
local SWING_TIMEOUT = 30
local EAT_BELOW = 50
local FAKE_INPUT = { KeyCode = Enum.KeyCode.ButtonR2, UserInputType = Enum.UserInputType.Gamepad1 }

local playersService = game:GetService("Players")
local userInputService = game:GetService("UserInputService")
local replicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = playersService.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local enabled, runId, eating, eatOn = false, 0, false, false
local moveVector, hooked, active = nil, nil, nil
local manualAt = 0
local skipped = {}
local reeling, eatId = false, 0
local statusLabel

if shared.CupidwolfHub then
	shared.CupidwolfHub()
end

if shared.CwDeltaMine then
	shared.CwDeltaMine()
	shared.CwDeltaMine = nil
end

local gui = Instance.new("ScreenGui")
gui.Name = "LOVELY_HUB"
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or playerGui

local function setStatus(text)
	if enabled then
		statusLabel.Text = "Nambs: " .. text
	end
end

local function getRocks()
	local tasks = workspace:FindFirstChild("Tasks")
	local prisoner = tasks and tasks:FindFirstChild("Prisoner")
	return prisoner and prisoner:FindFirstChild("Rocks")
end

local function getCharacter()
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return nil
	end

	return character, root, humanoid
end

-- The game stores each rock's state in its Health and Visible attributes.
local function isAlive(rock)
	if rock.Parent == nil or rock.Parent ~= getRocks() or rock:GetAttribute("Destroyed") then
		return false
	end

	local health = rock:GetAttribute("Health")
	return rock:GetAttribute("Visible") ~= false and (health == nil or health > 0)
end

local function getNearestRock(position, look)
	local rocks = getRocks()
	local nearest, best = nil, math.huge

	for _, rock in rocks and rocks:GetChildren() or {} do
		if rock:IsA("BasePart") and isAlive(rock) and os.clock() > (skipped[rock] or 0) then
			local magnitude = (rock.Position - position).Magnitude
			-- Rocks in front of the character win over rocks behind it.
			local score = magnitude
			if look and magnitude > 0 then
				score *= 2 - look:Dot((rock.Position - position).Unit)
			end

			if magnitude < SCAN_RADIUS and score < best then
				nearest, best = rock, score
			end
		end
	end

	return nearest
end

-- Same area the pickaxe checks in front of the character.
local function landsOn(rock, root)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.RespectCanCollide = false
	params.FilterDescendantsInstances = { getRocks() }

	return table.find(workspace:GetPartBoundsInBox(root.CFrame * HIT_BOX_OFFSET, HIT_BOX_SIZE, params), rock) ~= nil
end

local oldMoveVector, oldCameraRelative

local function removeControlHook()
	if hooked then
		rawset(hooked, "GetMoveVector", oldMoveVector)
		rawset(hooked, "IsMoveVectorCameraRelative", oldCameraRelative)
		hooked = nil
	end
end

-- Walk through the game's joystick controls so the legs animate.
local function installControlHook()
	local success, controls = pcall(function()
		return require(localPlayer.PlayerScripts.PlayerModule):GetControls()
	end)

	local controller = success and controls.activeController
	if not controller then
		return false
	end

	if hooked == controller then
		return true
	end

	removeControlHook()

	oldMoveVector = rawget(controller, "GetMoveVector")
	oldCameraRelative = rawget(controller, "IsMoveVectorCameraRelative")

	local getMoveVector = controller.GetMoveVector
	local isCameraRelative = controller.IsMoveVectorCameraRelative

	controller.GetMoveVector = function(self, ...)
		-- The player's joystick always wins over auto walking.
		local manual = getMoveVector(self, ...)
		if manual.Magnitude > 0.1 then
			manualAt = os.clock()
			return manual
		end

		return moveVector or manual
	end

	controller.IsMoveVectorCameraRelative = function(self, ...)
		if moveVector and os.clock() - manualAt > 0.1 then
			return false
		end

		return isCameraRelative(self, ...)
	end

	hooked = controller
	return true
end

local function collectHandlers(signal)
	local handlers = {}
	local success, connections = pcall(getconnections, signal)

	for _, connection in success and connections or {} do
		local handler = connection.Function
		if type(handler) ~= "function" then
			continue
		end

		local sourceOk, source = pcall(debug.info, handler, "s")
		local envOk, env = pcall(getfenv, handler)
		local fromSource = sourceOk and type(source) == "string" and source:find("Pickaxe") ~= nil
		local fromEnv = envOk and typeof(env.script) == "Instance" and env.script.Name == "Pickaxe"

		if fromSource or fromEnv then
			table.insert(handlers, handler)
		end
	end

	return handlers
end

-- Press or release the pickaxe, falling back to the mobile button.
local function sendUse(down)
	local handlers = collectHandlers(down and userInputService.InputBegan or userInputService.InputEnded)
	for _, handler in handlers do
		task.spawn(handler, FAKE_INPUT, false)
	end

	if down and #handlers > 0 then
		return true
	end

	local useButton = playerGui:FindFirstChild("PickaxeUseButton", true)
	if not useButton or not getconnections then
		return false
	end

	local input = {
		UserInputType = Enum.UserInputType.Touch,
		UserInputState = down and Enum.UserInputState.Begin or Enum.UserInputState.End,
		Position = Vector3.zero,
	}

	local signals = down and { useButton.MouseButton1Down, useButton.InputBegan }
		or { useButton.MouseButton1Up, useButton.InputEnded }

	for _, signal in signals do
		for _, connection in getconnections(signal) do
			pcall(function()
				connection:Fire(input)
			end)
		end
	end

	return true
end

local function equipPickaxe(character, humanoid)
	local held = character:FindFirstChildOfClass("Tool")
	if held and held.Name == "PremiumPickaxe" then
		return held
	end

	-- The upgraded pickaxe wins over the basic one.
	local backpack = localPlayer.Backpack
	local pickaxe = backpack:FindFirstChild("PremiumPickaxe")
	if not pickaxe then
		if held and held.Name:find("Pickaxe") then
			return held
		end

		for _, tool in backpack:GetChildren() do
			if tool.Name:find("Pickaxe") and not tool:GetAttribute("PickaxeLocked") then
				pickaxe = tool
				break
			end
		end
	end

	if pickaxe then
		humanoid:EquipTool(pickaxe)
		task.wait(0.2)
		return pickaxe
	end
end

local MARK_SIZES = { 15, 20, 30, 10, 0 }
local markIndex, markRadius = 0, 15
local markSpots = {}

local function clearMarks()
	table.clear(markSpots)
end

-- Remember where the rocks around the player are, broken ones included.
local function markRocks(position)
	clearMarks()

	local rocks = getRocks()
	for _, rock in rocks and rocks:GetChildren() or {} do
		if rock:IsA("BasePart") and (rock.Position - position).Magnitude <= markRadius then
			table.insert(markSpots, rock.Position)
		end
	end
end

-- Nearest live rock standing on a marked spot.
local function getMarkedRock(position)
	if #markSpots == 0 then
		markRocks(position)
	end

	local rocks = getRocks()
	local nearest, best = nil, math.huge
	for _, rock in rocks and rocks:GetChildren() or {} do
		if not rock:IsA("BasePart") or not isAlive(rock) or os.clock() <= (skipped[rock] or 0) then
			continue
		end

		for _, spot in markSpots do
			local magnitude = (rock.Position - position).Magnitude
			if magnitude < best and (rock.Position - spot).Magnitude < 2 then
				nearest, best = rock, magnitude
			end
		end
	end

	return nearest
end

-- Animations currently running on the character.
local function playingTracks(humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	return animator and animator:GetPlayingAnimationTracks() or {}
end

-- Press the pickaxe and remember which animation the swing started.
local function startSwing(humanoid)
	local before = {}
	for _, track in playingTracks(humanoid) do
		before[track] = true
	end

	sendUse(false)
	local pressed = sendUse(true)
	task.wait(0.05)

	for _, track in playingTracks(humanoid) do
		if not before[track] then
			return pressed, track
		end
	end

	return pressed, nil
end

local function mine(current)
	local lastState, changedAt = nil, 0
	-- Marks left far away belong to another area.
	local _, startRoot = getCharacter()
	local isNear = false
	for _, spot in markSpots do
		if startRoot and (spot - startRoot.Position).Magnitude <= SCAN_RADIUS then
			isNear = true
			break
		end
	end

	if not isNear then
		clearMarks()
	end

	local target, startedAt, swingAt, lastPress = nil, 0, nil, 0
	local swingTrack = nil
	local lastPosition, lastCheck, stalled = Vector3.zero, 0, false

	while enabled and runId == current and gui.Parent do
		task.wait()
		if not enabled or runId ~= current then
			break
		end

		if eating then
			moveVector, lastPress = nil, 0
			setStatus("waiting (MAM)")
			continue
		end

		local character, root, humanoid = getCharacter()
		if not character then
			moveVector = nil
			continue
		end

		installControlHook()

		-- While steering by hand, only swing at a rock that is right in front.
		if os.clock() - manualAt < 0.8 then
			moveVector, target = nil, nil
			setStatus("manual")

			local tool = equipPickaxe(character, humanoid)
			local rock = getNearestRock(root.Position, root.CFrame.LookVector)
			local ready = tool and rock and os.clock() - lastPress > 1.5 and not tool:GetAttribute("OnCooldown")

			if enabled and runId == current and ready and landsOn(rock, root) then
				sendUse(false)
				sendUse(true)
				lastPress = os.clock()
			end

			continue
		end

		if not target or not isAlive(target) then
			-- Re-equip within a frame: the swing ends and walking is not locked.
			if lastPress > 0 then
				moveVector, lastPress = nil, 0
				sendUse(false)
				humanoid:UnequipTools()
				task.wait()

				if not enabled or runId ~= current then
					break
				end

				if eating then
					continue
				end

				equipPickaxe(character, humanoid)
			end

			if markRadius > 0 then
				target = getMarkedRock(root.Position)
			else
				target = getNearestRock(root.Position, root.CFrame.LookVector)
			end
			startedAt, swingAt, swingTrack, moveVector = os.clock(), nil, nil, nil
			lastPosition, lastCheck, stalled = root.Position, os.clock(), false
			if not target then
				-- Stand still with the pickaxe out until a rock comes back.
				humanoid:MoveTo(root.Position)
				if not eating then
					equipPickaxe(character, humanoid)
				end

				if markRadius > 0 and #markSpots == 0 then
					setStatus("tidak ada batu di jarak " .. markRadius)
				else
					setStatus("waiting")
				end

				task.wait(0.2)
				continue
			end
		end

		local tool = equipPickaxe(character, humanoid)
		if not tool then
			setStatus("pickaxe tidak ada")
			task.wait(1)
			continue
		end

		if not enabled or runId ~= current then
			break
		end

		if eating then
			continue
		end

		local offset = Vector3.new(target.Position.X - root.Position.X, 0, target.Position.Z - root.Position.Z)
		local reach = math.max(target.Size.X, target.Size.Z) / 2 + 3

		local locked = swingAt ~= nil and offset.Magnitude <= reach + 1
		local inPlace = locked or offset.Magnitude <= STOP_DISTANCE or stalled

		if inPlace and offset.Magnitude > 0.1 and root.CFrame.LookVector:Dot(offset.Unit) < 0.96 then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + offset)
		end

		-- Get close first, or stop where the rock itself blocks the way.
		if not swingAt and offset.Magnitude < MIN_DISTANCE then
			setStatus("mundur")

			local away = offset.Magnitude > 0.1 and -offset.Unit or -root.CFrame.LookVector
			if installControlHook() then
				moveVector = away
			else
				humanoid:MoveTo(root.Position + away * 3)
			end
		elseif locked or (inPlace and landsOn(target, root)) then
			moveVector = nil
			if not swingAt then
				swingAt, lastState, changedAt = os.clock(), target:GetAttribute("Health"), os.clock()
			end

			-- Swing again as soon as the last swing animation is over.
			local playing = swingTrack and swingTrack.IsPlaying
			local waited = os.clock() - lastPress
			local due = not playing and waited > (swingTrack and 0.3 or 1.5)
			local quiet = os.clock() - math.max(lastPress, changedAt) > 3
			if (lastPress == 0 or due or quiet) and not tool:GetAttribute("OnCooldown") then
				local pressed, track = startSwing(humanoid)
				swingTrack = track
				setStatus(pressed and "memukul" or "tombol pickaxe tidak ditemukan")
				lastPress = os.clock()
			end
		elseif offset.Magnitude > 0.1 then
			setStatus("berjalan")

			if installControlHook() then
				moveVector = offset.Unit
			else
				humanoid:MoveTo(target.Position)
			end

			if os.clock() - lastCheck > 0.5 then
				stalled = (root.Position - lastPosition).Magnitude < 0.3
				if stalled and offset.Magnitude > reach + 2 then
					humanoid.Jump = true
				end

				lastPosition, lastCheck = root.Position, os.clock()

				-- Only re-equip when a leftover swing keeps the character stuck.
				if stalled and offset.Magnitude > reach and not eating then
					sendUse(false)
					humanoid:UnequipTools()
					task.wait(0.1)
					if enabled and runId == current and not eating then
						equipPickaxe(character, humanoid)
					end
					stalled = false
				end
			end
		end

		-- Leave a rock that no longer reacts to the pickaxe.
		local idle = false
		if swingAt and target then
			local state = target:GetAttribute("Health")
			if state ~= lastState then
				lastState, changedAt = state, os.clock()
			end
			idle = os.clock() - changedAt > 10
		end

		local stuck = not swingAt and os.clock() - startedAt > WALK_TIMEOUT
		local tooLong = swingAt and os.clock() - swingAt > SWING_TIMEOUT
		if stuck or tooLong or idle then
			skipped[target] = os.clock() + 20
			target = nil
		end
	end
end

local LOGO_DATA = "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"

-- Press the mouse handlers that belong to a script, such as a rod or food item.
local function fireInput(keyword, began)
	local signal = began and userInputService.InputBegan or userInputService.InputEnded
	local input = {
		UserInputType = Enum.UserInputType.MouseButton1,
		UserInputState = began and Enum.UserInputState.Begin or Enum.UserInputState.End,
		KeyCode = Enum.KeyCode.Unknown,
	}
	local fired = false

	local success, connections = pcall(getconnections, signal)
	for _, connection in success and connections or {} do
		local handler = connection.Function
		if type(handler) ~= "function" then
			continue
		end

		local sourceOk, source = pcall(debug.info, handler, "s")
		local envOk, env = pcall(getfenv, handler)
		local fromSource = sourceOk and type(source) == "string" and source:find(keyword, 1, true)
		local fromEnv = envOk and typeof(env.script) == "Instance" and env.script:GetFullName():find(keyword, 1, true)

		if fromSource or fromEnv then
			task.spawn(handler, input, false)
			fired = true
		end
	end

	return fired
end

-- "Water Bottle", "WaterBottle" and "water_bottle" all count as the same name.
local function plain(text)
	return (text:gsub("[%s_]", ""):lower())
end

local function findTool(names)
	for _, container in { localPlayer.Character, localPlayer:FindFirstChildOfClass("Backpack") } do
		for _, tool in container:GetChildren() do
			for _, name in names do
				if tool:IsA("Tool") and plain(tool.Name):find(plain(name), 1, true) then
					return tool
				end
			end
		end
	end
end

-- Auto Eat
local FOODS = {
	{ stat = "Hunger", action = "Eat", names = { "HenisSaltyChips", "KimyouChiliPuffs", "FecletsCerealBar", "CandyCaneTreat" } },
	{ stat = "Thirst", action = "Drink", names = { "WaterBottle", "KlinkOrange", "KlinkGrape", "HotChocolate" } },
}

local function getStat(stat)
	return tonumber(localPlayer:GetAttribute(stat)) or 100
end

-- Play the eating animation only when the game did not play it itself.
local function playConsume(food, humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end

	local tools = replicatedStorage.Animations.Tools
	local animation = food.action == "Eat" and tools.Eatable["Direct Eat"] or tools.Drinkable.Drink

	for _, track in animator:GetPlayingAnimationTracks() do
		if track.Animation.AnimationId == animation.AnimationId then
			return
		end
	end

	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action2
	track.Looped = false
	track:Play()
end

local function consume(food)
	local character, _, humanoid = getCharacter()
	if not character then
		return
	end

	if not findTool(food.names) then
		statusLabel.Text = food.action == "Drink" and "MAM: minuman tidak ditemukan" or "MAM: makanan tidak ditemukan"
		return
	end

	eating, moveVector = true, nil
	sendUse(false)
	humanoid:UnequipTools()
	task.wait(0.2)

	-- Keep eating until the bar is full, moving on to the next stack if one runs out.
	for _ = 1, 40 do
		local before = getStat(food.stat)
		if not eatOn or before >= 99 then
			break
		end

		local tool = findTool(food.names)
		if not tool then
			break
		end

		if tool.Parent ~= character then
			humanoid:EquipTool(tool)
			task.wait(0.7)
		end

		if not eatOn then
			break
		end

		if not fireInput("Templates", true) then
			replicatedStorage.Remotes.Tool.Event:FireServer(food.action, tool)
		end

		task.wait(0.2)
		playConsume(food, humanoid)
		task.wait(2.3)

		if getStat(food.stat) <= before then
			break
		end
	end

	humanoid:UnequipTools()
	task.wait(0.3)
	eating = false
end

local function eatLoop()
	eatId += 1
	local current = eatId

	while eatOn and eatId == current and gui.Parent do
		for _, food in FOODS do
			if localPlayer:GetAttribute(food.stat) == nil then
				statusLabel.Text = "MAM: data " .. food.stat .. " tidak ada"
			end

			if eatOn and eatId == current and not reeling and not eating and getStat(food.stat) <= EAT_BELOW then
				local success, message = pcall(consume, food)
				eating = false
				if not success then
					warn("[LOVELY] Eat: " .. tostring(message))
				end
			end
		end

		task.wait(5)
	end
end

-- Auto Forge, stand next to the forge before turning it on.
local INGOTS = { "IronIngot", "SteelIngot", "CopperIngot", "NickelIngot", "TitaniumIngot", "SilverIngot", "GoldIngot" }

local function countOwned(name)
	local total = 0
	for _, container in { localPlayer.Character, localPlayer:FindFirstChildOfClass("Backpack") } do
		for _, tool in container:GetChildren() do
			if tool:IsA("Tool") and tool.Name == name then
				total += tool:GetAttribute("Count") or 1
			end
		end
	end
	return total
end

local forgeChoice = "Auto"

local function pickRecipe(config)
	for _, ingot in forgeChoice == "Auto" and INGOTS or { forgeChoice } do
		local ready = true
		for _, need in config.Needs(ingot) do
			ready = ready and countOwned(need.Name) >= need.Count
		end
		if ready then
			return ingot
		end
	end
end

local forgeTracks = {}

local function playForge(name)
	local _, _, humanoid = getCharacter()
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end

	local track = forgeTracks[name]
	if not track or track.humanoid ~= humanoid then
		local animation = replicatedStorage.Animations.Misc.Forge[name]
		track = { humanoid = humanoid, animation = animator:LoadAnimation(animation) }
		track.animation.Priority = Enum.AnimationPriority.Action
		track.animation.Looped = false
		forgeTracks[name] = track
	end

	track.animation:Play()
end

local function forge(isRunning)
	local config = require(replicatedStorage.Modules.CraftConfig)
	local loader = require(replicatedStorage.Modules.GuiLoader)
	local remote = replicatedStorage.Remotes.Craft
	local station = workspace.Map.Exterior.Cave.CraftWorkshop.Forge
	local heat = config.Heat

	while isRunning() do
		reeling = false
		if eating then
			task.wait(0.5)
			continue
		end

		local recipe = pickRecipe(config)
		if not recipe then
			statusLabel.Text = "Masak: bahan kurang"
			task.wait(3)
			continue
		end

		reeling = true
		loader.GetCenter("CraftWork")
		remote:FireServer("Start", "Forge", recipe)
		task.wait(1.5)

		if not isRunning() then
			remote:FireServer("Cancel")
			break
		end

		if station:GetAttribute("Operator") ~= localPlayer.UserId then
			statusLabel.Text = "Masak: dekati forge"
			task.wait(2)
			continue
		end

		if not isRunning() then
			remote:FireServer("Cancel")
			break
		end

		playForge("TongsTake")
		local lastPump, startedAt = 0, os.clock()
		while isRunning() and station:GetAttribute("Operator") == localPlayer.UserId and os.clock() - startedAt < 90 do
			local main = playerGui:FindFirstChild("MainGui")
			local center = main and main:FindFirstChild("Center")
			local work = center and center:FindFirstChild("CraftWork")
			local gauge = work and work:FindFirstChild("Gauge")
			local marker = gauge and gauge:FindFirstChild("Marker")
			local level = marker and marker.Position.X.Scale * heat.Max or 0

			statusLabel.Text = "Masak: " .. recipe
			if station:GetAttribute("Phase") == "Heat" and level <= 0.62 and os.clock() - lastPump >= heat.MinInterval + 0.05 then
				remote:FireServer("Stroke")
				playForge("Bellows")
				lastPump = os.clock()
			end

			task.wait()
		end

		if station:GetAttribute("Operator") == localPlayer.UserId then
			remote:FireServer("Cancel")
		elseif isRunning() then
			playForge("TongsQuench")
		end

		task.wait(1)
	end
end

-- Auto Fish, hold the rod and face the water.
local function fish(isRunning)
	local modules = replicatedStorage.FishingSystem.FishingModules
	local minigame = require(modules.MinigameSystem)
	local powerBar = require(modules.PowerBarSystem)
	local state = debug.getupvalue(minigame.GetPhase, 1)
	local holding = false

	local function hold(value)
		if holding ~= value then
			holding = value
			minigame:SetHolding(value, "auto")
		end
	end

	while isRunning() do
		task.wait()

		local character, _, humanoid = getCharacter()
		local rod = character and findTool({ "FishingRod" })

		reeling = minigame:IsActive()

		if eating then
			continue
		elseif not rod then
			statusLabel.Text = "Angler: joran tidak ada"
			task.wait(1)
		elseif rod.Parent ~= character then
			humanoid:EquipTool(rod)
			task.wait(1.5)
		elseif minigame:IsActive() then
			statusLabel.Text = "Angler: menarik ikan"

			if minigame:GetPhase() == "shake" then
				minigame:HandleClick()
				task.wait(0.15)
				continue
			end

			local sim = state.simulation
			if not sim then
				continue
			elseif sim.status == "opening" then
				for _, beat in sim.beats or {} do
					if beat.state == "pending" and sim.elapsed >= beat.time then
						hold(true)
						task.wait(0.05)
						hold(false)
						break
					end
				end
			else
				hold(sim.fishPos > sim.zonePos + sim.zoneVel * 0.2)
			end
		else
			hold(false)
			statusLabel.Text = "Angler: melempar"
			task.wait(1)
			if not isRunning() then
				break
			end

			fireInput("FishingRod", true)

			local startedAt = os.clock()
			while os.clock() - startedAt < 2 and powerBar:GetCurrentPower() < 93 do
				task.wait()
			end

			fireInput("FishingRod", false)

			startedAt = os.clock()
			while isRunning() and not minigame:IsActive() and os.clock() - startedAt < 14 do
				task.wait(0.1)
			end
		end
	end

	hold(false)
	reeling = false
end

-- Price check, read only.
local PRICE_ITEMS = {
	{ "Titanium", "titanium ingot", "batangan titanium" },
	{ "Gold", "gold ingot", "batangan emas" },
	{ "Silver", "silver ingot", "batangan perak" },
	{ "Steel", "steel ingot", "batangan baja" },
	{ "Nickel", "nickel ingot", "batangan nikel" },
	{ "Iron", "iron ingot", "batangan besi" },
	{ "Copper", "copper ingot", "batangan tembaga" },
}

local function isShown(object)
	while object and object ~= playerGui do
		if object:IsA("GuiObject") and not object.Visible then
			return false
		end

		if object:IsA("ScreenGui") and not object.Enabled then
			return false
		end

		object = object.Parent
	end

	return true
end

local function findRows()
	local wanted, rows = {}, {}
	for _, item in PRICE_ITEMS do
		wanted[item[2]], wanted[item[3]] = item[1], item[1]
	end

	for _, object in playerGui:GetDescendants() do
		if not object:IsA("TextLabel") and not object:IsA("TextButton") then
			continue
		end

		local name = wanted[object.Text:lower()]
		if not name or rows[name] or not isShown(object) then
			continue
		end

		local row = object
		while row and not row:IsA("GuiButton") do
			row = row.Parent
		end

		rows[name] = row
	end

	return rows
end

local function getPrices()
	local rows = findRows()
	local lines, found = {}, false

	for _, item in PRICE_ITEMS do
		local row = rows[item[1]]
		local price, change = "-", ""

		for _, object in row and row:GetDescendants() or {} do
			if not object:IsA("TextLabel") then
				continue
			end

			if object.Text:find("$", 1, true) then
				price, found = object.Text, true
			elseif object.Text:find("%", 1, true) then
				change = object.Text
			end
		end

		table.insert(lines, item[1] .. ":  " .. price .. "  " .. change)
	end

	return found and table.concat(lines, "\n") or "Buka Bursa bijih untuk cek harga"
end

-- Panel
local BLACK = Color3.fromRGB(14, 10, 18)
local PINK = Color3.fromRGB(236, 64, 152)
local LIGHT = Color3.fromRGB(122, 48, 196)
local GREEN = PINK
local RED = Color3.fromRGB(48, 34, 60)
local TABS = { "Mine", "Forge", "Cuan", "Eat", "Fish" }
local LABELS = { Mine = "Nambs", Forge = "Masak", Cuan = "Cuan", Eat = "MAM", Fish = "Angler" }

local currentTab = "Mine"
local tabButtons = {}

local root = Instance.new("Frame")
root.Size = UDim2.fromOffset(366, 176)
root.Position = UDim2.new(0.5, 40, 0.2, 0)
root.BackgroundTransparency = 1
root.Active = true
root.Parent = gui

-- Shrink the whole panel for small screens.
local scale = Instance.new("UIScale")
scale.Scale = 0.6
scale.Parent = root

local function create(className, parent, x, y, width, height, text)
	local object = Instance.new(className)
	object.Position = UDim2.fromOffset(x, y)
	object.Size = UDim2.fromOffset(width, height)
	object.BackgroundColor3 = LIGHT
	object.BorderSizePixel = 0
	object.Parent = parent

	if not object:IsA("Frame") and not object:IsA("ImageLabel") then
		object.TextColor3 = Color3.new(1, 1, 1)
		object.Font = Enum.Font.GothamBold
		object.TextSize = 13
		object.Text = text
	end

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = object
	return object
end

-- Round logo that shows or hides the panel.
local logo = create("TextButton", root, 0, 0, 82, 82, "LV")
logo.BackgroundColor3 = BLACK
logo:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)

local ring = Instance.new("UIStroke")
ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
ring.Color = PINK
ring.Thickness = 2
ring.Parent = logo

pcall(function()
	local decode = (crypt and crypt.base64decode) or base64decode or base64_decode
	writefile("CUPIDWOLF_Logo2.png", decode(LOGO_DATA))

	local image = create("ImageLabel", logo, 0, 0, 82, 82)
	image.BackgroundTransparency = 1
	image:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	image.Image = getcustomasset("CUPIDWOLF_Logo2.png")
end)

-- Name sits inside the round logo, above the picture.
local title = create("TextLabel", logo, 4, 58, 74, 14, "LOVELY")
title.BackgroundTransparency = 1
title.TextColor3 = Color3.fromRGB(255, 90, 180)
title.TextStrokeTransparency = 0
title.TextSize = 9
title.ZIndex = 3

local panel = create("Frame", root, 96, 0, 270, 176)
panel.BackgroundColor3 = BLACK

local border = Instance.new("UIStroke")
border.Color = PINK
border.Thickness = 2
border.Parent = panel
panel.Active = true

local mainButton = create("TextButton", panel, 8, 44, 254, 48, "")
mainButton.TextSize = 18
local optionButton = create("TextButton", panel, 8, 98, 254, 36, "")
local focusButton = create("TextButton", panel, 137, 98, 125, 36, "")

statusLabel = create("TextLabel", panel, 8, 142, 222, 26, "Siap")
statusLabel.BackgroundTransparency = 1
statusLabel.TextSize = 11
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd

local closeButton = create("TextButton", panel, 236, 142, 26, 26, "X")

local priceLabel = create("TextLabel", panel, 8, 42, 254, 96, "")
priceLabel.TextSize = 11
priceLabel.Visible = false

local function getOptionText()
	if currentTab == "Mine" then
		return "Jarak: " .. STOP_DISTANCE
	elseif currentTab == "Eat" then
		return "Makan di bawah: " .. EAT_BELOW
	elseif currentTab == "Forge" then
		return "Ingot: " .. forgeChoice:gsub("Ingot", "")
	end

	return "Hadap ke air"
end

local function paint()
	local on = active == currentTab or (currentTab == "Eat" and eatOn)
	mainButton.Text = LABELS[currentTab] .. (on and ": ON" or ": OFF")
	mainButton.BackgroundColor3 = on and GREEN or RED
	optionButton.Text = getOptionText()

	local isPrice = currentTab == "Cuan"
	priceLabel.Visible = isPrice
	mainButton.Visible = not isPrice
	optionButton.Visible = not isPrice

	local isMine = currentTab == "Mine"
	optionButton.Size = UDim2.fromOffset(isMine and 125 or 254, 36)
	focusButton.Visible = isMine
	if markRadius == 0 then
		focusButton.Text = "Tandai: OFF"
	elseif #markSpots == 0 then
		focusButton.Text = "Tandai Batu"
	else
		focusButton.Text = "Tanda " .. markRadius .. ": " .. #markSpots .. " batu"
	end
	focusButton.BackgroundColor3 = markRadius > 0 and GREEN or LIGHT

	for name, button in tabButtons do
		button.BackgroundTransparency = name == currentTab and 0 or 0.6
	end
end

local function stopActive()
	local wasMining = enabled
	active, enabled, moveVector = nil, false, nil
	reeling = false
	runId += 1

	statusLabel.Text = "Siap"

	local success, message = pcall(function()
		if wasMining then
			sendUse(false)
		end

		local character, rootPart, humanoid = getCharacter()
		if character then
			humanoid:UnequipTools()
			humanoid:MoveTo(rootPart.Position)
		end
	end)

	if not success then
		warn("[LOVELY] Stop: " .. tostring(message))
	end
end

local function toggleFeature(name)
	local turnOn = active ~= name
	stopActive()

	if turnOn then
		active = name
		local current = runId

		local function isRunning()
			return runId == current and gui.Parent ~= nil
		end

		task.spawn(function()
			local success, message = pcall(function()
				if name == "Mine" then
					enabled = true
					mine(current)
				elseif name == "Forge" then
					forge(isRunning)
				else
					fish(isRunning)
				end
			end)

			if not success then
				warn("[LOVELY] " .. name .. ": " .. tostring(message))
			end

			-- The feature ended on its own, so switch the button off.
			if runId == current and gui.Parent then
				stopActive()
				paint()
				if not success then
					statusLabel.Text = LABELS[name] .. " error, cek /console"
				end
			end
		end)
	end

	paint()
end

for index, name in TABS do
	local button = create("TextButton", panel, 8 + (index - 1) * 51, 8, 50, 28, LABELS[name])
	button.TextSize = 12
	tabButtons[name] = button

	button.Activated:Connect(function()
		currentTab = name
		paint()
	end)
end

mainButton.Activated:Connect(function()
	if currentTab ~= "Eat" then
		return toggleFeature(currentTab)
	end

	eatOn = not eatOn
	paint()
	if eatOn then
		task.spawn(eatLoop)
	end
end)

focusButton.Activated:Connect(function()
	-- Each press marks again from where the player stands, with the next range.
	markIndex = markIndex % #MARK_SIZES + 1
	markRadius = MARK_SIZES[markIndex]
	clearMarks()

	local _, rootPart = getCharacter()
	if markRadius > 0 and rootPart then
		markRocks(rootPart.Position)
		statusLabel.Text = "Ditandai " .. #markSpots .. " batu, jarak " .. markRadius
	end

	paint()
end)

optionButton.Activated:Connect(function()
	if currentTab == "Mine" then
		STOP_DISTANCE = STOP_DISTANCE >= 6 and 2 or STOP_DISTANCE + 0.5
		MIN_DISTANCE = STOP_DISTANCE - 1
	elseif currentTab == "Eat" then
		EAT_BELOW = EAT_BELOW >= 90 and 30 or EAT_BELOW + 20
	elseif currentTab == "Forge" then
		local index = table.find(INGOTS, forgeChoice) or 0
		forgeChoice = INGOTS[index + 1] or "Auto"
	end

	paint()
end)

-- Drag by the logo or the panel, following the finger without tweening.
local connections = {}
local dragInput, dragStart, startPosition, dragged = nil, nil, nil, false

local function makeDraggable(handle)
	handle.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
			return
		end

		dragInput, dragStart, startPosition, dragged = input, input.Position, root.Position, false
	end)
end

table.insert(connections, userInputService.InputChanged:Connect(function(input)
	local mouse = input.UserInputType == Enum.UserInputType.MouseMovement
		and dragInput and dragInput.UserInputType == Enum.UserInputType.MouseButton1

	if not dragInput or (input ~= dragInput and not mouse) then
		return
	end

	local delta = input.Position - dragStart
	dragged = dragged or delta.Magnitude > 6

	if dragged then
		root.Position = UDim2.new(
			startPosition.X.Scale, startPosition.X.Offset + delta.X,
			startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
		)
	end
end))

table.insert(connections, userInputService.InputEnded:Connect(function(input)
	if input == dragInput then
		dragInput = nil
	end
end))

makeDraggable(logo)
makeDraggable(panel)

logo.Activated:Connect(function()
	if not dragged then
		panel.Visible = not panel.Visible
	end
end)

paint()

task.spawn(function()
	while gui.Parent do
		paint()
		if currentTab == "Cuan" and panel.Visible then
			priceLabel.Text = getPrices()
		end

		task.wait(1)
	end
end)

shared.CupidwolfHub = function()
	for _, connection in connections do
		connection:Disconnect()
	end

	eatOn = false
	stopActive()
	removeControlHook()
	gui:Destroy()
end

closeButton.Activated:Connect(function()
	shared.CupidwolfHub()
	shared.CupidwolfHub = nil
end)
