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
	IntroSoundId = "124218987855701", -- áudio da abertura (deixe vazio para sem áudio)
	SharinganImageId = "",            -- opcional: ID de imagem sua (vazio = usa o sharingan embutido)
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

local function b64decode(data)
	local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local lookup = {}
	for i = 1, #chars do lookup[chars:byte(i)] = i - 1 end
	local out, n, val, bits = {}, 0, 0, 0
	for i = 1, #data do
		local v = lookup[data:byte(i)]
		if v then
			val = val * 64 + v
			bits = bits + 6
			if bits >= 8 then
				bits = bits - 8
				local byte = math.floor(val / 2 ^ bits) % 256
				n = n + 1
				out[n] = string.char(byte)
				val = val % (2 ^ bits)
			end
		end
	end
	return table.concat(out)
end

local function embeddedImage(b64, fileName)
	local ok, result = pcall(function()
		if not (writefile and getcustomasset) then return nil end
		if makefolder and isfolder and not isfolder(ConfigFolder) then makefolder(ConfigFolder) end
		local path = ConfigFolder .. "/" .. fileName
		if not (isfile and isfile(path)) then writefile(path, b64decode(b64)) end
		return getcustomasset(path)
	end)
	return ok and result or nil
end

-- Imagem do botão LOCK (PNG embutido): sharingan
local LOCK_SHARINGAN_B64 = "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"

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

local lockBtn = makeCircle("", 84, UDim2.new(1, -110, 0.5, -90))
-- Estilo do botão LOCK: círculo translúcido com borda clara (centro livre para imagens)
do
	lockBtn.BackgroundColor3 = Color3.fromRGB(130, 140, 150)
	local st = lockBtn:FindFirstChildOfClass("UIStroke")
	st.Color = Color3.new(1, 1, 1)
	st.Thickness = 3
	local icon = create("Frame", {
		Name = "Icon", Parent = lockBtn, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.7),
		BackgroundTransparency = 1,
	})
	create("ImageLabel", {
		Name = "Sharingan", Parent = icon, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
		Image = embeddedImage(LOCK_SHARINGAN_B64, "lock_sharingan_v2.png") or "",
	})
	icon.Size = UDim2.fromScale(0.86, 0.86)
	-- gira só quando o Lock-on está ligado (o atributo "Spinning" é mudado no refreshUI)
	RunService.Heartbeat:Connect(function(dt)
		if lockBtn:GetAttribute("Spinning") then
			local img = icon:FindFirstChild("Sharingan")
			if img then img.Rotation = (img.Rotation + dt * 220) % 360 end
		end
	end)
end
local swapBtn = makeCircle("TROCAR", 64, UDim2.new(1, -100, 0.5, 15))
swapBtn.TextSize = 12

local swapFollow = {obj = swapBtn, dx = 10, dy = 105}

local function applyButtonStyle()
	local size = Config.BtnSize
	local swapSize = math.floor(size * 0.76)
	lockBtn.Size = UDim2.fromOffset(size, size)
	swapBtn.Size = UDim2.fromOffset(swapSize, swapSize)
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
	-- botão LOCK (estilo translúcido com setas)
	lockBtn.BackgroundTransparency = math.clamp(0.45 + t * 0.4, 0, 1)
	local lst = lockBtn:FindFirstChildOfClass("UIStroke")
	if lst then
		lst.Thickness = math.max(2, size * 0.035)
		lst.Transparency = math.clamp(0.1 + t * 0.6, 0, 1)
	end
	local icon = lockBtn:FindFirstChild("Icon")
	if icon then
		for _, a in ipairs(icon:GetChildren()) do
			if a:IsA("ImageLabel") then a.ImageTransparency = math.clamp(t * 0.6, 0, 1) end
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
    -- ligado: setas e borda na cor do tema / desligado: brancas
    local col = enabled and ACCENT or Color3.new(1, 1, 1)
    local lst = lockBtn:FindFirstChildOfClass("UIStroke")
    if lst then lst.Color = col end
    local icon = lockBtn:FindFirstChild("Icon")
    if icon then
        lockBtn:SetAttribute("Spinning", enabled)
    end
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
local list = exploitList
local exploitTab, themesTab, hudTab

local function showCategory(category)
	local isExploit = category == "Exploit"
	local isThemes = category == "Temas"
	exploitList.Visible = isExploit
	themesList.Visible = isThemes
	hudList.Visible = not isExploit and not isThemes
	list = isExploit and exploitList or (isThemes and themesList or hudList)
	exploitTab.BackgroundColor3 = isExploit and ACCENT or OFF
	themesTab.BackgroundColor3 = isThemes and ACCENT or OFF
	hudTab.BackgroundColor3 = (not isExploit and not isThemes) and ACCENT or OFF
	exploitTab.TextColor3 = isExploit and ONTEXT or Color3.new(1, 1, 1)
	themesTab.TextColor3 = isThemes and ONTEXT or Color3.new(1, 1, 1)
	hudTab.TextColor3 = (not isExploit and not isThemes) and ONTEXT or Color3.new(1, 1, 1)
end

local function makeCategoryTab(label, xScale, xOffset, widthScale, widthOffset)
	return create("TextButton", {
		Parent = panel, Position = UDim2.new(xScale, xOffset, 0, 36),
		Size = UDim2.new(widthScale, widthOffset, 0, 25),
		BackgroundColor3 = OFF, Font = Enum.Font.GothamBold, TextSize = 10,
		TextColor3 = Color3.new(1, 1, 1), Text = label, ZIndex = 5002,
	}, {corner(7)})
end

exploitTab = makeCategoryTab("Exploit", 0, 8, 1/3, -7)
themesTab = makeCategoryTab("Temas", 1/3, 1, 1/3, -6)
hudTab = makeCategoryTab("Hud", 2/3, -1, 1/3, -7)
exploitTab.Activated:Connect(function() showCategory("Exploit") end)
themesTab.Activated:Connect(function() showCategory("Temas") end)
hudTab.Activated:Connect(function() showCategory("Hud") end)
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
addStepper("Tamanho dos botões", "Aumenta ou diminui LOCK/TROCAR", "BtnSize", 4, 48, 140, "%d", applyButtonStyle)
addStepper("Transparência", "0 = sólido, 0.9 = quase invisível", "BtnTransp", 0.05, 0, 0.9, "%.2f", applyButtonStyle)
addStepper("Tamanho do ícone do alvo", "Ajusta o marcador sobre o alvo", "IconSize", 8, 40, 180, "%d", applyTargetIconStyle)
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

-- Sharingan da abertura (PNG embutido em base64; só precisa de writefile + getcustomasset)
local SHARINGAN_B64 = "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"

local function getSharinganImage()
	local custom = tostring(Config.SharinganImageId or ""):gsub("%D", "")
	if custom ~= "" then return "rbxassetid://" .. custom end
	return embeddedImage(SHARINGAN_B64, "sharingan_v1.png")
end

-- Abertura ao executar o script
local function playIntro()
	if not Config.IntroEnabled then return end
	task.spawn(function()
		pcall(function()
			local holder = create("Frame", {
				Name = "Intro", Parent = gui, BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1), ZIndex = 9000,
			})
			local dim = create("Frame", {
				Parent = holder, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
				BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 9000,
			})
			local sharingan = create("ImageLabel", {
				Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -45),
				Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 9001,
				Image = getSharinganImage() or "", ImageTransparency = 0,
			})

			-- áudio da abertura
			local introSnd
			local sndId = tostring(Config.IntroSoundId or ""):gsub("%D", "")
			if sndId ~= "" then
				pcall(function()
					introSnd = Instance.new("Sound")
					introSnd.Name = "LockOnIntro"
					introSnd.SoundId = "rbxassetid://" .. sndId
					introSnd.Volume = 1
					introSnd.Parent = SoundService
					introSnd.Ended:Connect(function() introSnd:Destroy() end)
					introSnd:Play()
				end)
			end
			local title = create("TextLabel", {
				Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 65),
				Size = UDim2.fromOffset(320, 50), BackgroundTransparency = 1, Text = "LOCK-ON",
				Font = Enum.Font.GothamBlack, TextSize = 40, TextColor3 = Color3.new(1, 1, 1),
				MaxVisibleGraphemes = 0, ZIndex = 9002,
			})
			local line = create("Frame", {
				Parent = holder, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 95),
				Size = UDim2.fromOffset(0, 3), BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = 9002,
			}, { create("UICorner", {CornerRadius = UDim.new(1, 0)}) })
			local sub = create("TextLabel", {
				Parent = holder, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 105),
				Size = UDim2.fromOffset(320, 20), BackgroundTransparency = 1, Text = "Mobile  •  beta 2",
				Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = ACCENT, TextTransparency = 1, ZIndex = 9002,
			})

			local function tw(obj, time, props, style)
				local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
				t:Play()
				return t
			end

			tw(dim, 0.3, {BackgroundTransparency = 0.45})
			tw(sharingan, 0.6, {Size = UDim2.fromOffset(150, 150)}, Enum.EasingStyle.Back)
			-- gira durante toda a abertura
			TweenService:Create(sharingan, TweenInfo.new(2.0, Enum.EasingStyle.Linear), {Rotation = 720}):Play()
			task.wait(0.3)
			for i = 1, #title.Text do
				title.MaxVisibleGraphemes = i
				task.wait(0.04)
			end
			tw(line, 0.35, {Size = UDim2.fromOffset(230, 3)})
			task.wait(0.15)
			tw(sub, 0.3, {TextTransparency = 0})
			task.wait(0.73)

			-- saída: tudo some e o anel se expande
			tw(sharingan, 0.5, {Size = UDim2.fromOffset(260, 260), ImageTransparency = 1})
			tw(dim, 0.5, {BackgroundTransparency = 1})
			tw(title, 0.5, {TextTransparency = 1})
			tw(sub, 0.5, {TextTransparency = 1})
			tw(line, 0.5, {BackgroundTransparency = 1})
			task.wait(0.5)
			holder:Destroy()
		end)
	end)
end

playIntro()
task.delay(Config.IntroEnabled and 2.0 or 0, function()
	notify("Lock-On", "✅ Carregado! Toque em LOCK para travar", 4)
end)
