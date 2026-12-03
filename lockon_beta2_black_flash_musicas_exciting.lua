--[[ 
    Lock-On | Mobile (Delta)
    Visual no mesmo estilo do hub de emotes: tema escuro com cor de destaque trocável, botão de engrenagem,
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
	IconSkin = "Mira", -- Mira ou OlhoSolar
	IconSpin = true,
	IntroEnabled = true,
	PunchEffects = false, -- efeitos visuais locais ao ativar uma ferramenta de ataque
	BlackFlashSoundId = "134898404915122", -- som do impacto Black Flash
	MusicId = "", -- ID escolhido no catálogo Exciting
	IntroVideoId = "", -- não é necessário para a abertura animada
	IntroSpriteId = "", -- ID da sprite sheet enviada como imagem ao Roblox
	SoundEnabled = true,
	SoundId = "",   -- opcional: ID de um som seu (deixe vazio para usar o som de mira embutido)
	Theme = "Verde",   -- Verde, Azul, Roxo, Vermelho, Rosa, Laranja, Ciano, Branco ou Custom
	CustomR = 0,
	CustomG = 255,
	CustomB = 150,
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

-- Temas
local THEMES = {
	Verde    = {accent = {0, 255, 150},  bg = {24, 25, 28}, item = {35, 38, 42}, off = {60, 63, 68}},
	Azul     = {accent = {60, 150, 255}, bg = {21, 24, 31}, item = {30, 35, 44}, off = {55, 60, 70}},
	Roxo     = {accent = {170, 100, 255}, bg = {26, 23, 34}, item = {38, 33, 50}, off = {64, 58, 78}},
	Vermelho = {accent = {255, 70, 90},  bg = {28, 22, 24}, item = {44, 32, 35}, off = {72, 58, 62}},
	Rosa     = {accent = {255, 105, 180}, bg = {28, 21, 25}, item = {46, 32, 40}, off = {74, 58, 66}},
	Laranja  = {accent = {255, 150, 40}, bg = {28, 25, 20}, item = {44, 38, 30}, off = {72, 65, 56}},
	Ciano    = {accent = {0, 220, 255},  bg = {20, 25, 28}, item = {30, 40, 44}, off = {56, 68, 74}},
	Branco   = {accent = {235, 235, 235}, bg = {18, 18, 18}, item = {30, 30, 30}, off = {58, 58, 58}},
}
local THEME_ORDER = {"Verde", "Azul", "Roxo", "Vermelho", "Rosa", "Laranja", "Ciano", "Branco", "Custom"}
local THEME_LABELS = {
	Verde = "Verde", Azul = "Azul", Roxo = "Roxo", Vermelho = "Vermelho", Rosa = "Rosa",
	Laranja = "Laranja", Ciano = "Ciano", Branco = "Branco", Custom = "Personalizado",
}

local DARKTXT = Color3.fromRGB(24, 25, 28)
local LIGHTTXT = Color3.fromRGB(250, 250, 250)

local BG, ITEM, ACCENT, OFF, ONTEXT

local function buildPalette()
	local p
	local t = THEMES[Config.Theme]
	if t then
		p = {
			ACCENT = Color3.fromRGB(unpack(t.accent)), BG = Color3.fromRGB(unpack(t.bg)),
			ITEM = Color3.fromRGB(unpack(t.item)), OFF = Color3.fromRGB(unpack(t.off)),
		}
	else
		local acc = Color3.fromRGB(math.clamp(Config.CustomR, 0, 255), math.clamp(Config.CustomG, 0, 255), math.clamp(Config.CustomB, 0, 255))
		p = {
			ACCENT = acc,
			BG = Color3.fromRGB(24, 25, 28):Lerp(acc, 0.06),
			ITEM = Color3.fromRGB(35, 38, 42):Lerp(acc, 0.06),
			OFF = Color3.fromRGB(60, 63, 68):Lerp(acc, 0.06),
		}
	end
	local a = p.ACCENT
	-- texto escuro em cores claras, texto claro em cores escuras
	p.ONTEXT = (0.299 * a.R + 0.587 * a.G + 0.114 * a.B) > 0.5 and DARKTXT or LIGHTTXT
	return p
end

local function setPalette(p)
	BG, ITEM, ACCENT, OFF, ONTEXT = p.BG, p.ITEM, p.ACCENT, p.OFF, p.ONTEXT
end
setPalette(buildPalette())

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

-- Aplica o tema na hora (recolore tudo que já está na tela)
local hexBox, themeCyclePaint

local function toHex(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function near(a, b)
	return math.abs(a.R - b.R) < 0.005 and math.abs(a.G - b.G) < 0.005 and math.abs(a.B - b.B) < 0.005
end

local function applyTheme()
	local old = {ACCENT = ACCENT, BG = BG, ITEM = ITEM, OFF = OFF, ONTEXT = ONTEXT}
	setPalette(buildPalette())
	local new = {ACCENT = ACCENT, BG = BG, ITEM = ITEM, OFF = OFF, ONTEXT = ONTEXT}
	local fillKeys = {"ACCENT", "BG", "ITEM", "OFF"}
	local textKeys = {"ACCENT", "ONTEXT"}
	local function remap(c, keys)
		for _, k in ipairs(keys) do
			if near(c, old[k]) then return new[k] end
		end
		return nil
	end
	for _, obj in ipairs(gui:GetDescendants()) do
		if obj:IsA("GuiObject") then
			local n = remap(obj.BackgroundColor3, fillKeys)
			if n then obj.BackgroundColor3 = n end
			if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
				local t = remap(obj.TextColor3, textKeys)
				if t then obj.TextColor3 = t end
			end
		elseif obj:IsA("UIStroke") then
			local n = remap(obj.Color, fillKeys)
			if n then obj.Color = n end
		elseif obj:IsA("Highlight") then
			local n = remap(obj.OutlineColor, fillKeys)
			if n then obj.OutlineColor = n end
		end
	end
	if hexBox then hexBox.Text = toHex(ACCENT) end
end

-- Notificações
local notifyHolder = create("Frame", {
	Parent = gui, BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(260, 200), ZIndex = 9000,
}, { create("UIListLayout", {Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center}) })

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

-- ============================================================================
-- Ícone no alvo travado (com SKINS)
-- Cada skin é desenhada com Frames num espaço de 100x100 unidades (centro = 0,0).
-- Tudo escala junto com "Tamanho do ícone do alvo" e gira com "Girar ícone".
-- ============================================================================
local ICON_PX = 96
local iconGui = create("BillboardGui", {
	Name = "LockIcon", AlwaysOnTop = true, LightInfluence = 0, Enabled = false,
	Size = UDim2.fromOffset(ICON_PX, ICON_PX), StudsOffset = Vector3.new(0, 0, 0),
})
pcall(function() iconGui.Parent = gui end)

local SK_RED   = Color3.fromRGB(255, 25, 25)
local SK_DRED  = Color3.fromRGB(150, 0, 0)
local SK_WHITE = Color3.fromRGB(255, 255, 255)
local SK_DARK  = Color3.fromRGB(25, 0, 0)

local SKIN_ORDER = {"Mira", "OlhoSolar"}
local SKIN_LABELS = {Mira = "Mira", OlhoSolar = "Olho Solar"}
local SKIN_SPEED = {Mira = 30, OlhoSolar = 25}

local iconParts = {}   -- {f, x, y, rot, sp, kind, thick}
local curSp = 1        -- multiplicador de giro da camada atual (0 = parada, -1 = sentido contrário)

local function clearSkin()
	for _, p in ipairs(iconParts) do p.f:Destroy() end
	table.clear(iconParts)
end

local function addPart(f, x, y, rot, kind, thick)
	f.Parent = iconGui
	iconParts[#iconParts + 1] = {f = f, x = x, y = y, rot = rot, sp = curSp, kind = kind, thick = thick}
end

local function rad(a) return math.rad(a) end
local function pol(r, a) return r * math.cos(rad(a)), r * math.sin(rad(a)) end
local function rotv(x, y, a)
	local c, s = math.cos(rad(a)), math.sin(rad(a))
	return x * c - y * s, x * s + y * c
end

-- retângulo centrado em (x,y), comprimento L (eixo do giro), largura W, rotação rot
local function rect(x, y, L, W, rot, color)
	local f = create("Frame", {
		BorderSizePixel = 0, BackgroundColor3 = color, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5 + x / 100, 0.5 + y / 100),
		Size = UDim2.fromScale(L / 100, W / 100), Rotation = rot,
	})
	addPart(f, x, y, rot, "fill")
end

local function seg(x1, y1, x2, y2, t, color)
	local dx, dy = x2 - x1, y2 - y1
	local L = math.sqrt(dx * dx + dy * dy)
	if L < 0.01 then return end
	rect((x1 + x2) / 2, (y1 + y2) / 2, L + t * 0.6, t, math.deg(math.atan2(dy, dx)), color)
end

local function poly(pts, t, color, closed)
	for i = 1, #pts - 1 do seg(pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2], t, color) end
	if closed then seg(pts[#pts][1], pts[#pts][2], pts[1][1], pts[1][2], t, color) end
end

local function arc(r, a1, a2, t, color)
	local n = math.max(3, math.floor(math.abs(a2 - a1) / 9))
	local pts = {}
	for i = 0, n do
		local x, y = pol(r, a1 + (a2 - a1) * i / n)
		pts[#pts + 1] = {x, y}
	end
	poly(pts, t, color)
end

-- forma que afina de largura w0 (na base) até w1 (na ponta), saindo de (x,y) na direção ang
local function taper(x, y, ang, L, w0, w1, color, steps)
	steps = steps or 7
	for i = 0, steps - 1 do
		local d = (i + 0.5) * L / steps
		local w = w0 + (w1 - w0) * (i + 0.5) / steps
		rect(x + d * math.cos(rad(ang)), y + d * math.sin(rad(ang)), L / steps + 0.8, math.max(w, 0.8), ang, color)
	end
end

-- losango longo (espinho) ao longo do ângulo ang, de r0 a r1, mais largo em rm
local function diamond(ang, r0, rm, r1, w, color)
	local x, y = pol(r0, ang)
	taper(x, y, ang, rm - r0, 0, w, color)
	x, y = pol(r1, ang)
	taper(x, y, ang + 180, r1 - rm, 0, w, color)
end

local function dot(x, y, d, color)
	local f = create("Frame", {
		BorderSizePixel = 0, BackgroundColor3 = color, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5 + x / 100, 0.5 + y / 100), Size = UDim2.fromScale(d / 100, d / 100),
	}, { create("UICorner", {CornerRadius = UDim.new(0.5, 0)}) })
	addPart(f, x, y, 0, "fill")
end

local function ring(r, t, color)
	local f = create("Frame", {
		BorderSizePixel = 0, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2 * r / 100, 2 * r / 100),
	}, {
		create("UICorner", {CornerRadius = UDim.new(0.5, 0)}),
		create("UIStroke", {Color = color, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}),
	})
	addPart(f, 0, 0, 0, "ring", t)
end

-- pontos locais -> espaço do ícone (gira em torno de (cx,cy) por a graus)
local function loc(pts, cx, cy, a)
	local out = {}
	for i, p in ipairs(pts) do
		local x, y = rotv(p[1], p[2], a)
		out[i] = {cx + x, cy + y}
	end
	return out
end

local function bez(p0, p1, p2, n)
	local pts = {}
	for i = 0, n do
		local u = i / n
		pts[#pts + 1] = {
			(1 - u) ^ 2 * p0[1] + 2 * u * (1 - u) * p1[1] + u * u * p2[1],
			(1 - u) ^ 2 * p0[2] + 2 * u * (1 - u) * p1[2] + u * u * p2[2],
		}
	end
	return pts
end

-- contorno de olho (amêndoa) de x0 a x1 com altura h; devolve metade de cima e de baixo
local function almond(x0, x1, h)
	local up, dn, n = {}, {}, 10
	for i = 0, n do
		local u = i / n
		local y = h / 2 * (1 - (2 * u - 1) ^ 2)
		local x = x0 + (x1 - x0) * u
		up[#up + 1] = {x, -y}
		dn[#dn + 1] = {x, y}
	end
	return up, dn
end

local SKINS = {}

-- 16: mira
SKINS.Mira = function()
	curSp = 0
	dot(0, 0, 5, SK_RED); ring(10, 1.6, SK_RED)
	for _, a in ipairs({-90, 0, 90, 180}) do
		diamond(a, 16, 40, 50, 5, SK_RED)
		for _, tk in ipairs({{27, 9}, {32, 5}}) do
			local x, y = pol(tk[1], a)
			local dx, dy = rotv(0, tk[2] / 2, a)
			seg(x - dx, y - dy, x + dx, y + dy, 1.4, SK_RED)
		end
	end
	curSp = 1
	for _, a in ipairs({45, 135, 225, 315}) do
		arc(43, a - 30, a + 30, 3.4, SK_RED)
		arc(38.5, a - 24, a + 24, 1.1, SK_WHITE)
	end
end

-- 12: olho com 8 raios
SKINS.OlhoSolar = function()
	curSp = 1
	for _, a in ipairs({-90, 0, 90, 180}) do
		local x, y = pol(15, a); taper(x, y, a, 35, 4.5, 0, SK_RED)
	end
	for _, a in ipairs({-45, 45, 135, 225}) do
		local x, y = pol(15, a); taper(x, y, a, 27, 4, 0, SK_RED)
	end
	curSp = 0
	local up, dn = almond(-17, 17, 20)
	poly(up, 2.4, SK_RED); poly(dn, 2.4, SK_RED)
	ring(6.5, 2.2, SK_RED); dot(0, 0, 5, SK_RED)
end

local function applyTargetIconStyle()
	local size = math.clamp(Config.IconSize, 40, 180)
	local transparency = math.clamp(Config.IconTransp, 0, 0.9)
	iconGui.Size = UDim2.fromOffset(size, size)
	for _, p in ipairs(iconParts) do
		if p.kind == "fill" then
			p.f.BackgroundTransparency = transparency
		elseif p.kind == "ring" then
			local st = p.f:FindFirstChildOfClass("UIStroke")
			if st then st.Transparency = transparency; st.Thickness = math.max(1, p.thick * size / 100) end
		end
	end
end

local function buildSkin()
	clearSkin()
	curSp = 1
	local fn = SKINS[Config.IconSkin] or SKINS.Mira
	fn()
	applyTargetIconStyle()
end

-- gira as camadas móveis (angle em graus; cada camada tem seu multiplicador)
local function updateIconSpin(angle)
	for _, p in ipairs(iconParts) do
		if p.sp ~= 0 then
			local a = angle * p.sp
			if p.x ~= 0 or p.y ~= 0 then
				local x, y = rotv(p.x, p.y, a)
				p.f.Position = UDim2.fromScale(0.5 + x / 100, 0.5 + y / 100)
			end
			p.f.Rotation = p.rot + a
		end
	end
end

local function iconAngle()
	if not Config.IconSpin then return 0 end
	return (os.clock() * (SKIN_SPEED[Config.IconSkin] or 45)) % 360
end

buildSkin()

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

-- ============================================================================
-- Som de alerta de mira (estilo jato: um apito curto e agudo ao travar)
-- Gerado por código: não precisa de ID nem de upload. Precisa de writefile + getcustomasset.
-- ============================================================================
local SoundService = game:GetService("SoundService")
local lockSounds = {}

local function tone(t, f)
	return (math.sin(2 * math.pi * f * t) + 0.3 * math.sin(2 * math.pi * 3 * f * t)) / 1.3
end
local function gate(t, a, b, att, rel)
	if t < a or t > b then return 0 end
	return math.min((t - a) / (att or 0.004), 1) * math.min((b - t) / (rel or 0.02), 1)
end

-- Apito curto e agudo (estilo alerta de jato)
local function lockFn(t)
	return gate(t, 0, 0.32, 0.005, 0.12) * tone(t, 2800) * 0.7
end
local function swapFn(t)
	return gate(t, 0, 0.12, 0.004, 0.05) * tone(t, 2800) * 0.6
end

local function buildWav(dur, fn)
	local SR = 22050
	local N = math.floor(SR * dur)
	local bytes = table.create(N)
	for i = 0, N - 1 do
		local v = math.clamp(fn(i / SR), -1, 1)
		local s = math.floor(v * 32767)
		if s < 0 then s = s + 65536 end
		bytes[i + 1] = string.char(s % 256, math.floor(s / 256))
	end
	local function le(n, size)
		local out = {}
		for k = 1, size do out[k] = string.char(n % 256); n = math.floor(n / 256) end
		return table.concat(out)
	end
	local dataLen = N * 2
	return "RIFF" .. le(36 + dataLen, 4) .. "WAVE" .. "fmt " .. le(16, 4) .. le(1, 2) .. le(1, 2)
		.. le(SR, 4) .. le(SR * 2, 4) .. le(2, 2) .. le(16, 2) .. "data" .. le(dataLen, 4)
		.. table.concat(bytes)
end

local function makeSound(name, file, dur, fn, volume)
	pcall(function()
		local s = Instance.new("Sound")
		s.Name = name
		s.Volume = volume
		s.Parent = SoundService
		lockSounds[name] = s
		local custom = tostring(Config.SoundId or ""):gsub("%D", "")
		if custom ~= "" and name == "lock" then
			s.SoundId = "rbxassetid://" .. custom
		elseif writefile and getcustomasset then
			if makefolder and isfolder and not isfolder(ConfigFolder) then makefolder(ConfigFolder) end
			local path = ConfigFolder .. "/" .. file
			if not (isfile and isfile(path)) then writefile(path, buildWav(dur, fn)) end
			s.SoundId = getcustomasset(path)
		end
	end)
end

makeSound("lock", "lock_v3.wav", 0.32, lockFn, 0.7)
makeSound("swap", "swap_v3.wav", 0.12, swapFn, 0.6)

local function playLockSound(kind)
	if not Config.SoundEnabled then return end
	local s = lockSounds[kind or "lock"]
	if not s or s.SoundId == "" then return end
	pcall(function()
		s.TimePosition = 0
		s:Play()
	end)
end

local function setEnabled(state)
	if state then
		local c = getCandidates()
		target = c[1] and c[1].plr or nil
		enabled = target ~= nil
		if not enabled then notify("Lock-On", "Nenhum alvo no alcance", 2) else playLockSound() end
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
			playLockSound("swap")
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
	Size = UDim2.fromOffset(270, 330), ZIndex = 5000,
}, { corner(12), create("UIStroke", {Color = ACCENT, Thickness = 1.5, Transparency = 0.5}) })

create("TextLabel", {
	Parent = panel, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34),
	Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1),
	Text = "LOCK-ON  /  CONFIG", ZIndex = 5001, Active = true,
})

local closeBtn = create("TextButton", {
	Parent = panel, BackgroundTransparency = 1, Position = UDim2.new(1, -34, 0, 4), Size = UDim2.fromOffset(28, 28),
	Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = Color3.new(1, 1, 1), Text = "×", ZIndex = 5001,
})

-- O painel pode ser reposicionado arrastando a barra superior (toque ou mouse).
do
	local dragging, dragStart, panelStart
	local function move(input)
		local delta = input.Position - dragStart
		panel.Position = UDim2.new(panelStart.X.Scale, panelStart.X.Offset + delta.X, panelStart.Y.Scale, panelStart.Y.Offset + delta.Y)
	end
	local function beginDrag(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			dragStart, panelStart = input.Position, panel.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end
	panel:FindFirstChildWhichIsA("TextLabel").InputBegan:Connect(beginDrag)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then move(input) end
	end)
end

local function makeOptionList()
	return create("ScrollingFrame", {
		Parent = panel, Visible = false, BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.new(0, 8, 0, 68), Size = UDim2.new(1, -16, 1, -76),
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3, ZIndex = 5001,
	}, { create("UIListLayout", {Padding = UDim.new(0, 4)}) })
end

local exploitList = makeOptionList()
local themesList = makeOptionList()
local hudList = makeOptionList()
local musicList = makeOptionList()
local list = exploitList
local exploitTab, themesTab, hudTab, musicTab

local function showCategory(category)
	local isExploit = category == "Exploit"
	local isThemes = category == "Temas"
	local isHud = category == "Hud"
	local isMusic = category == "Músicas"
	exploitList.Visible = isExploit
	themesList.Visible = isThemes
	hudList.Visible = isHud
	musicList.Visible = isMusic
	list = isExploit and exploitList or (isThemes and themesList or (isHud and hudList or musicList))
	for tab, active in pairs({[exploitTab] = isExploit, [themesTab] = isThemes, [hudTab] = isHud, [musicTab] = isMusic}) do
		tab.BackgroundColor3 = active and ACCENT or OFF
		tab.TextColor3 = active and ONTEXT or Color3.new(1, 1, 1)
	end
end

local function makeCategoryTab(label, xScale, xOffset, widthScale, widthOffset)
	return create("TextButton", {
		Parent = panel, Position = UDim2.new(xScale, xOffset, 0, 36),
		Size = UDim2.new(widthScale, widthOffset, 0, 25),
		BackgroundColor3 = OFF, Font = Enum.Font.GothamBold, TextSize = 9,
		TextColor3 = Color3.new(1, 1, 1), Text = label, ZIndex = 5002,
	}, {corner(7)})
end

exploitTab = makeCategoryTab("Exploit", 0, 8, 1/4, -8)
themesTab = makeCategoryTab("Temas", 1/4, 2, 1/4, -7)
hudTab = makeCategoryTab("Hud", 1/2, -1, 1/4, -7)
musicTab = makeCategoryTab("Músicas", 3/4, -3, 1/4, -8)
exploitTab.Activated:Connect(function() showCategory("Exploit") end)
themesTab.Activated:Connect(function() showCategory("Temas") end)
hudTab.Activated:Connect(function() showCategory("Hud") end)
musicTab.Activated:Connect(function() showCategory("Músicas") end)
showCategory("Exploit")

local function row(name, desc)
	local f = create("Frame", {Parent = list, BackgroundColor3 = ITEM, Size = UDim2.new(1, -4, 0, 40), ZIndex = 5002}, {corner(8)})
	create("TextLabel", {
		Parent = f, BackgroundTransparency = 1, Position = UDim2.new(0, 9, 0, 3), Size = UDim2.new(1, -108, 0, 16),
		Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left, Text = name, ZIndex = 5003,
	})
	create("TextLabel", {
		Parent = f, BackgroundTransparency = 1, Position = UDim2.new(0, 9, 0, 20), Size = UDim2.new(1, -108, 0, 14),
		Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = Color3.fromRGB(160, 160, 160),
		TextXAlignment = Enum.TextXAlignment.Left, Text = desc, ZIndex = 5003,
	})
	return f
end

local function addToggle(name, desc, key, onChange)
	local f = row(name, desc)
	local b = create("TextButton", {
		Parent = f, Position = UDim2.new(1, -66, 0.5, -12), Size = UDim2.fromOffset(56, 24),
		Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = ONTEXT, ZIndex = 5003,
	}, {corner(6)})
	local function paint()
		b.Text = Config[key] and "ON" or "OFF"
		b.BackgroundColor3 = Config[key] and ACCENT or OFF
		b.TextColor3 = Config[key] and ONTEXT or Color3.new(1, 1, 1)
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
			TextColor3 = ONTEXT, Text = text, ZIndex = 5003,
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
		TextColor3 = ONTEXT, Text = label, ZIndex = 5003,
	}, {corner(6)})
	b.Activated:Connect(fn)
end

local function addCycle(name, desc, key, options, onChange, labels)
	local f = row(name, desc)
	local b = create("TextButton", {
		Parent = f, Position = UDim2.new(1, -106, 0.5, -12), Size = UDim2.fromOffset(96, 24),
		BackgroundColor3 = ACCENT, Font = Enum.Font.GothamBold, TextSize = 10,
		TextColor3 = ONTEXT, ZIndex = 5003,
	}, {corner(6)})
	local function paint() b.Text = (labels and labels[Config[key]]) or (Config[key] == "Head" and "Head" or "Torso") end
	paint()
	b.Activated:Connect(function()
		local i = table.find(options, Config[key]) or 1
		Config[key] = options[(i % #options) + 1]
		paint(); saveConfig()
		if onChange then onChange() end
	end)
	return paint
end

list = themesList
addToggle("Ícone no alvo", "Marcador no inimigo travado", "TargetIcon", refreshUI)
addCycle("Skin do ícone", "Visual do marcador no alvo", "IconSkin", SKIN_ORDER, buildSkin, SKIN_LABELS)
addToggle("Girar ícone", "Animação de giro do marcador", "IconSpin", function() updateIconSpin(iconAngle()) end)
addToggle("Destacar alvo", "Contorno no alvo travado", "Highlight", refreshUI)
themeCyclePaint = addCycle("Tema", "Cor e estilo do menu", "Theme", THEME_ORDER, applyTheme, THEME_LABELS)

do
	local f = row("Cor (HEX)", "Ex.: #FF0055 cria um tema próprio")
	hexBox = create("TextBox", {
		Parent = f, Position = UDim2.new(1, -96, 0.5, -12), Size = UDim2.fromOffset(86, 24),
		BackgroundColor3 = OFF, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.new(1, 1, 1),
		PlaceholderText = "#RRGGBB", PlaceholderColor3 = Color3.fromRGB(140, 140, 140),
		ClearTextOnFocus = false, Text = toHex(ACCENT), ZIndex = 5003,
	}, {corner(6)})
	hexBox.FocusLost:Connect(function()
		local s = hexBox.Text:gsub("[^%x]", "")
		if #s == 6 then
			Config.CustomR = tonumber(s:sub(1, 2), 16)
			Config.CustomG = tonumber(s:sub(3, 4), 16)
			Config.CustomB = tonumber(s:sub(5, 6), 16)
			Config.Theme = "Custom"
			themeCyclePaint()
			saveConfig()
			applyTheme()
		else
			hexBox.Text = toHex(ACCENT)
			notify("Tema", "HEX inválido. Use 6 dígitos, ex.: #FF0055", 3)
		end
	end)
end

list = exploitList
addToggle("Team Check", "Ignorar jogadores do seu time", "TeamCheck")
addToggle("Wall Check", "Ignorar alvos atrás de paredes", "WallCheck")
addCycle("Tipo de lock", "Câmera trava / Personagem vira", "LockMode", {"Camera", "Body"}, restoreRotate, {Camera = "Câmera", Body = "Personagem"})
addCycle("Parte do alvo", "Toque para alternar", "TargetPart", {"HumanoidRootPart", "Head"})
addStepper("Suavidade", "Menor = mais suave", "Smooth", 0.05, 0.05, 1, "%.2f")
addStepper("Distância", "Alcance máximo (studs)", "MaxDist", 20, 20, 500, "%d")
list = hudList
addToggle("Notificações", "Mostrar alertas na tela", "NotifyEnabled")
addToggle("Abertura", "Animação ao executar o script", "IntroEnabled")
addToggle("Som de mira", "Apito de jato ao travar", "SoundEnabled")
addToggle("Black Flash (Yuji)", "Impacto preto/vermelho, raios e flash ao atacar", "PunchEffects")
addStepper("Tamanho dos botões", "Aumenta ou diminui LOCK/TROCAR", "BtnSize", 4, 48, 140, "%d", applyButtonStyle)
addStepper("Transparência", "0 = sólido, 0.9 = quase invisível", "BtnTransp", 0.05, 0, 0.9, "%.2f", applyButtonStyle)
addStepper("Tamanho do ícone do alvo", "Ajusta o marcador sobre o alvo", "IconSize", 8, 40, 180, "%d", applyTargetIconStyle)

-- Painel de músicas para IDs escolhidos no catálogo oficial Exciting.
do
	create("TextLabel", {
		Parent = musicList, BackgroundTransparency = 1, Size = UDim2.new(1, -4, 0, 48),
		Font = Enum.Font.Gotham, TextSize = 10, TextWrapped = true,
		TextColor3 = Color3.fromRGB(190, 190, 190), TextXAlignment = Enum.TextXAlignment.Left,
		Text = "CATÁLOGO EXCITING\nCole o ID do áudio escolhido na loja Roblox.", ZIndex = 5003,
	})
	local idBox = create("TextBox", {
		Parent = musicList, Size = UDim2.new(1, -4, 0, 30), BackgroundColor3 = OFF,
		Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.new(1, 1, 1),
		PlaceholderText = "ID do áudio Roblox", PlaceholderColor3 = Color3.fromRGB(150, 150, 150),
		ClearTextOnFocus = false, Text = tostring(Config.MusicId or ""), ZIndex = 5003,
	}, {corner(7)})
	local musicSound
	local function musicButton(label, callback)
		local b = create("TextButton", {
			Parent = musicList, Size = UDim2.new(1, -4, 0, 30), BackgroundColor3 = ACCENT,
			Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = ONTEXT,
			Text = label, ZIndex = 5003,
		}, {corner(7)})
		b.Activated:Connect(callback)
	end
	musicButton("SALVAR ID", function()
		local id = idBox.Text:gsub("%D", "")
		if id == "" then notify("Músicas", "Cole um ID numérico de áudio.", 3); return end
		Config.MusicId = id; idBox.Text = id; saveConfig()
		notify("Músicas", "ID salvo! Toque em TOCAR MÚSICA.", 3)
	end)
	musicButton("TOCAR MÚSICA", function()
		local id = (idBox.Text ~= "" and idBox.Text or tostring(Config.MusicId or "")):gsub("%D", "")
		if id == "" then notify("Músicas", "Primeiro cole um ID do catálogo.", 3); return end
		Config.MusicId = id; saveConfig()
		if musicSound then pcall(function() musicSound:Stop(); musicSound:Destroy() end) end
		musicSound = Instance.new("Sound")
		musicSound.Name = "LockOnSelectedMusic"
		musicSound.SoundId = "rbxassetid://" .. id
		musicSound.Volume = 0.6; musicSound.Looped = true; musicSound.Parent = SoundService
		musicSound:Play()
		task.delay(2, function()
			if musicSound and musicSound.SoundId == "rbxassetid://" .. id and not musicSound.IsPlaying then
				notify("Músicas", "Áudio indisponível ou sem permissão neste jogo.", 4)
			end
		end)
	end)
	musicButton("PARAR MÚSICA", function()
		if musicSound then musicSound:Stop(); musicSound:Destroy(); musicSound = nil end
	end)
	musicButton("COPIAR LINK DO CATÁLOGO EXCITING", function()
		local url = "https://create.roblox.com/store/audio/vibes/exciting"
		local copied = pcall(function() if setclipboard then setclipboard(url) else error("clipboard indisponível") end end)
		if copied then notify("Catálogo", "Link copiado. Abra no navegador.", 3)
		else notify("Catálogo", "Acesse: create.roblox.com/store/audio/vibes/exciting", 4) end
	end)
end
addStepper("Transparência do ícone", "0 = sólido, 0.9 = quase invisível", "IconTransp", 0.05, 0, 0.9, "%.2f", applyTargetIconStyle)

-- Efeitos visuais locais ao usar uma ferramenta de ataque (Tool.Activated).
local Debris = game:GetService("Debris")
local boundPunchTools = setmetatable({}, {__mode = "k"})
local function punchImpactEffect()
	if not Config.PunchEffects then return end
	local character = player.Character
	if not character then return end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
		or character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
		or character:FindFirstChild("HumanoidRootPart")
	if not hand then return end

	-- Toca o som enviado pelo usuário junto do impacto visual.
	local blackFlashSoundId = tostring(Config.BlackFlashSoundId or ""):gsub("%D", "")
	if blackFlashSoundId ~= "" then
		local impactSound = Instance.new("Sound")
		impactSound.Name = "LockOnBlackFlashImpactSound"
		impactSound.SoundId = "rbxassetid://" .. blackFlashSoundId
		impactSound.Volume = 1
		impactSound.PlaybackSpeed = 1
		impactSound.Parent = SoundService
		impactSound:Play()
		Debris:AddItem(impactSound, 8)
	end

	-- Black Flash style: black impact core, crimson energy ring, jagged lightning,
	-- and a brief screen flash. Visual-only; does not change damage or hit detection.
	local origin = hand.Position + hand.CFrame.LookVector * 1.15
	local black = Color3.fromRGB(8, 4, 12)
	local crimson = Color3.fromRGB(255, 24, 42)
	local whiteRed = Color3.fromRGB(255, 125, 145)

	local core = Instance.new("Part")
	core.Name = "LockOnBlackFlashCore"
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon
	core.Color = black
	core.Transparency = 0.08
	core.Size = Vector3.new(0.55, 0.55, 0.55)
	core.CFrame = CFrame.new(origin)
	core.Anchored = true
	core.CanCollide = false
	core.CanTouch = false
	core.CanQuery = false
	core.CastShadow = false
	core.Parent = workspace
	TweenService:Create(core, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(2.8, 2.8, 2.8), Transparency = 1,
	}):Play()
	Debris:AddItem(core, 0.24)

	local ring = Instance.new("Part")
	ring.Name = "LockOnBlackFlashRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = crimson
	ring.Transparency = 0.12
	ring.Size = Vector3.new(0.12, 1.1, 1.1)
	ring.CFrame = CFrame.new(origin) * CFrame.Angles(0, 0, math.rad(90))
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.08, 5.2, 5.2), Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.25)

	-- Quick irregular black/red lightning slashes around the fist.
	for i = 1, 6 do
		local angle = (math.pi * 2 / 6) * i + math.random() * 0.45
		local direction = Vector3.new(math.cos(angle), (math.random() - 0.5) * 1.4, math.sin(angle)).Unit
		local length = math.random(18, 34) / 10
		local mid = origin + direction * (length * 0.52) + Vector3.new(0, math.random(-10, 10) / 10, 0)
		local finish = origin + direction * length
		local points = {origin, mid, finish}
		for segment = 1, 2 do
			local a, b = points[segment], points[segment + 1]
			local delta = b - a
			local bolt = Instance.new("Part")
			bolt.Name = "LockOnBlackFlashLightning"
			bolt.Material = Enum.Material.Neon
			bolt.Color = (i % 2 == 0) and black or crimson
			bolt.Transparency = 0.05
			bolt.Size = Vector3.new(segment == 1 and 0.16 or 0.1, segment == 1 and 0.16 or 0.1, delta.Magnitude)
			bolt.CFrame = CFrame.lookAt((a + b) / 2, b)
			bolt.Anchored = true
			bolt.CanCollide = false
			bolt.CanTouch = false
			bolt.CanQuery = false
			bolt.CastShadow = false
			bolt.Parent = workspace
			TweenService:Create(bolt, TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = 1, Size = Vector3.new(0.01, 0.01, delta.Magnitude),
			}):Play()
			Debris:AddItem(bolt, 0.17)
		end
	end

	local attachment = Instance.new("Attachment")
	attachment.Parent = core
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particles.Color = ColorSequence.new(whiteRed, crimson)
	particles.LightEmission = 1
	particles.Lifetime = NumberRange.new(0.12, 0.28)
	particles.Speed = NumberRange.new(9, 17)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Rate = 0
	particles.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(1, 0)})
	particles.Parent = attachment
	particles:Emit(22)

	-- Local, very short red-black flash; no camera or combat changes.
	local flashGui = Instance.new("ScreenGui")
	flashGui.Name = "LockOnBlackFlashScreen"
	flashGui.IgnoreGuiInset = true
	flashGui.ResetOnSpawn = false
	flashGui.DisplayOrder = 9998
	flashGui.Parent = player:WaitForChild("PlayerGui")
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = crimson
	flash.BackgroundTransparency = 0.78
	flash.BorderSizePixel = 0
	flash.Parent = flashGui
	TweenService:Create(flash, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()
	Debris:AddItem(flashGui, 0.2)
end

local function bindPunchTool(tool)
	if not tool:IsA("Tool") or boundPunchTools[tool] then return end
	boundPunchTools[tool] = true
	tool.Activated:Connect(punchImpactEffect)
end
local function bindCharacterTools(character)
	for _, item in ipairs(character:GetChildren()) do bindPunchTool(item) end
	character.ChildAdded:Connect(bindPunchTool)
end
if player.Character then bindCharacterTools(player.Character) end
player.CharacterAdded:Connect(bindCharacterTools)
local backpack = player:WaitForChild("Backpack")
for _, item in ipairs(backpack:GetChildren()) do bindPunchTool(item) end
backpack.ChildAdded:Connect(bindPunchTool)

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
	updateIconSpin(iconAngle())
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

-- Abertura ao executar o script
local function playIntro()
	if not Config.IntroEnabled then return end

	-- Abertura do olho em sprite sheet: 23 quadros, 256x227 cada, 4 colunas x 6 linhas.
	-- Envie eye_opening_sprite_sheet.png como imagem ao Roblox e coloque o ID em IntroSpriteId.
	if Config.IntroSpriteId and tostring(Config.IntroSpriteId) ~= "" then
		task.spawn(function()
			local holder
			pcall(function()
				holder = create("Frame", {
					Name = "LockOnEyeIntro", Parent = gui,
					BackgroundColor3 = Color3.fromRGB(3, 0, 5), BackgroundTransparency = 0,
					BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 9000,
				})
				local imageId = tostring(Config.IntroSpriteId)
				if not string.find(imageId, "rbxassetid://", 1, true) then
					imageId = "rbxassetid://" .. imageId
				end
				local eye = create("ImageLabel", {
					Name = "EyeSprite", Parent = holder, BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(1, 1), Image = imageId, ScaleType = Enum.ScaleType.Fit,
					ImageRectSize = Vector2.new(256, 227), ImageRectOffset = Vector2.new(0, 0), ZIndex = 9001,
				})
				-- Anima a abertura em aproximadamente 24 FPS.
				for frame = 0, 22 do
					if not holder or not holder.Parent then return end
					eye.ImageRectOffset = Vector2.new((frame % 4) * 256, math.floor(frame / 4) * 227)
					task.wait(1 / 24)
				end
				-- Mantém o olho aberto na tela até completar 12 segundos.
				task.wait(math.max(0, 12 - (23 / 24)))
				if holder and holder.Parent then holder:Destroy() end
			end)
		end)
		return
	end

	-- Abertura cinematográfica feita inteiramente com UI (não precisa de vídeo/Robux).
	task.spawn(function()
		pcall(function()
			local introStartedAt = os.clock()
			local holder = create("Frame", {
				Name = "LockOnCinematicIntro", Parent = gui,
				BackgroundColor3 = Color3.fromRGB(3, 6, 12), BackgroundTransparency = 1,
				BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 9000,
			})
			local function tw(obj, time, props, style, direction)
				local tween = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
				tween:Play()
				return tween
			end
			local dim = create("Frame", {
				Parent = holder, BackgroundColor3 = Color3.fromRGB(3, 6, 12), BackgroundTransparency = 1,
				BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 9000,
			})
			local glow = create("Frame", {
				Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(12, 12), BackgroundColor3 = ACCENT, BackgroundTransparency = 0.82,
				BorderSizePixel = 0, ZIndex = 9001,
			}, {create("UICorner", {CornerRadius = UDim.new(1, 0)})})
			local rings = {}
			for index = 1, 3 do
				local stroke = create("UIStroke", {Color = ACCENT, Thickness = index == 1 and 2 or 1, Transparency = index * 0.18})
				local ring = create("Frame", {
					Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 9002,
				}, {create("UICorner", {CornerRadius = UDim.new(1, 0)}), stroke})
				table.insert(rings, {frame = ring, stroke = stroke})
			end
			local topLine = create("Frame", {
				Parent = holder, Position = UDim2.new(0, 0, 0.22, 0), Size = UDim2.new(0, 0, 0, 2),
				BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = 9003,
			})
			local bottomLine = create("Frame", {
				Parent = holder, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 0.78, 0),
				Size = UDim2.new(0, 0, 0, 2), BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = 9003,
			})
			local title = create("TextLabel", {
				Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
				Size = UDim2.new(0.9, 0, 0, 64), BackgroundTransparency = 1, Text = "LOCK-ON",
				Font = Enum.Font.GothamBlack, TextSize = 42, TextColor3 = Color3.new(1, 1, 1),
				TextTransparency = 1, MaxVisibleGraphemes = 0, ZIndex = 9005,
			})
			local subtitle = create("TextLabel", {
				Parent = holder, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.54, 0),
				Size = UDim2.new(0.9, 0, 0, 24), BackgroundTransparency = 1,
				Text = "MOBILE  •  TARGET SYSTEM", Font = Enum.Font.GothamBold, TextSize = 12,
				TextColor3 = ACCENT, TextTransparency = 1, ZIndex = 9005,
			})
			local status = create("TextLabel", {
				Parent = holder, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.72, 0),
				Size = UDim2.new(0.8, 0, 0, 18), BackgroundTransparency = 1,
				Text = "INITIALIZING...", Font = Enum.Font.Code, TextSize = 11,
				TextColor3 = Color3.fromRGB(180, 190, 205), TextTransparency = 1, ZIndex = 9005,
			})

			tw(dim, 0.7, {BackgroundTransparency = 0.05})
			tw(glow, 1.2, {Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 0.94})
			for i, data in ipairs(rings) do
				tw(data.frame, 1.1 + i * 0.18, {Size = UDim2.fromOffset(170 + i * 65, 170 + i * 65)}, Enum.EasingStyle.Back)
			end
			tw(topLine, 0.8, {Size = UDim2.new(1, 0, 0, 2)})
			tw(bottomLine, 0.8, {Size = UDim2.new(1, 0, 0, 2)})
			task.wait(0.8)
			tw(title, 0.5, {TextTransparency = 0})
			for i = 1, #title.Text do
				title.MaxVisibleGraphemes = i
				task.wait(0.055)
			end
			tw(subtitle, 0.55, {TextTransparency = 0})
			tw(status, 0.55, {TextTransparency = 0})
			task.wait(0.8)
			status.Text = "LOCK SYSTEM ONLINE"
			-- Mantém a tela em movimento com pulsos de radar por alguns segundos.
			for pulse = 1, 5 do
				if not holder.Parent then return end
				local ringData = rings[((pulse - 1) % #rings) + 1]
				ringData.frame.Size = UDim2.fromOffset(110, 110)
				ringData.stroke.Transparency = 0.12
				tw(ringData.frame, 0.85, {Size = UDim2.fromOffset(470, 470)})
				tw(ringData.stroke, 0.85, {Transparency = 1})
				tw(glow, 0.4, {BackgroundTransparency = 0.72})
				task.wait(0.42)
				tw(glow, 0.4, {BackgroundTransparency = 0.94})
				if pulse == 2 then status.Text = "SCANNING TARGETS..." end
				if pulse == 4 then status.Text = "READY" end
				task.wait(0.58)
			end
			-- Segura a abertura até completar 12 segundos desde a ativação.
			task.wait(math.max(0, 12 - (os.clock() - introStartedAt) - 0.95))
			-- Fecha com um flash e libera o menu ao completar 12 segundos.
			tw(dim, 0.45, {BackgroundTransparency = 1})
			tw(title, 0.35, {TextTransparency = 1, TextSize = 48})
			tw(subtitle, 0.3, {TextTransparency = 1})
			tw(status, 0.3, {TextTransparency = 1})
			tw(topLine, 0.35, {BackgroundTransparency = 1})
			tw(bottomLine, 0.35, {BackgroundTransparency = 1})
			for _, data in ipairs(rings) do tw(data.stroke, 0.35, {Transparency = 1}) end
			task.wait(0.5)
			if holder and holder.Parent then holder:Destroy() end
		end)
	end)
end

playIntro()
task.delay(Config.IntroEnabled and 12 or 0, function()
	notify("Lock-On", "✅ Carregado! Toque em LOCK para travar", 4)
end)
