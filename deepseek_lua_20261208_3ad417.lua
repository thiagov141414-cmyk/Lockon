-- ============================================================================
-- WALL WALK — Andar nas paredes
-- ============================================================================
local wallWalkActive = false
local wallWalkConnection = nil
local savedGravity = workspace.Gravity

local function stopWallWalk()
	wallWalkActive = false
	if wallWalkConnection then
		wallWalkConnection:Disconnect()
		wallWalkConnection = nil
	end
	workspace.Gravity = savedGravity
	local char = player.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart")
		if hum then
			hum.PlatformStand = false
			hum.AutoRotate = true
		end
		if root then
			root.Velocity = Vector3.new(0, 0, 0)
		end
	end
	notify("Wall Walk", "❌ Desativado", 2)
end

local function startWallWalk()
	if wallWalkActive then return end
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root then return end

	wallWalkActive = true
	savedGravity = workspace.Gravity
	workspace.Gravity = 0
	hum.PlatformStand = true
	hum.AutoRotate = false

	-- Detecta superfícies próximas e "cola" o player nelas
	wallWalkConnection = RunService.Heartbeat:Connect(function(dt)
		if not wallWalkActive then return end
		local c = player.Character
		if not c then stopWallWalk() return end
		local h = c:FindFirstChildOfClass("Humanoid")
		local r = c:FindFirstChild("HumanoidRootPart")
		if not h or not r or h.Health <= 0 then stopWallWalk() return end

		-- Raycast em 6 direções para achar parede/chão
		local dirs = {
			Vector3.new(0, -1, 0), Vector3.new(0, 1, 0),
			Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0),
			Vector3.new(0, 0, 1), Vector3.new(0, 0, -1),
		}
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {c}

		local bestNormal, bestDist = nil, math.huge
		for _, d in ipairs(dirs) do
			local hit = workspace:Raycast(r.Position, d * 6, params)
			if hit and hit.Distance < bestDist then
				bestDist = hit.Distance
				bestNormal = hit.Normal
			end
		end

		if bestNormal and bestDist < 5.5 then
			-- Cola na superfície (empurra levemente contra ela)
			r.Velocity = r.Velocity + (-bestNormal * (5.5 - bestDist) * 20) * dt
			-- Aplica "gravidade" na direção da parede
			r.Velocity = r.Velocity + (-bestNormal * workspace.Gravity * 0.5) * dt
			-- Alinha o personagem perpendicular à superfície
			local look = r.CFrame.LookVector
			local up = -bestNormal
			local right = look:Cross(up)
			if right.Magnitude > 0.01 then
				right = right.Unit
				local newLook = up:Cross(right).Unit
				local targetCF = CFrame.fromMatrix(r.Position, right, up, -newLook)
				r.CFrame = r.CFrame:Lerp(targetCF, 0.25)
			end
			-- Aplica velocidade de movimento (WASD) projetada na parede
			local moveDir = h.MoveDirection
			if moveDir.Magnitude > 0.1 then
				-- Projeta o movimento no plano da parede
				local projected = (moveDir - bestNormal * moveDir:Dot(bestNormal))
				if projected.Magnitude > 0.01 then
					r.Velocity = r.Velocity + projected.Unit * Config.WallWalkSpeed * 0.3
				end
			end
		end
	end)

	notify("Wall Walk", "✅ Ativado! Use WASD para andar nas paredes", 3)
end

local function setWallWalk(state)
	if state then startWallWalk() else stopWallWalk() end
end

-- Desativa wall walk ao morrer/respawnar
player.CharacterAdded:Connect(function()
	if wallWalkActive then stopWallWalk() end
end)