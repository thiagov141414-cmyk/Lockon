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
	PauseOnSkill = true,
	Debug = false,
	PauseOnDash = true,
	UpperBtn = true,
	UpperDelay = 0.05,
	M1Path = "",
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
local dashPauseUntil = 0 -- pausa pelo salto/dash para trás
local paused = false -- trava pausada enquanto a animação da habilidade que acertou toca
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

local lockBtn = makeCircle("LOCK\nOFF", 84, UDim2.new(1, -110, 0.5, -90))
local swapBtn = makeCircle("TROCAR", 64, UDim2.new(1, -100, 0.5, 15))
swapBtn.TextSize = 12
local upperBtn = makeCircle("UPPER", 64, UDim2.new(1, -205, 0.5, -60))
upperBtn.Visible = Config.UpperBtn
local startM1Calibration -- definida mais abaixo

local swapFollow = {obj = swapBtn, dx = 10, dy = 105}

local function applyButtonStyle()
	local size = Config.BtnSize
	local swapSize = math.floor(size * 0.76)
	lockBtn.Size = UDim2.fromOffset(size, size)
	swapBtn.Size = UDim2.fromOffset(swapSize, swapSize)
	upperBtn.Size = UDim2.fromOffset(swapSize, swapSize)
	upperBtn.TextSize = math.max(8, math.floor(swapSize * 0.19))
	lockBtn.TextSize = math.max(8, math.floor(size * 0.18))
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
	for _, b in ipairs({lockBtn, swapBtn, upperBtn}) do
		b.BackgroundTransparency = t
		b.TextTransparency = t * 0.6
		local stroke = b:FindFirstChildOfClass("UIStroke")
		if stroke then stroke.Transparency = math.clamp(0.3 + t * 0.7, 0, 1) end
	end
end
applyButtonStyle()

local gearBtn = create("ImageButton", {
	Parent = gui, BackgroundColor3 = BG, BackgroundTransparency = 0.4,
	Position = UDim2.new(0, 10, 1, -52), Size = UDim2.fromOffset(42, 42),
	Image = "rbxassetid://79568054778195",
}, { corner(10) })

local function refreshUI()
	lockBtn.Text = enabled and (paused and "LOCK\nPAUSA" or "LOCK\nON") or "LOCK\nOFF"
	lockBtn.BackgroundColor3 = enabled and Color3.fromRGB(0, 120, 70) or BG
	highlight.Adornee = (enabled and Config.Highlight and target) and target.Character or nil
end

local function setEnabled(state)
	if state then
		local c = getCandidates()
		target = c[1] and c[1].plr or nil
		enabled = target ~= nil
		if not enabled then notify("Lock-On", "Nenhum alvo no alcance", 2) end
	else
		enabled, target = false, nil
		paused = false
		dashPauseUntil = 0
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

local function addCycle(name, desc, key, options, onChange)
	local f = row(name, desc)
	local b = create("TextButton", {
		Parent = f, Position = UDim2.new(1, -106, 0.5, -12), Size = UDim2.fromOffset(96, 24),
		BackgroundColor3 = ACCENT, Font = Enum.Font.GothamBold, TextSize = 10,
		TextColor3 = Color3.fromRGB(24, 25, 28), ZIndex = 5003,
	}, {corner(6)})
	local function paint() b.Text = Config[key] == "Head" and "Head" or "Torso" end
	paint()
	b.Activated:Connect(function()
		local i = table.find(options, Config[key]) or 1
		Config[key] = options[(i % #options) + 1]
		paint(); saveConfig()
		if onChange then onChange() end
	end)
end

addToggle("Notificações", "Mostrar alertas na tela", "NotifyEnabled")
addToggle("Destacar alvo", "Contorno verde no alvo", "Highlight", refreshUI)
addToggle("Pausar na habilidade", "1º dano de 1-4 pausa; volta ao acabar/cair no chão", "PauseOnSkill")
addToggle("Botão Uppercut", "Mostra o botão UPPER (pulo + soco)", "UpperBtn", function()
	upperBtn.Visible = Config.UpperBtn
end)
addAction("Calibrar soco (M1)", "Toque no botão de soco do jogo", "Calibrar", function()
	panel.Visible = false
	if startM1Calibration then startM1Calibration() end
end)
addStepper("Atraso do soco", "Tempo entre pulo e soco (s)", "UpperDelay", 0.05, 0, 0.5, "%.2f")
addToggle("Pausar no salto p/ trás", "Solta a trava durante o dash para trás", "PauseOnDash")
addToggle("Modo debug", "Mostra avisos de animação/acerto (calibração)", "Debug")
addToggle("Team Check", "Ignorar jogadores do seu time", "TeamCheck")
addToggle("Wall Check", "Ignorar alvos atrás de paredes", "WallCheck")
addCycle("Parte do alvo", "Toque para alternar", "TargetPart", {"HumanoidRootPart", "Head"})
addStepper("Suavidade", "Menor = mais suave", "Smooth", 0.05, 0.05, 1, "%.2f")
addStepper("Distância", "Alcance máximo (studs)", "MaxDist", 20, 20, 500, "%d")
addStepper("Tamanho dos botões", "Aumenta ou diminui LOCK/TROCAR", "BtnSize", 4, 48, 140, "%d", applyButtonStyle)
addStepper("Transparência", "0 = sólido, 0.9 = quase invisível", "BtnTransp", 0.05, 0, 0.9, "%.2f", applyButtonStyle)

gearBtn.Activated:Connect(function() panel.Visible = not panel.Visible end)
closeBtn.Activated:Connect(function() panel.Visible = false end)

-- Detecção de habilidade (animação) + acerto no alvo
local skillTracks, hitTracks = {}, {}
local function dbg(msg)
	if not Config.Debug then return end
	local old = Config.NotifyEnabled
	Config.NotifyEnabled = true
	notify("DEBUG", msg, 2.5)
	Config.NotifyEnabled = old
end
local skillWindowUntil = 0
local skillArmedUntil = 0 -- acertos até aqui contam como da habilidade (projéteis/sem animação)
local hitPauseUntil = 0 -- pausa por acertos em sequência (fim = sem dano por PauseTail s)
local PAUSE_TAIL = 1.0 -- sem dano por esse tempo = ação acabou
local MAX_PAUSE = 5 -- trava de segurança: nunca fica pausado mais que isso
local skillPaused = false -- pausa causada por habilidade acertada
local lastSkillSlot = nil -- qual slot (1-4) foi usado por último
local SKILL2_ARMED = 5 -- habilidade 2 (contra-ataque): espera mais tempo pelo acerto
local SKILL2_TAIL = 1.0 -- habilidade 2: pausa até 1 s depois do acerto
local skillConsumed = false -- cada vez que você usa 1-4 vale uma pausa
local ARMED_TIME = 2.5 -- só animações iniciadas logo após usar 1/2/3/4 contam como habilidade
local function markSkillInput(src, slot)
	lastSkillSlot = slot
	skillWindowUntil = os.clock() + 1.2
	skillArmedUntil = os.clock() + (slot == 2 and SKILL2_ARMED or ARMED_TIME)
	skillConsumed = false
	dbg("Habilidade " .. tostring(slot or "?") .. " usada (" .. (src or "?") .. ")")
end

-- Teclas 1-4 (PC)
local skillKeys = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
}
UserInputService.InputBegan:Connect(function(input)
	if UserInputService:GetFocusedTextBox() then return end
	if skillKeys[input.KeyCode] then markSkillInput("tecla", skillKeys[input.KeyCode]) end
end)

-- Slots 1-4 da barra de habilidades (toque no celular): acha os textos "1".."4" na parte de baixo da tela
local hookedSlots = {}
local function hookSlot(obj, digit)
	if hookedSlots[obj] or not obj:IsA("GuiObject") then return end
	hookedSlots[obj] = digit
	obj.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			markSkillInput("slot " .. obj.Name, digit)
		end
	end)
end

local function isDigitLabel(o)
	return (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text:match("^%s*[1-4]%s*$") ~= nil
end
local function countDigits(root)
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do
		if isDigitLabel(d) then n += 1 end
	end
	return n
end

local function tryHookLabel(lbl)
	if not isDigitLabel(lbl) then return end
	if gui and lbl:IsDescendantOf(gui) then return end
	if lbl.AbsolutePosition.Y < camera.ViewportSize.Y * 0.5 then return end -- só a barra de baixo
	local digit = tonumber(lbl.Text:match("[1-4]"))
	-- sobe até o maior container que ainda contém só este número (o slot inteiro)
	local container = lbl.Parent
	for _ = 1, 3 do
		local up = container and container.Parent
		if up and up:IsA("GuiObject") and countDigits(up) == 1 then container = up else break end
	end
	hookSlot(lbl, digit)
	if container and container:IsA("GuiObject") then
		hookSlot(container, digit)
		for _, d in ipairs(container:GetDescendants()) do hookSlot(d, digit) end
	end
end

task.spawn(function()
	local pg = player:WaitForChild("PlayerGui")
	for _, d in ipairs(pg:GetDescendants()) do tryHookLabel(d) end
	pg.DescendantAdded:Connect(function(d)
		task.defer(tryHookLabel, d)
	end)
end)

local function updatePaused()
	local now = os.clock()
	local ps = next(hitTracks) ~= nil or now < hitPauseUntil
	if skillPaused and not ps then skillConsumed = true end -- pausa da habilidade terminou
	skillPaused = ps
	local p = ps or now < dashPauseUntil
	if p ~= paused then
		paused = p
		refreshUI()
	end
end

local currentAnimator = nil
local seenTracks = setmetatable({}, {__mode = "k"})

local function handleTrack(track)
	if seenTracks[track] then return end
	seenTracks[track] = true
	local anim = track.Animation
	local aname = anim and anim.Name or "?"
	local aid = anim and tostring(anim.AnimationId):match("%d+") or "?"
	local inWindow = os.clock() <= skillWindowUntil or next(skillTracks) ~= nil
	local ignored = track.Looped or track.Priority == Enum.AnimationPriority.Core
	dbg(string.format("Anim %s #%s %s len=%.2f %s", aname, aid:sub(-5), track.Priority.Name,
		track.Length, ignored and "[loop/core]" or (inWindow and "[SKILL]" or "[M1/outro]")))
	-- ignora loops/core e qualquer animação que NÃO veio de uma habilidade (ex.: soco M1)
	if ignored or not inWindow then return end
	skillTracks[track] = true
	local function finish()
		if not skillTracks[track] then return end
		skillTracks[track] = nil
		hitTracks[track] = nil
		updatePaused()
	end
	track.Stopped:Once(finish)
	track.Ended:Once(finish)
end

local function hookCharacter(char)
	skillTracks, hitTracks = {}, {}
	currentAnimator = nil
	updatePaused()
	task.spawn(function()
		local hum = char:WaitForChild("Humanoid", 10)
		local animator = hum and (hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5))
		-- se o jogo usa Tools para as habilidades, equipar a tool também conta como usar a habilidade
		char.ChildAdded:Connect(function(c)
			if c:IsA("Tool") then markSkillInput("tool " .. c.Name) end
		end)
		if not animator then return end
		currentAnimator = animator
		animator.AnimationPlayed:Connect(handleTrack)
	end)
end

-- Polling: pega também animações que o evento AnimationPlayed não avisou (ex.: tocadas pelo servidor)
RunService.Heartbeat:Connect(function()
	if not currentAnimator then return end
	for _, track in ipairs(currentAnimator:GetPlayingAnimationTracks()) do
		handleTrack(track)
	end
	-- limpa trilhas que pararam sem disparar evento
	for t in pairs(skillTracks) do
		if not t.IsPlaying then
			skillTracks[t] = nil
			hitTracks[t] = nil
			updatePaused()
		end
	end
end)

if player.Character then hookCharacter(player.Character) end
player.CharacterAdded:Connect(hookCharacter)

local lastTarget, lastHealth = nil, nil
local enemyWasAir, pauseStart, pauseSlot = false, 0, nil
local function checkHit()
	if not (enabled and target and Config.PauseOnSkill) then
		lastTarget, lastHealth = nil, nil
		hitPauseUntil, enemyWasAir = 0, false
		if next(hitTracks) then hitTracks = {} end
		updatePaused()
		return
	end
	local hum = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if lastTarget ~= target then
		lastTarget, lastHealth = target, hum.Health
		return
	end
	local now = os.clock()
	if hum.Health < lastHealth then
		-- primeiro dano depois de usar uma habilidade (1-4) liga a pausa; danos seguintes mantêm
		if skillPaused or (not skillConsumed and (next(skillTracks) or now <= skillArmedUntil)) then
			if not skillPaused then
				pauseStart, enemyWasAir, pauseSlot = now, false, lastSkillSlot
				dbg(pauseSlot == 2 and "ACERTO (hab. 2)! pausa até 1s depois" or "ACERTO! pausando até a habilidade acabar")
			end
			if pauseSlot == 2 then
				hitPauseUntil = now + SKILL2_TAIL -- só o tempo: acerto + 1 s
			else
				for t in pairs(skillTracks) do hitTracks[t] = true end
				hitPauseUntil = now + PAUSE_TAIL
			end
		else
			dbg("Dano no alvo, mas sem habilidade ativa")
		end
	end
	lastHealth = hum.Health
	if skillPaused then
		-- inimigo foi pro ar e voltou ao chão: acabou
		if pauseSlot == 2 then
			-- habilidade 2: nada de queda/animação, só o acerto + 1 s
		elseif hum.FloorMaterial == Enum.Material.Air then
			enemyWasAir = true
		elseif enemyWasAir then
			dbg("Inimigo caiu no chão — voltando a travar")
			hitPauseUntil = 0; hitTracks = {}
		end
		if now - pauseStart > MAX_PAUSE then
			dbg("Tempo máximo da pausa")
			hitPauseUntil = 0; hitTracks = {}
		end
	end
	updatePaused() -- encerra a pausa quando a animação acaba e não há mais dano
end

-- Salto/dash para trás: pausa a trava enquanto você se afasta rápido do alvo
local DASH_SPEED = 38 -- studs/s afastando do alvo (correr normal ~16)
local MAX_DASH_PAUSE = 1.5
local lastPos, lastT, dashing, dashStart, dashLocked = nil, nil, false, 0, false
local function checkDash()
	local now = os.clock()
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local tRoot = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	if not (Config.PauseOnDash and myRoot and tRoot) then
		lastPos, lastT, dashing, dashPauseUntil = nil, nil, false, 0
		updatePaused()
		return
	end
	local pos = myRoot.Position
	if lastPos and lastT and now > lastT then
		local away = Vector3.new(pos.X - tRoot.Position.X, 0, pos.Z - tRoot.Position.Z)
		local move = Vector3.new(pos.X - lastPos.X, 0, pos.Z - lastPos.Z) / (now - lastT)
		local speedAway = away.Magnitude > 0.1 and move:Dot(away.Unit) or 0
		if speedAway > DASH_SPEED and not dashLocked then
			if not dashing then
				dashing, dashStart = true, now
				dbg("Salto p/ trás detectado — pausando")
			end
			dashPauseUntil = now + 0.25
			if now - dashStart > MAX_DASH_PAUSE then
				dashPauseUntil, dashLocked = 0, true
			end
		else
			if speedAway <= DASH_SPEED then dashLocked = false end
			if dashing and now >= dashPauseUntil then dashing = false end
		end
	end
	lastPos, lastT = pos, now
	updatePaused()
end

-- Uppercut automático: 1 toque no botão UPPER = pulo + soco
local GuiService = game:GetService("GuiService")
local VIM = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local m1Button = nil

local function pathOf(obj)
	local pg = player:FindFirstChild("PlayerGui")
	local names, o = {}, obj
	while o and o ~= pg do
		table.insert(names, 1, o.Name)
		o = o.Parent
	end
	if o ~= pg then return "" end
	return table.concat(names, "/")
end

local function resolvePath(path)
	local o = player:FindFirstChild("PlayerGui")
	if not o or path == "" then return nil end
	for name in path:gmatch("[^/]+") do
		o = o and o:FindFirstChild(name)
	end
	return o
end

-- "Aperta" um botão da interface: 1) sinais conectados 2) toque virtual no centro do botão
local function pressGui(btn)
	local fired = false
	if getconnections then
		for _, ev in ipairs({"Activated", "MouseButton1Down", "MouseButton1Click", "TouchTap"}) do
			local ok, conns = pcall(function() return getconnections(btn[ev]) end)
			if ok and conns then
				for _, c in ipairs(conns) do
					if pcall(function() c:Fire() end) then fired = true end
				end
			end
		end
	end
	if fired then return "sinal" end
	if VIM then
		local sg = btn:FindFirstAncestorOfClass("ScreenGui")
		local center = btn.AbsolutePosition + btn.AbsoluteSize / 2
		if not (sg and sg.IgnoreGuiInset) then center += GuiService:GetGuiInset() end
		local ok = pcall(function()
			VIM:SendTouchEvent(97, 0, center.X, center.Y)
			task.wait(0.05)
			VIM:SendTouchEvent(97, 2, center.X, center.Y)
		end)
		if ok then return "toque" end
	end
	return nil
end

local calibrating = false
startM1Calibration = function()
	if calibrating then return end
	calibrating = true
	notify("Calibrar soco", "Toque no botão de SOCO do jogo", 6)
	local conn
	conn = UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		local pg = player:FindFirstChild("PlayerGui")
		local objs = pg and pg:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y) or {}
		local pick
		for _, o in ipairs(objs) do
			if not (gui and o:IsDescendantOf(gui)) then
				if o:IsA("GuiButton") then
					pick = o
					break
				end
				pick = pick or o
			end
		end
		if not pick then return end
		m1Button = pick
		Config.M1Path = pathOf(pick)
		saveConfig()
		conn:Disconnect()
		calibrating = false
		notify("Calibrar soco", "✅ Soco salvo: " .. pick.Name, 3)
	end)
	task.delay(10, function()
		if calibrating then
			conn:Disconnect()
			calibrating = false
			notify("Calibrar soco", "Cancelado (sem toque)", 2)
		end
	end)
end

local upperBusy = false
local function doUppercut()
	if upperBusy then return end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	if not (m1Button and m1Button.Parent) then m1Button = resolvePath(Config.M1Path) end
	if not m1Button then
		notify("Uppercut", "Calibre o soco primeiro (toque no botão de soco)", 3)
		startM1Calibration()
		return
	end
	upperBusy = true
	hum.Jump = true
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
	task.wait(Config.UpperDelay)
	local how = pressGui(m1Button)
	if how then
		dbg("Uppercut (soco via " .. how .. ")")
	else
		notify("Uppercut", "Não consegui apertar o soco. Recalibre.", 3)
	end
	task.delay(0.4, function() upperBusy = false end)
end

makeDraggable(upperBtn, doUppercut)

-- Tecla Q (PC)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Q then setEnabled(not enabled) end
end)

-- Loop da câmera (depois do controle padrão do Roblox)
RunService:UnbindFromRenderStep("LockOnCamera")
RunService:BindToRenderStep("LockOnCamera", Enum.RenderPriority.Camera.Value + 1, function()
	if not enabled then return end
	camera = workspace.CurrentCamera
	if not target or not isValid(target.Character) then
		setEnabled(false)
		return
	end
	checkDash()
	checkHit()
	if paused then return end
	local part = target.Character[Config.TargetPart]
	camera.CFrame = camera.CFrame:Lerp(CFrame.new(camera.CFrame.Position, part.Position), Config.Smooth)
end)

notify("Lock-On", "✅ Carregado! Toque em LOCK para travar", 4)
