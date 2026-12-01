--[[ 
    Lock-On | Mobile (Delta)
    Visual no mesmo estilo do hub de emotes: tema escuro, destaque verde, botão de engrenagem,
    painel de configurações, notificações e config salva em arquivo.

    Para usar via loadstring, hospede este arquivo (ex.: GitHub raw) e execute:
    loadstring(game:HttpGet("SUA_URL_RAW_AQUI"))()
]]

if _G.LockOnRunning then
    if getgenv and getgenv().LockOnNotify then
        getgenv().LockOnNotify("Lock-On", "⚠️ Já está em execução", 3)
    end
    return
end
_G.LockOnRunning = true

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Tema (mesmo estilo do hub)
local BG = Color3.fromHex("18191c")
local ITEM = Color3.fromRGB(35, 38, 42)
local ACCENT = Color3.fromRGB(0, 255, 150)
local OFF = Color3.fromRGB(60, 63, 68)

-- Config
local ConfigFolder = "LockOn"
local ConfigPath = ConfigFolder .. "/Settings.json"
local Config = {
	NotifyEnabled = true,
	TeamCheck = false,
	WallCheck = false,
	Highlight = true,
	TargetPart = "HumanoidRootPart",
	Smooth = 0.3,
	MaxDist = 120,
	BtnSize = 84,
	BtnTransp = 0.15,
	TargetIcon = true,
	IconSize = 96,
	IconTransp = 0.1,
	LockMode = "Camera", -- "Camera" = câmera trava no alvo | "Body" = personagem vira pro alvo, câmera livre
}

local function saveConfig()
	pcall(function()
		if not (writefile and isfolder and makefolder) then return end
		if not isfolder(ConfigFolder) then makefolder(ConfigFolder) end
		writefile(ConfigPath, HttpService:JSONEncode(Config))
	end)
end

pcall(function()
	if isfile and isfile(ConfigPath) then
		local data = HttpService:JSONDecode(readfile(ConfigPath))
		if type(data) == "table" then
			for k, v in pairs(data) do
				if Config[k] ~= nil and type(v) == type(Config[k]) then Config[k] = v end
			end
		end
	end
end)

-- GUI base
local gui = Instance.new("ScreenGui")
gui.Name = "LockOnGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
local okParent = pcall(function()
	gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not okParent or not gui.Parent then gui.Parent = player:WaitForChild("PlayerGui") end

local function create(class, props, children)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do inst[k] = v end
	for _, c in ipairs(children or {}) do c.Parent = inst end
	return inst
end

local function corner(r) return create("UICorner", {CornerRadius = UDim.new(0, r or 10)}) end

-- Notificações
local notifyHolder = create("Frame", {
	Parent = gui, BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(260, 200), ZIndex = 9000,
}, { create("UIListLayout", {Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center}) })

local function notify(title, content, duration)
	if not Config.NotifyEnabled then return end
	local f = create("Frame", {
		Parent = notifyHolder, BackgroundColor3 = BG, BackgroundTransparency = 0.05,
		Size = UDim2.new(1, 0, 0, 46), ZIndex = 9001,
	}, {
		corner(10),
		create("UIStroke", {Color = ACCENT, Thickness = 1.2, Transparency = 0.5}),
		create("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 4), Size = UDim2.new(1, -20, 0, 18),
			Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = ACCENT,
			TextXAlignment = Enum.TextXAlignment.Left, Text = title, ZIndex = 9002,
		}),
		create("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 22), Size = UDim2.new(1, -20, 0, 18),
			Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left, Text = content, ZIndex = 9002,
		}),
	})
	task.delay(duration or 3, function()
		if f and f.Parent then f:Destroy() end
	end)
end
getgenv().LockOnNotify = function(t, c, d)
	local old = Config.NotifyEnabled
	Config.NotifyEnabled = true
	notify(t, c, d)
	Config.NotifyEnabled = old
end

-- Lógica do lock-on
local enabled, target = false, nil

-- Modo "Personagem": devolve a rotação automática do Roblox ao sair do modo
local bodyActive = false
local function restoreRotate()
	if not bodyActive then return end
	bodyActive = false
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.AutoRotate = true end
end
local highlight = create("Highlight", {FillTransparency = 1, OutlineColor = ACCENT, OutlineTransparency = 0})
pcall(function() highlight.Parent = gui end)

local function isValid(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and char:FindFirstChild(Config.TargetPart)
end

local function isVisible(part)
	if not Config.WallCheck then return true end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {player.Character, part.Parent}
	return workspace:Raycast(camera.CFrame.Position, part.Position - camera.CFrame.Position, params) == nil
end

local function getCandidates()
	local list = {}
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not myRoot then return list end
	local center = camera.ViewportSize / 2
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and isValid(plr.Character)
			and not (Config.TeamCheck and player.Team ~= nil and plr.Team == player.Team) then
			local part = plr.Character[Config.TargetPart]
			if (part.Position - myRoot.Position).Magnitude <= Config.MaxDist then
				local pos, onScreen = camera:WorldToViewportPoint(part.Position)
				if onScreen and pos.Z > 0 and isVisible(part) then
					table.insert(list, {plr = plr, score = (Vector2.new(pos.X, pos.Y) - center).Magnitude})
				end
			end
		end
	end
	table.sort(list, function(a, b) return a.score < b.score end)
	return list
end

-- Botões flutuantes
local function makeCircle(text, size, pos)
	return create("TextButton", {
		Parent = gui, Size = UDim2.fromOffset(size, size), Position = pos,
		BackgroundColor3 = BG, BackgroundTransparency = 0.15, AutoButtonColor = false,
		Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.new(1, 1, 1), Text = text,
		TextWrapped = true,
	}, { corner(size), create("UIStroke", {Color = ACCENT, Thickness = 2, Transparency = 0.3}) })
end

local lockBtn = makeCircle("Lock off", 84, UDim2.new(1, -110, 0.5, -90))
lockBtn.TextSize = 14
lockBtn.BackgroundTransparency = 0.15
local swapBtn = makeCircle("TROCAR", 64, UDim2.new(1, -100, 0.5, 15))
swapBtn.TextSize = 12

local swapFollow = {obj = swapBtn, dx = 10, dy = 105}

local function applyButtonStyle()
	local size = Config.BtnSize
	local swapSize = math.floor(size * 0.76)
	lockBtn.Size = UDim2.fromOffset(size, size)
	swapBtn.Size = UDim2.fromOffset(swapSize, swapSize)
	lockBtn.TextSize = 14
	swapBtn.TextSize = math.max(8, math.floor(swapSize * 0.19))
	-- mantém o botão TROCAR centralizado abaixo do LOCK
	swapFollow.dx = (size - swapSize) / 2
	swapFollow.dy = size + 21
	swapBtn.Position = UDim2.new(
		lockBtn.Position.X.Scale, lockBtn.Position.X.Offset + swapFollow.dx,
		lockBtn.Position.Y.Scale, lockBtn.Position.Y.Offset + swapFollow.dy
	)
	-- transparência (fundo, texto e contorno)
	local t = Config.BtnTransp
	for _, b in ipairs({lockBtn, swapBtn}) do
		b.BackgroundTransparency = t
		b.TextTransparency = t * 0.6
		local stroke = b:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = math.clamp(0.3 + t * 0.7, 0, 1)
		end
	end

end
applyButtonStyle()

local gearBtn = create("ImageButton", {
	Parent = gui, BackgroundColor3 = BG, BackgroundTransparency = 0.4,
	Position = UDim2.new(0, 10, 1, -52), Size = UDim2.fromOffset(42, 42),
	Image = "rbxassetid://79568054778195",
}, { corner(10) })

-- Ícone no alvo travado: hexágono girando + losango no centro (aparece nos dois modos de lock)
-- As 6 arestas são posicionadas direto (sem frame girando dentro de frame) e com
-- pontas arredondadas + um pouco de sobra, para os cantos fecharem sem falha.
local ICON_PX = 96
local HEX_R = 38   -- raio do hexágono (px)
local HEX_T = 3    -- espessura da linha (px)
local iconGui = create("BillboardGui", {
	Name = "LockIcon", AlwaysOnTop = true, LightInfluence = 0, Enabled = false,
	Size = UDim2.fromOffset(ICON_PX, ICON_PX), StudsOffset = Vector3.new(0, 0, 0),
})
local hexEdges = {}
for i = 0, 5 do
	hexEdges[i] = create("Frame", {
		Parent = iconGui, BorderSizePixel = 0, BackgroundColor3 = ACCENT, BackgroundTransparency = 0.1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale((HEX_R + HEX_T) / ICON_PX, HEX_T / ICON_PX),
	}, { corner(2) })
end
local HEX_APOTHEM = HEX_R * math.cos(math.rad(30))
local function updateHexIcon(angle)
	for i = 0, 5 do
		local dir = angle + i * 60 + 30
		local rad = math.rad(dir)
		hexEdges[i].Position = UDim2.fromScale(
			0.5 + (HEX_APOTHEM * math.cos(rad)) / ICON_PX,
			0.5 + (HEX_APOTHEM * math.sin(rad)) / ICON_PX
		)
		hexEdges[i].Rotation = dir + 90
	end
end
updateHexIcon(0)
create("Frame", {
	Parent = iconGui, BorderSizePixel = 0, BackgroundColor3 = ACCENT, BackgroundTransparency = 0.1,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(10, 10), Rotation = 45,
})
pcall(function() iconGui.Parent = gui end)

-- Ajustes independentes do marcador verde sobre o alvo
local function applyTargetIconStyle()
    local size = math.clamp(Config.IconSize, 40, 180)
    local transparency = math.clamp(Config.IconTransp, 0, 0.9)
    iconGui.Size = UDim2.fromOffset(size, size)
    for _, obj in ipairs(iconGui:GetChildren()) do
        if obj:IsA("Frame") then
            obj.BackgroundTransparency = transparency
        end
    end
end
applyTargetIconStyle()

local function refreshUI()
    lockBtn.Text = enabled and "Lock on" or "Lock off"
    lockBtn.TextColor3 = enabled and ACCENT or Color3.new(1, 1, 1)
    -- Mantém a transparência configurada em applyButtonStyle().
    highlight.Adornee = (enabled and Config.Highlight and target) and target.Character or nil
    local iconPart = (enabled and Config.TargetIcon and target and target.Character)
        and target.Character:FindFirstChild("HumanoidRootPart") or nil
    iconGui.Adornee = iconPart
    iconGui.Enabled = iconPart ~= nil
end

local function setEnabled(state)
	if state then
		local c = getCandidates()
		target = c[1] and c[1].plr or nil
		enabled = target ~= nil
		if not enabled then notify("Lock-On", "Nenhum alvo no alcance", 2) end
	else
		enabled, target = false, nil
		restoreRotate()
	end
	refreshUI()
end

-- Arrastar + toque
local function makeDraggable(frame, onTap, followers)
	local active, moved, startMouse, startPos
	frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			active, moved = input, false
			startMouse, startPos = input.Position, frame.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not active then return end
		if input == active or input.UserInputType == Enum.UserInputType.MouseMovement then
			local d = input.Position - startMouse
			if moved or d.Magnitude > 10 then
				moved = true
				frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
				for _, f in ipairs(followers or {}) do
					f.obj.Position = UDim2.new(frame.Position.X.Scale, frame.Position.X.Offset + f.dx, frame.Position.Y.Scale, frame.Position.Y.Offset + f.dy)
				end
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if active and input == active then
			if not moved and onTap then onTap() end
			active = nil
		end
	end)
end

makeDraggable(lockBtn, function() setEnabled(not enabled) end, {swapFollow})

swapBtn.Activated:Connect(function()
	if not enabled then return end
	local c = getCandidates()
	if #c < 2 then return end
	for i, v in ipairs(c) do
		if v.plr == target then
			target = c[(i % #c) + 1].plr
			refreshUI()
			return
		end
	end
	target = c[1].plr
	refreshUI()
end)

-- Painel de configurações
local panel = create("Frame", {
	Parent = gui, Visible = false, BackgroundColor3 = BG,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(300, 330), ZIndex = 5000,
}, { corner(12), create("UIStroke", {Color = ACCENT, Thickness = 1.5, Transparency = 0.5}) })

create("TextLabel", {
	Parent = panel, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36),
	Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.new(1, 1, 1),
	Text = "LOCK-ON | SETTINGS", ZIndex = 5001,
})

local closeBtn = create("TextButton", {
	Parent = panel, BackgroundTransparency = 1, Position = UDim2.new(1, -34, 0, 4), Size = UDim2.fromOffset(28, 28),
	Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = Color3.new(1, 1, 1), Text = "×", ZIndex = 5001,
})

local list = create("ScrollingFrame", {
	Parent = panel, BackgroundTransparency = 1, BorderSizePixel = 0,
	Position = UDim2.new(0, 8, 0, 38), Size = UDim2.new(1, -16, 1, -46),
	CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 3, ZIndex = 5001,
}, { create("UIListLayout", {Padding = UDim.new(0, 6)}) })

local function row(name, desc)
	local f = create("Frame", {Parent = list, BackgroundColor3 = ITEM, Size = UDim2.new(1, -4, 0, 46), ZIndex = 5002}, {corner(8)})
	create("TextLabel", {
		Parent = f, BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 5), Size = UDim2.new(1, -110, 0, 18),
		Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left, Text = name, ZIndex = 5003,
	})
	create("TextLabel", {
		Parent = f, BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 23), Size = UDim2.new(1, -110, 0, 16),
		Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Color3.fromRGB(160, 160, 160),
		TextXAlignment = Enum.TextXAlignment.Left, Text = desc, ZIndex = 5003,
	})
	return f
end

local function addToggle(name, desc, key, onChange)
	local f = row(name, desc)
	local b = create("TextButton", {
		Parent = f, Position = UDim2.new(1, -66, 0.5, -12), Size = UDim2.fromOffset(56, 24),
		Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.fromRGB(24, 25, 28), ZIndex = 5003,
	}, {corner(6)})
	local function paint()
		b.Text = Config[key] and "ON" or "OFF"
		b.BackgroundColor3 = Config[key] and ACCENT or OFF
		b.TextColor3 = Config[key] and Color3.fromRGB(24, 25, 28) or Color3.new(1, 1, 1)
	end
	paint()
	b.Activated:Connect(function()
		Config[key] = not Config[key]
		paint(); saveConfig()
		if onChange then onChange() end
	end)
end

local function addStepper(name, desc, key, step, min, max, fmt, onChange)
	local f = row(name, desc)
	local function btn(text, x)
		return create("TextButton", {
			Parent = f, Position = UDim2.new(1, x, 0.5, -12), Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = ACCENT, Font = Enum.Font.GothamBold, TextSize = 14,
			TextColor3 = Color3.fromRGB(24, 25, 28), Text = text, ZIndex = 5003,
		}, {corner(6)})
	end
	local minus, plus = btn("-", -100), btn("+", -34)
	local val = create("TextLabel", {
		Parent = f, BackgroundTransparency = 1, Position = UDim2.new(1, -74, 0.5, -12), Size = UDim2.fromOffset(40, 24),
		Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.new(1, 1, 1), ZIndex = 5003,
	})
	local function paint() val.Text = string.format(fmt, Config[key]) end
	paint()
	local function change(d)
		Config[key] = math.clamp(math.floor((Config[key] + d) / step + 0.5) * step, min, max)
		paint(); saveConfig()
		if onChange then onChange() end
	end
	minus.Activated:Connect(function() change(-step) end)
	plus.Activated:Connect(function() change(step) end)
end

local function addAction(name, desc, label, fn)
	local f = row(name, desc)
	local b = create("TextButton", {
		Parent = f, Position = UDim2.new(1, -86, 0.5, -12), Size = UDim2.fromOffset(76, 24),
		BackgroundColor3 = ACCENT, Font = Enum.Font.GothamBold, TextSize = 10,
		TextColor3 = Color3.fromRGB(24, 25, 28), Text = label, ZIndex = 5003,
	}, {corner(6)})
	b.Activated:Connect(fn)
end

local function addCycle(name, desc, key, options, onChange, labels)
	local f = row(name, desc)
	local b = create("TextButton", {
		Parent = f, Position = UDim2.new(1, -106, 0.5, -12), Size = UDim2.fromOffset(96, 24),
		BackgroundColor3 = ACCENT, Font = Enum.Font.GothamBold, TextSize = 10,
		TextColor3 = Color3.fromRGB(24, 25, 28), ZIndex = 5003,
	}, {corner(6)})
	local function paint() b.Text = (labels and labels[Config[key]]) or (Config[key] == "Head" and "Head" or "Torso") end
	paint()
	b.Activated:Connect(function()
		local i = table.find(options, Config[key]) or 1
		Config[key] = options[(i % #options) + 1]
		paint(); saveConfig()
		if onChange then onChange() end
	end)
end

addToggle("Notificações", "Mostrar alertas na tela", "NotifyEnabled")
addToggle("Ícone no alvo", "Hexágono no inimigo travado", "TargetIcon", refreshUI)
addToggle("Destacar alvo", "Contorno verde no alvo", "Highlight", refreshUI)
addToggle("Team Check", "Ignorar jogadores do seu time", "TeamCheck")
addToggle("Wall Check", "Ignorar alvos atrás de paredes", "WallCheck")
addCycle("Tipo de lock", "Câmera trava / Personagem vira", "LockMode", {"Camera", "Body"}, restoreRotate, {Camera = "Câmera", Body = "Personagem"})
addCycle("Parte do alvo", "Toque para alternar", "TargetPart", {"HumanoidRootPart", "Head"})
addStepper("Suavidade", "Menor = mais suave", "Smooth", 0.05, 0.05, 1, "%.2f")
addStepper("Distância", "Alcance máximo (studs)", "MaxDist", 20, 20, 500, "%d")
addStepper("Tamanho dos botões", "Aumenta ou diminui LOCK/TROCAR", "BtnSize", 4, 48, 140, "%d", applyButtonStyle)
addStepper("Transparência", "0 = sólido, 0.9 = quase invisível", "BtnTransp", 0.05, 0, 0.9, "%.2f", applyButtonStyle)
addStepper("Tamanho do ícone verde", "Ajusta o hexágono sobre o alvo", "IconSize", 8, 40, 180, "%d", applyTargetIconStyle)
addStepper("Transparência do ícone", "0 = sólido, 0.9 = quase invisível", "IconTransp", 0.05, 0, 0.9, "%.2f", applyTargetIconStyle)

gearBtn.Activated:Connect(function() panel.Visible = not panel.Visible end)
closeBtn.Activated:Connect(function() panel.Visible = false end)

-- Tecla Q (PC)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Q then setEnabled(not enabled) end
end)

-- Loop da câmera (depois do controle padrão do Roblox)
RunService:UnbindFromRenderStep("LockOnCamera")
RunService:BindToRenderStep("LockOnCamera", Enum.RenderPriority.Camera.Value + 1, function()
	if not enabled then return end
	updateHexIcon((os.clock() * 45) % 360)
	camera = workspace.CurrentCamera
	if not target or not isValid(target.Character) then
		setEnabled(false)
		return
	end
	local part = target.Character[Config.TargetPart]
	if Config.LockMode == "Body" then
		-- personagem vira pro alvo (só no plano horizontal), câmera fica livre
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum then
			local st = hum:GetState()
			-- caído / ragdoll / levantando / deitado: não mexe no corpo (evita andar deitado)
			local down = hum.PlatformStand or hum.Sit
				or st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Ragdoll
				or st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.GettingUp
				or st == Enum.HumanoidStateType.Dead
				or root.CFrame.UpVector.Y < 0.85
			if down then
				restoreRotate() -- devolve o controle normal do Roblox enquanto estiver no chão
			else
				bodyActive = true
				hum.AutoRotate = false
				local pos = root.Position
				local look = Vector3.new(part.Position.X, pos.Y, part.Position.Z)
				if (look - pos).Magnitude > 0.1 then
					root.CFrame = root.CFrame:Lerp(CFrame.lookAt(pos, look), Config.Smooth)
				end
			end
		end
	else
		restoreRotate()
		camera.CFrame = camera.CFrame:Lerp(CFrame.new(camera.CFrame.Position, part.Position), Config.Smooth)
	end
end)

notify("Lock-On", "✅ Carregado! Toque em LOCK para travar", 4)
