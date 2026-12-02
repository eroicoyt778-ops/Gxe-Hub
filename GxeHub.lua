--[[
================================================================================
    Gxe Hub v3.0 — Noir Monochrome Luxury Edition
================================================================================
    Plantilla UI arquitectónica monocromática (estilo Apple Pro / Linear / Vercel)
    construida 100% por código desde `ScreenGui` en `CoreGui` / `gethui()`.

    Novedades del rediseño v3.0:
    • Estética Noir Monochrome pura: negro obsidiana profundo, cristal carbón,
      bordes metálicos de 1px con brillo superior y alto contraste blanco/negro.
    • Barra superior profesional con emblema "G", breadcrumb de pestaña activa
      y buscador en tiempo real que filtra los controles de la página actual.
    • Barra lateral con secciones tipográficas y pestaña activa en píldora
      blanca luminosa de alto contraste + dock de perfil ejecutivo.
    • Tarjeta Bento de 3 métricas en vivo + Control Segmentado animado +
      Slider, Dropdown, Toggle, Input+Toggle, Botones y Toasts monocromáticos.
    • Cápsula flotante minimizada estilo Dynamic Island (arrastrable en PC/Móvil).
    • Auto-ajuste responsivo de escala para teléfonos móviles y PC.

    Estructura:
    1. Servicios de Roblox y contenedor seguro (`CoreGui` / `gethui`).
    2. Sistema de diseño monocromático (`Theme`).
    3. Gestor de limpieza (`Cleanup`) para cero fugas de memoria.
    4. Utilidades UI (`UI`: instancias, bordes, degradados, arrastre, escalado).
    5. Clases OOP `Tab` y `Window` (librería `GxeUI`).
    6. Zona de trabajo: donde construyes tus pestañas y funciones.
================================================================================
]]

-- ============================================================================
-- 1. SERVICIOS DE ROBLOX Y CONTENEDOR (CoreGui / gethui)
-- ============================================================================
local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- Espera breve por LocalPlayer si se inyecta al entrar al servidor
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	local t0 = os.clock()
	while not LocalPlayer and (os.clock() - t0) < 3 do
		task.wait(0.1)
		LocalPlayer = Players.LocalPlayer
	end
end
local hasRealPlayer = (LocalPlayer ~= nil)
if not LocalPlayer then
	LocalPlayer = { Name = "Player", DisplayName = "Guest", UserId = 1 }
end

-- Selecciona el contenedor con permisos reales: gethui() -> CoreGui -> PlayerGui
local function getUiContainer()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end

	local okCore, coreGui = pcall(function()
		local cg = game:GetService("CoreGui")
		local probe = Instance.new("Folder")
		probe.Name = "_GxeProbe"
		probe.Parent = cg
		local _ = cg:GetChildren()
		probe:Destroy()
		return cg
	end)
	if okCore and coreGui then return coreGui end

	if hasRealPlayer then
		local okPg, pg = pcall(function() return LocalPlayer:WaitForChild("PlayerGui", 5) end)
		if okPg and pg then return pg end
	end
	return nil
end

local UI_CONTAINER = getUiContainer()

-- ============================================================================
-- 2. SISTEMA DE DISEÑO NOIR MONOCHROME (Colores, Medidas y Curvas de Movimiento)
-- ============================================================================
local Config = {
	GuiName      = "GxeHub_Noir_V3",
	Title        = "GXE HUB",
	Version      = "3.0",
	LogoAssetId  = "rbxassetid://136246175223185",
	ToggleKey    = Enum.KeyCode.RightControl,

	WindowWidth  = 600,
	WindowHeight = 385,
	HeaderHeight = 48,
	RailWidth    = 166,

	-- Escala monocromática de precisión (6 niveles de profundidad)
	Colors = {
		Void          = Color3.fromRGB(6, 6, 8),       -- Fondo base obsidiana
		Canvas        = Color3.fromRGB(10, 10, 13),    -- Área derecha de contenido
		Rail          = Color3.fromRGB(8, 8, 11),      -- Panel lateral izquierdo
		Surface       = Color3.fromRGB(15, 15, 19),    -- Tarjetas y controles
		SurfaceRaised = Color3.fromRGB(22, 22, 28),    -- Hover y chips secundarios
		SurfaceBright = Color3.fromRGB(32, 32, 40),    -- Fondos activos sutiles
		Recessed      = Color3.fromRGB(9, 9, 12),      -- Cajas de texto hundidas

		Hairline      = Color3.fromRGB(34, 34, 42),    -- Bordes arquitectónicos 1px
		HairlineMid   = Color3.fromRGB(62, 63, 74),    -- Bordes destacados
		HairlineGlow  = Color3.fromRGB(165, 168, 180), -- Brillo metálico en hover

		PureWhite     = Color3.fromRGB(252, 252, 255), -- Acento principal luminoso
		Platinum      = Color3.fromRGB(205, 208, 218), -- Plata pulida
		PureBlack     = Color3.fromRGB(7, 7, 9),       -- Texto sobre píldoras blancas

		InkPrimary    = Color3.fromRGB(246, 247, 250), -- Títulos principales
		InkSecondary  = Color3.fromRGB(158, 161, 174), -- Descripciones y texto medio
		InkMuted      = Color3.fromRGB(102, 105, 118), -- Subtítulos y etiquetas
		InkDisabled   = Color3.fromRGB(64, 66, 78),    -- Elementos bloqueados

		TrackOff      = Color3.fromRGB(28, 28, 35),
		KnobOff       = Color3.fromRGB(110, 113, 126),
		Scroll        = Color3.fromRGB(64, 66, 78),
	},

	-- Curvas suaves tipo iOS / macOS (Quint + Quart + Back sutil)
	Tweens = {
		Fast    = TweenInfo.new(0.14, Enum.EasingStyle.Quad,  Enum.EasingDirection.Out),
		Hover   = TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		Smooth  = TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		Slide   = TweenInfo.new(0.36, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		Spring  = TweenInfo.new(0.42, Enum.EasingStyle.Back,  Enum.EasingDirection.Out),
		Close   = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
		Cascade = TweenInfo.new(0.44, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	},
}

local C  = Config.Colors
local TW = Config.Tweens

-- ============================================================================
-- 3. GESTOR DE LIMPIEZA (Desconecta eventos globales al cerrar el HUD)
-- ============================================================================
local function createCleanup()
	local self = { connections = {}, callbacks = {}, isCleaned = false }

	function self:Add(conn)
		if self.isCleaned then conn:Disconnect() return conn end
		table.insert(self.connections, conn)
		return conn
	end

	function self:OnClean(fn)
		if self.isCleaned then pcall(fn) return end
		table.insert(self.callbacks, fn)
	end

	function self:DestroyAll()
		if self.isCleaned then return end
		self.isCleaned = true
		for _, conn in ipairs(self.connections) do
			if conn.Connected then conn:Disconnect() end
		end
		self.connections = {}
		for _, fn in ipairs(self.callbacks) do pcall(fn) end
		self.callbacks = {}
	end

	return self
end

-- ============================================================================
-- 4. HELPERS VISUALES Y MOTOR DE MOVIMIENTO (UI)
-- ============================================================================
local UI = {}

-- Crea instancias configurando propiedades antes de montar en `.Parent`
function UI.New(className, props, parent)
	local obj = Instance.new(className)
	if props then
		for k, v in pairs(props) do
			pcall(function() obj[k] = v end)
		end
	end
	if parent then obj.Parent = parent end
	return obj
end

function UI.Corner(parent, r)
	local ud = (r == "pill") and UDim.new(1, 0) or UDim.new(0, r or 10)
	return UI.New("UICorner", { CornerRadius = ud }, parent)
end

function UI.Stroke(parent, color, thickness, transparency)
	return UI.New("UIStroke", {
		Color = color or C.Hairline,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
	}, parent)
end

function UI.Gradient(parent, c1, c2, rot, transSeq)
	local p = { Rotation = rot or 0 }
	if c1 and c2 then
		p.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c1),
			ColorSequenceKeypoint.new(1, c2),
		})
	end
	if transSeq then p.Transparency = transSeq end
	return UI.New("UIGradient", p, parent)
end

function UI.Tween(obj, info, goals)
	local ok, tw = pcall(function()
		local t = TweenService:Create(obj, info, goals)
		t:Play()
		return t
	end)
	return ok and tw or { Completed = { Wait = function() end } }
end

-- Micro-interacción táctil con UIScale (cero vibraciones en la lista)
function UI.Press(card, trigger, pressScale)
	local sc = UI.New("UIScale", { Scale = 1 }, card)
	local down = pressScale or 0.985
	trigger.MouseButton1Down:Connect(function() UI.Tween(sc, TW.Fast, { Scale = down }) end)
	trigger.MouseButton1Up:Connect(function() UI.Tween(sc, TW.Spring, { Scale = 1 }) end)
	trigger.MouseLeave:Connect(function() UI.Tween(sc, TW.Smooth, { Scale = 1 }) end)
end

-- Calcula la escala ideal para que la ventana luzca perfecta tanto en móvil como en PC
function UI.ComputeResponsiveScale()
	local ok, vp = pcall(function()
		local cam = workspace.CurrentCamera
		return cam and cam.ViewportSize or Vector2.new(1280, 720)
	end)
	if not ok or not vp or vp.X <= 0 or vp.Y <= 0 then return 1 end
	local sx = (vp.X - 28) / Config.WindowWidth
	local sy = (vp.Y - 28) / Config.WindowHeight
	return math.clamp(math.min(1, sx, sy), 0.65, 1)
end

function UI.FormatTime(sec)
	return string.format("%02d:%02d", math.floor(sec / 60), sec % 60)
end

-- Elimina copias previas del HUD al re-ejecutar
function UI.CleanOld(guiName, prefixes)
	if not UI_CONTAINER then return end
	local ok, list = pcall(function() return UI_CONTAINER:GetChildren() end)
	if not ok or type(list) ~= "table" then return end
	for _, ch in ipairs(list) do
		pcall(function()
			if ch:IsA("ScreenGui") and type(ch.Name) == "string" then
				local hit = (ch.Name == guiName)
				if not hit then
					for _, pre in ipairs(prefixes) do
						if string.find(ch.Name, pre, 1, true) then hit = true break end
					end
				end
				if hit then ch:Destroy() end
			end
		end)
	end
end

-- Arrastre fluido para Ratón (PC) y Táctil (Móvil)
function UI.MakeDraggable(target, handle, cleanup, onClick)
	local dragging, moved, touchObj = false, false, nil
	local startMouse, startPos = Vector3.new(0, 0, 0), target.Position

	cleanup:Add(handle.InputBegan:Connect(function(inp)
		local isM = inp.UserInputType == Enum.UserInputType.MouseButton1
		local isT = inp.UserInputType == Enum.UserInputType.Touch
		if isM or isT then
			dragging, moved = true, false
			touchObj = isT and inp or nil
			startMouse = inp.Position
			startPos = target.Position
		end
	end))

	cleanup:Add(UserInputService.InputChanged:Connect(function(inp)
		if not dragging then return end
		local valid = touchObj and (inp == touchObj) or (not touchObj and inp.UserInputType == Enum.UserInputType.MouseMovement)
		if not valid then return end
		local d = inp.Position - startMouse
		if d.Magnitude > 5 then moved = true end
		if moved then
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))

	cleanup:Add(UserInputService.InputEnded:Connect(function(inp)
		if not dragging then return end
		local valid = touchObj and (inp == touchObj) or (not touchObj and inp.UserInputType == Enum.UserInputType.MouseButton1)
		if not valid then return end
		dragging, touchObj = false, nil
		if not moved and onClick then onClick() end
	end))
end

-- ============================================================================
-- 5. LIBRERÍA GxeUI (Clases OOP: Tab y Window)
-- ============================================================================
local Tab = {}
Tab.__index = Tab

function Tab:_nextOrder()
	self._order = self._order + 1
	return self._order
end

-- Registra cada control para que la barra de búsqueda superior pueda filtrarlo
function Tab:_registerItem(frame, searchText)
	table.insert(self._items, { frame = frame, key = string.lower(searchText or "") })
end

-- [1] Tarjeta Bento Ejecutiva (Avatar + Perfil + 3 bloques de métricas en vivo)
function Tab:AddBentoBanner(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local stats = opts.Stats or {
		{ Label = "USUARIO", Value = "@" .. LocalPlayer.Name },
		{ Label = "ID",      Value = tostring(LocalPlayer.UserId) },
		{ Label = "ESTADO",  Value = "ACTIVO" },
	}

	local card = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, 128), BackgroundColor3 = C.PureWhite,
		BackgroundTransparency = 0, BorderSizePixel = 0, ClipsDescendants = true,
		LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(card, 12)
	UI.Gradient(card, Color3.fromRGB(20, 20, 26), Color3.fromRGB(12, 12, 16), 135)
	UI.Gradient(UI.Stroke(card, C.PureWhite, 1, 0.72), C.PureWhite, C.Hairline, 30)

	-- Brillo especular fino arriba de la tarjeta
	local shine = UI.New("Frame", { Size = UDim2.new(0.8, 0, 0, 1), Position = UDim2.new(0.1, 0, 0, 0), BackgroundColor3 = C.PureWhite, BorderSizePixel = 0, ZIndex = 3 }, card)
	UI.Gradient(shine, nil, nil, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) }))

	-- Fila superior: Avatar con aro platino + Nombre + Etiqueta monocromática
	local av = UI.New("ImageLabel", {
		Size = UDim2.new(0, 44, 0, 44), Position = UDim2.new(0, 14, 0, 14), BackgroundColor3 = C.Recessed,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150", ZIndex = 3,
	}, card)
	UI.Corner(av, "pill")
	UI.Gradient(UI.Stroke(av, C.PureWhite, 1.5, 0.25), C.PureWhite, C.HairlineMid, 45)

	UI.New("TextLabel", {
		Size = UDim2.new(1, -155, 0, 20), Position = UDim2.new(0, 68, 0, 16), BackgroundTransparency = 1,
		Text = opts.Title or LocalPlayer.DisplayName, TextColor3 = C.InkPrimary, Font = Enum.Font.GothamBold,
		TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, card)
	UI.New("TextLabel", {
		Size = UDim2.new(1, -155, 0, 14), Position = UDim2.new(0, 68, 0, 36), BackgroundTransparency = 1,
		Text = opts.Subtitle or ("@" .. LocalPlayer.Name .. "  •  Noir Edition"), TextColor3 = C.InkMuted,
		Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, card)

	local tag = UI.New("Frame", {
		Size = UDim2.new(0, 74, 0, 20), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 18),
		BackgroundColor3 = C.PureWhite, BorderSizePixel = 0, ZIndex = 3,
	}, card)
	UI.Corner(tag, "pill")
	UI.New("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = opts.Tag or "MEMBER",
		TextColor3 = C.PureBlack, Font = Enum.Font.GothamBold, TextSize = 9, ZIndex = 3,
	}, tag)

	-- Fila inferior: 3 mosaicos Bento de métricas
	local grid = UI.New("Frame", {
		Size = UDim2.new(1, -28, 0, 48), Position = UDim2.new(0, 14, 0, 68), BackgroundTransparency = 1, ZIndex = 3,
	}, card)
	UI.New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)

	local valueLabels = {}
	local count = math.max(#stats, 1)
	local cellScale = 1 / count
	local cellOffset = -math.floor(((count - 1) * 8) / count)

	for i, s in ipairs(stats) do
		local tile = UI.New("Frame", {
			Size = UDim2.new(cellScale, cellOffset, 1, 0), BackgroundColor3 = C.Recessed,
			BackgroundTransparency = 0.15, BorderSizePixel = 0, LayoutOrder = i, ZIndex = 3,
		}, grid)
		UI.Corner(tile, 8)
		UI.Stroke(tile, C.Hairline, 1, 0.25)

		UI.New("TextLabel", {
			Size = UDim2.new(1, -16, 0, 12), Position = UDim2.new(0, 8, 0, 8), BackgroundTransparency = 1,
			Text = string.upper(s.Label or "DATO"), TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold,
			TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, tile)

		valueLabels[i] = UI.New("TextLabel", {
			Size = UDim2.new(1, -16, 0, 18), Position = UDim2.new(0, 8, 0, 22), BackgroundTransparency = 1,
			Text = tostring(s.Value or "---"), TextColor3 = C.InkPrimary, Font = Enum.Font.GothamBold,
			TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, tile)
	end

	return {
		SetStat = function(_, idx, val)
			if valueLabels[idx] then valueLabels[idx].Text = tostring(val) end
		end,
	}
end

-- [2] Encabezado de sección editorial (micro-mayúsculas + línea sutil)
function Tab:AddSectionTitle(text)
	assert(self._page, "Pestaña bloqueada")
	local wrap = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = self:_nextOrder(), ZIndex = 2 }, self._page)
	UI.New("TextLabel", {
		Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 2, 0, 8), BackgroundTransparency = 1,
		Text = string.upper(text), TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold,
		TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, wrap)
end

-- [3] Línea divisoria arquitectónica de 1px
function Tab:AddSeparator()
	assert(self._page, "Pestaña bloqueada")
	local wrap = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 8), BackgroundTransparency = 1, LayoutOrder = self:_nextOrder(), ZIndex = 2 }, self._page)
	local line = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = C.PureWhite, BorderSizePixel = 0, ZIndex = 2 }, wrap)
	UI.Gradient(line, nil, nil, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.86), NumberSequenceKeypoint.new(1, 1) }))
end

-- [4] Etiqueta informativa limpia (actualizable con `:SetText`)
function Tab:AddLabel(text)
	assert(self._page, "Pestaña bloqueada")
	local card = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.Surface, BackgroundTransparency = 0.4,
		BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(card, 9)
	UI.Stroke(card, C.Hairline, 1, 0.45)
	local lbl = UI.New("TextLabel", {
		Size = UDim2.new(1, -24, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1,
		Text = text, TextColor3 = C.InkSecondary, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, card)
	self:_registerItem(card, text)
	return { SetText = function(_, t) lbl.Text = tostring(t) end }
end

-- [5] Botón de acción con chip derecho que invierte a blanco/negro al pasar el cursor
function Tab:AddButton(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local locked = opts.Locked == true
	local title, desc = opts.Title or "Acción", opts.Description or ""
	local hasDesc = desc ~= ""
	local h = hasDesc and 54 or 42

	local btn = UI.New("TextButton", {
		Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.Surface, BackgroundTransparency = 0.05,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(btn, 10)
	local st = UI.Stroke(btn, C.Hairline, 1, 0.15)

	UI.New("TextLabel", {
		Size = UDim2.new(0.70, 0, 0, 16), Position = UDim2.new(0, 14, 0, hasDesc and 10 or 13), BackgroundTransparency = 1,
		Text = locked and (title .. "  [BLOQUEADO]") or title, TextColor3 = locked and C.InkDisabled or C.InkPrimary,
		Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, btn)

	if hasDesc then
		UI.New("TextLabel", {
			Size = UDim2.new(0.72, 0, 0, 13), Position = UDim2.new(0, 14, 0, 29), BackgroundTransparency = 1,
			Text = desc, TextColor3 = C.InkMuted, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
		}, btn)
	end

	-- Chip cuadrado redondeado de acción a la derecha (se ilumina blanco puro en hover)
	local chip = UI.New("Frame", {
		Size = UDim2.new(0, opts.Badge and 54 or 24, 0, 24), AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0), BackgroundColor3 = C.SurfaceRaised, BorderSizePixel = 0, ZIndex = 2,
	}, btn)
	UI.Corner(chip, 7)
	UI.Stroke(chip, C.HairlineMid, 1, 0.45)

	local chipLbl = UI.New("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = opts.Badge or ">",
		TextColor3 = C.InkSecondary, Font = Enum.Font.GothamBold, TextSize = opts.Badge and 9 or 12, ZIndex = 2,
	}, chip)

	if not locked then
		UI.Press(btn, btn)
		btn.MouseEnter:Connect(function()
			UI.Tween(btn, TW.Hover, { BackgroundColor3 = C.SurfaceRaised })
			UI.Tween(st, TW.Hover, { Color = C.HairlineGlow, Transparency = 0.25 })
			UI.Tween(chip, TW.Hover, { BackgroundColor3 = C.PureWhite })
			UI.Tween(chipLbl, TW.Hover, { TextColor3 = C.PureBlack })
		end)
		btn.MouseLeave:Connect(function()
			UI.Tween(btn, TW.Hover, { BackgroundColor3 = C.Surface })
			UI.Tween(st, TW.Hover, { Color = C.Hairline, Transparency = 0.15 })
			UI.Tween(chip, TW.Hover, { BackgroundColor3 = C.SurfaceRaised })
			UI.Tween(chipLbl, TW.Hover, { TextColor3 = C.InkSecondary })
		end)
		btn.MouseButton1Click:Connect(function() if opts.Callback then task.spawn(opts.Callback) end end)
	end

	self:_registerItem(btn, title .. " " .. desc)
end

-- [6] Interruptor Monocromático de Alto Contraste (Blanco puro ON / Obsidiana OFF)
function Tab:AddToggle(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local locked, on = opts.Locked == true, opts.Default == true
	local title, desc = opts.Title or "Interruptor", opts.Description or ""
	local hasDesc = desc ~= ""
	local h = hasDesc and 54 or 42

	local row = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.Surface, BackgroundTransparency = 0.05,
		BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(row, 10)
	local st = UI.Stroke(row, on and C.HairlineMid or C.Hairline, 1, 0.15)

	local tLbl = UI.New("TextLabel", {
		Size = UDim2.new(0.72, 0, 0, 16), Position = UDim2.new(0, 14, 0, hasDesc and 10 or 13), BackgroundTransparency = 1,
		Text = locked and (title .. "  [BLOQUEADO]") or title,
		TextColor3 = locked and C.InkDisabled or (on and C.InkPrimary or C.InkSecondary),
		Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row)

	if hasDesc then
		UI.New("TextLabel", {
			Size = UDim2.new(0.72, 0, 0, 13), Position = UDim2.new(0, 14, 0, 29), BackgroundTransparency = 1,
			Text = desc, TextColor3 = C.InkMuted, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
		}, row)
	end

	local track = UI.New("Frame", {
		Size = UDim2.new(0, 42, 0, 22), Position = UDim2.new(1, -14, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = on and C.PureWhite or C.TrackOff, BorderSizePixel = 0, ZIndex = 2,
	}, row)
	UI.Corner(track, "pill")
	UI.Stroke(track, on and C.PureWhite or C.HairlineMid, 1, on and 0.6 or 0.4)

	local knob = UI.New("Frame", {
		Size = UDim2.new(0, 16, 0, 16), Position = on and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = on and C.PureBlack or C.KnobOff, BorderSizePixel = 0, ZIndex = 3,
	}, track)
	UI.Corner(knob, "pill")

	local hit = UI.New("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 4 }, row)

	local function setState(v, fire)
		on = v == true
		UI.Tween(track, TW.Smooth, { BackgroundColor3 = on and C.PureWhite or C.TrackOff })
		UI.Tween(knob, TW.Spring, {
			Position = on and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = on and C.PureBlack or C.KnobOff,
		})
		UI.Tween(tLbl, TW.Smooth, { TextColor3 = on and C.InkPrimary or C.InkSecondary })
		UI.Tween(st, TW.Smooth, { Color = on and C.HairlineGlow or C.Hairline, Transparency = on and 0.35 or 0.15 })
		if fire and opts.Callback then task.spawn(opts.Callback, on) end
	end

	if not locked then
		UI.Press(row, hit)
		hit.MouseEnter:Connect(function() UI.Tween(row, TW.Hover, { BackgroundColor3 = C.SurfaceRaised }) end)
		hit.MouseLeave:Connect(function() UI.Tween(row, TW.Hover, { BackgroundColor3 = C.Surface }) end)
		hit.MouseButton1Click:Connect(function() setState(not on, true) end)
	end

	self:_registerItem(row, title .. " " .. desc)
	return { GetState = function() return on end, SetState = function(_, v, f) setState(v, f ~= false) end }
end

-- [7] Control Segmentado Estilo Apple (píldora blanca deslizante entre opciones)
function Tab:AddSegmented(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local options = opts.Options or { "Bajo", "Medio", "Alto" }
	local selectedIdx = opts.Default or 1
	local title = opts.Title or "Modo"

	local row = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, 68), BackgroundColor3 = C.Surface, BackgroundTransparency = 0.05,
		BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(row, 10)
	UI.Stroke(row, C.Hairline, 1, 0.15)

	UI.New("TextLabel", {
		Size = UDim2.new(1, -28, 0, 16), Position = UDim2.new(0, 14, 0, 10), BackgroundTransparency = 1,
		Text = title, TextColor3 = C.InkPrimary, Font = Enum.Font.GothamBold, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row)

	local tray = UI.New("Frame", {
		Size = UDim2.new(1, -28, 0, 28), Position = UDim2.new(0, 14, 0, 31),
		BackgroundColor3 = C.Recessed, BorderSizePixel = 0, ZIndex = 2,
	}, row)
	UI.Corner(tray, 8)
	UI.Stroke(tray, C.Hairline, 1, 0.3)

	local n = math.max(#options, 1)
	local segW = 1 / n

	-- Píldora blanca deslizante que se mueve detrás del texto seleccionado
	local activePill = UI.New("Frame", {
		Size = UDim2.new(segW, -4, 1, -4), Position = UDim2.new((selectedIdx - 1) * segW, 2, 0, 2),
		BackgroundColor3 = C.PureWhite, BorderSizePixel = 0, ZIndex = 3,
	}, tray)
	UI.Corner(activePill, 6)

	local buttons = {}
	local function selectIndex(idx, fire)
		selectedIdx = math.clamp(idx, 1, n)
		UI.Tween(activePill, TW.Spring, { Position = UDim2.new((selectedIdx - 1) * segW, 2, 0, 2) })
		for i, b in ipairs(buttons) do
			UI.Tween(b, TW.Smooth, { TextColor3 = (i == selectedIdx) and C.PureBlack or C.InkMuted })
		end
		if fire and opts.Callback then task.spawn(opts.Callback, options[selectedIdx], selectedIdx) end
	end

	for i, label in ipairs(options) do
		local b = UI.New("TextButton", {
			Size = UDim2.new(segW, 0, 1, 0), Position = UDim2.new((i - 1) * segW, 0, 0, 0),
			BackgroundTransparency = 1, Text = tostring(label),
			TextColor3 = (i == selectedIdx) and C.PureBlack or C.InkMuted,
			Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false, ZIndex = 4,
		}, tray)
		buttons[i] = b
		b.MouseButton1Click:Connect(function() selectIndex(i, true) end)
	end

	self:_registerItem(row, title .. " " .. table.concat(options, " "))
	return {
		GetValue = function() return options[selectedIdx] end,
		SetIndex = function(_, idx, f) selectIndex(idx, f ~= false) end,
	}
end

-- [8] Slider de Precisión (track ultra fino + relleno platino + lectura en píldora)
function Tab:AddSlider(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local cleanup = self._win.Cleanup
	local minV, maxV, step = opts.Min or 0, opts.Max or 100, opts.Step or 1
	local suffix, desc, title = opts.Suffix or "", opts.Description or "", opts.Title or "Slider"
	local val = math.clamp(opts.Default or minV, minV, maxV)
	local hasDesc = desc ~= ""

	local row = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, hasDesc and 68 or 54), BackgroundColor3 = C.Surface,
		BackgroundTransparency = 0.05, BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(row, 10)
	local st = UI.Stroke(row, C.Hairline, 1, 0.15)

	UI.New("TextLabel", {
		Size = UDim2.new(0.68, 0, 0, 16), Position = UDim2.new(0, 14, 0, 9), BackgroundTransparency = 1,
		Text = title, TextColor3 = C.InkPrimary, Font = Enum.Font.GothamBold, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row)

	if hasDesc then
		UI.New("TextLabel", {
			Size = UDim2.new(0.70, 0, 0, 12), Position = UDim2.new(0, 14, 0, 27), BackgroundTransparency = 1,
			Text = desc, TextColor3 = C.InkMuted, Font = Enum.Font.Gotham, TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
		}, row)
	end

	local pill = UI.New("Frame", {
		Size = UDim2.new(0, 56, 0, 20), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 9),
		BackgroundColor3 = C.Recessed, BorderSizePixel = 0, ZIndex = 2,
	}, row)
	UI.Corner(pill, 6)
	UI.Stroke(pill, C.Hairline, 1, 0.25)
	local valLbl = UI.New("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = tostring(val) .. suffix,
		TextColor3 = C.PureWhite, Font = Enum.Font.GothamBold, TextSize = 10, ZIndex = 2,
	}, pill)

	local area = UI.New("TextButton", { Size = UDim2.new(1, -28, 0, 20), Position = UDim2.new(0, 14, 1, -25), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3 }, row)
	local bar = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = C.TrackOff, BorderSizePixel = 0, ZIndex = 2 }, area)
	UI.Corner(bar, "pill")

	local a0 = (maxV > minV) and ((val - minV) / (maxV - minV)) or 0
	local fill = UI.New("Frame", { Size = UDim2.new(a0, 0, 1, 0), BackgroundColor3 = C.PureWhite, BorderSizePixel = 0, ZIndex = 3 }, bar)
	UI.Corner(fill, "pill")
	UI.Gradient(fill, C.Platinum, C.PureWhite, 0)

	local thumb = UI.New("Frame", { Size = UDim2.new(0, 14, 0, 14), Position = UDim2.new(a0, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.PureWhite, BorderSizePixel = 0, ZIndex = 4 }, bar)
	UI.Corner(thumb, "pill")
	UI.Stroke(thumb, C.PureBlack, 2, 0.2)
	local thumbSc = UI.New("UIScale", { Scale = 1 }, thumb)

	local function setVal(v, fire)
		local snapped = math.clamp(math.floor((v - minV) / step + 0.5) * step + minV, minV, maxV)
		snapped = math.floor(snapped * 1000 + 0.5) / 1000
		local changed = (snapped ~= val)
		val = snapped
		local a = (maxV > minV) and ((val - minV) / (maxV - minV)) or 0
		valLbl.Text = tostring(val) .. suffix
		UI.Tween(fill, TW.Fast, { Size = UDim2.new(a, 0, 1, 0) })
		UI.Tween(thumb, TW.Fast, { Position = UDim2.new(a, 0, 0.5, 0) })
		if fire and changed and opts.Callback then task.spawn(opts.Callback, val) end
	end

	local sliding, touchObj = false, nil
	local function updateX(x)
		local a = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		setVal(minV + (maxV - minV) * a, true)
	end

	cleanup:Add(area.InputBegan:Connect(function(inp)
		local isM, isT = inp.UserInputType == Enum.UserInputType.MouseButton1, inp.UserInputType == Enum.UserInputType.Touch
		if isM or isT then
			sliding, touchObj = true, isT and inp or nil
			UI.Tween(thumbSc, TW.Spring, { Scale = 1.25 })
			UI.Tween(st, TW.Hover, { Color = C.HairlineGlow, Transparency = 0.25 })
			updateX(inp.Position.X)
		end
	end))
	cleanup:Add(UserInputService.InputChanged:Connect(function(inp)
		if not sliding then return end
		if (touchObj and inp == touchObj) or (not touchObj and inp.UserInputType == Enum.UserInputType.MouseMovement) then
			updateX(inp.Position.X)
		end
	end))
	cleanup:Add(UserInputService.InputEnded:Connect(function(inp)
		if not sliding then return end
		if (touchObj and inp == touchObj) or (not touchObj and inp.UserInputType == Enum.UserInputType.MouseButton1) then
			sliding, touchObj = false, nil
			UI.Tween(thumbSc, TW.Smooth, { Scale = 1 })
			UI.Tween(st, TW.Hover, { Color = C.Hairline, Transparency = 0.15 })
		end
	end))

	self:_registerItem(row, title .. " " .. desc)
	return { GetValue = function() return val end, SetValue = function(_, v, f) setVal(v, f ~= false) end }
end

-- [9] Caja de texto hundida + Interruptor integrado
function Tab:AddInputToggle(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local locked, on, title = opts.Locked == true, opts.Default == true, opts.Title or "Valor"

	local row = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = C.Surface, BackgroundTransparency = 0.05,
		BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(row, 10)
	local rowSt = UI.Stroke(row, on and C.HairlineGlow or C.Hairline, 1, on and 0.35 or 0.15)

	local tLbl = UI.New("TextLabel", {
		Size = UDim2.new(0.40, 0, 1, 0), Position = UDim2.new(0, 14, 0, 0), BackgroundTransparency = 1,
		Text = title, TextColor3 = locked and C.InkDisabled or C.InkSecondary, Font = Enum.Font.GothamBold,
		TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row)

	local box = UI.New("TextBox", {
		Size = UDim2.new(0.28, 0, 0, 26), Position = UDim2.new(0.43, 0, 0.5, -13), BackgroundColor3 = C.Recessed,
		PlaceholderText = opts.Placeholder or "Escribe...", PlaceholderColor3 = C.InkMuted, TextColor3 = C.InkPrimary,
		Font = Enum.Font.GothamMedium, TextSize = 11, Text = opts.DefaultValue and tostring(opts.DefaultValue) or "",
		ClearTextOnFocus = false, TextEditable = not locked, ZIndex = 5,
	}, row)
	UI.Corner(box, 7)
	local boxSt = UI.Stroke(box, C.Hairline, 1, 0.15)

	box.Focused:Connect(function()
		if not locked then UI.Tween(boxSt, TW.Hover, { Color = C.PureWhite, Transparency = 0.25 }) end
	end)
	box.FocusLost:Connect(function()
		UI.Tween(boxSt, TW.Hover, { Color = C.Hairline, Transparency = 0.15 })
		if opts.NumbersOnly and box.Text ~= "" then
			local n = tonumber(box.Text)
			if not n then box.Text = "" elseif opts.MaxValue and n > opts.MaxValue then box.Text = tostring(opts.MaxValue) end
		end
		if on and opts.Callback then task.spawn(opts.Callback, true, box.Text) end
	end)

	local track = UI.New("Frame", {
		Size = UDim2.new(0, 42, 0, 22), Position = UDim2.new(1, -14, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = on and C.PureWhite or C.TrackOff, BorderSizePixel = 0, ZIndex = 2,
	}, row)
	UI.Corner(track, "pill")
	local knob = UI.New("Frame", {
		Size = UDim2.new(0, 16, 0, 16), Position = on and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = on and C.PureBlack or C.KnobOff, BorderSizePixel = 0, ZIndex = 3,
	}, track)
	UI.Corner(knob, "pill")

	local hit = UI.New("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 3 }, row)

	local function setState(v, fire)
		on = v == true
		UI.Tween(track, TW.Smooth, { BackgroundColor3 = on and C.PureWhite or C.TrackOff })
		UI.Tween(knob, TW.Spring, {
			Position = on and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = on and C.PureBlack or C.KnobOff,
		})
		UI.Tween(tLbl, TW.Smooth, { TextColor3 = on and C.InkPrimary or C.InkSecondary })
		UI.Tween(rowSt, TW.Smooth, { Color = on and C.HairlineGlow or C.Hairline, Transparency = on and 0.35 or 0.15 })
		if fire and opts.Callback then task.spawn(opts.Callback, on, box.Text) end
	end

	if not locked then
		UI.Press(row, hit)
		hit.MouseButton1Click:Connect(function() setState(not on, true) end)
	end

	self:_registerItem(row, title)
	return {
		GetState = function() return on end, SetState = function(_, v, f) setState(v, f ~= false) end,
		GetValue = function() return box.Text end, SetValue = function(_, v) box.Text = tostring(v) end,
	}
end

-- [10] Desplegable Arquitectónico (estático o dinámico con indicador de selección)
function Tab:AddDropdown(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local title = opts.Title or "Seleccionar"
	local isOpen, selected = false, nil

	local box = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.Surface, BackgroundTransparency = 0.05,
		ClipsDescendants = true, BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(box, 10)
	local st = UI.Stroke(box, C.Hairline, 1, 0.15)

	local headBtn = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Text = "", ZIndex = 3 }, box)
	UI.New("TextLabel", {
		Size = UDim2.new(0.48, 0, 0, 44), Position = UDim2.new(0, 14, 0, 0), BackgroundTransparency = 1,
		Text = title, TextColor3 = C.InkPrimary, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, box)

	local pill = UI.New("Frame", { Size = UDim2.new(0, 118, 0, 22), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -34, 0, 22), BackgroundColor3 = C.Recessed, BorderSizePixel = 0, ZIndex = 2 }, box)
	UI.Corner(pill, 6)
	UI.Stroke(pill, C.Hairline, 1, 0.3)
	local selLbl = UI.New("TextLabel", { Size = UDim2.new(1, -10, 1, 0), Position = UDim2.new(0, 5, 0, 0), BackgroundTransparency = 1, Text = "Ninguno", TextColor3 = C.InkMuted, Font = Enum.Font.GothamMedium, TextSize = 10, ZIndex = 2 }, pill)

	local arrow = UI.New("TextLabel", {
		Size = UDim2.new(0, 20, 0, 20), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, 22),
		BackgroundTransparency = 1, Text = "v", TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold, TextSize = 10, Rotation = 0, ZIndex = 2,
	}, box)

	local scroll = UI.New("ScrollingFrame", {
		Size = UDim2.new(1, -16, 0, 114), Position = UDim2.new(0, 8, 0, 46), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = C.Scroll, CanvasSize = UDim2.new(0, 0, 0, 0), ZIndex = 2,
	}, box)
	local layout = UI.New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 6)
	end)

	local function close()
		isOpen = false
		UI.Tween(box, TW.Smooth, { Size = UDim2.new(1, 0, 0, 44) })
		UI.Tween(arrow, TW.Smooth, { Rotation = 0, TextColor3 = C.InkMuted })
		UI.Tween(st, TW.Hover, { Color = C.Hairline, Transparency = 0.15 })
	end

	local function populate()
		for _, ch in ipairs(scroll:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
		local items = opts.GetOptions and opts.GetOptions() or (opts.Options or {})
		for idx, item in ipairs(items) do
			local label = type(item) == "table" and (item.Label or tostring(item.Value)) or tostring(item)
			local value = type(item) == "table" and item.Value or item
			local active = (selected == value)

			local opt = UI.New("TextButton", {
				Size = UDim2.new(1, -6, 0, 28), BackgroundColor3 = active and C.PureWhite or C.Recessed,
				BackgroundTransparency = active and 0 or 0.15, TextColor3 = active and C.PureBlack or C.InkSecondary,
				Text = (active and "  *  " or "     ") .. label, Font = active and Enum.Font.GothamBold or Enum.Font.Gotham,
				TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = idx, ZIndex = 3,
			}, scroll)
			UI.Corner(opt, 7)

			opt.MouseEnter:Connect(function() if not active then UI.Tween(opt, TW.Hover, { BackgroundColor3 = C.SurfaceRaised, TextColor3 = C.InkPrimary }) end end)
			opt.MouseLeave:Connect(function() if not active then UI.Tween(opt, TW.Hover, { BackgroundColor3 = C.Recessed, TextColor3 = C.InkSecondary }) end end)
			opt.MouseButton1Click:Connect(function()
				selected = value
				selLbl.Text, selLbl.TextColor3 = label, C.PureWhite
				close()
				if opts.Callback then task.spawn(opts.Callback, value, label) end
			end)
		end
	end

	headBtn.MouseEnter:Connect(function() UI.Tween(box, TW.Hover, { BackgroundColor3 = C.SurfaceRaised }) end)
	headBtn.MouseLeave:Connect(function() UI.Tween(box, TW.Hover, { BackgroundColor3 = C.Surface }) end)
	headBtn.MouseButton1Click:Connect(function()
		isOpen = not isOpen
		if isOpen then
			populate()
			UI.Tween(box, TW.Smooth, { Size = UDim2.new(1, 0, 0, 168) })
			UI.Tween(arrow, TW.Smooth, { Rotation = 180, TextColor3 = C.PureWhite })
			UI.Tween(st, TW.Hover, { Color = C.HairlineGlow, Transparency = 0.25 })
		else
			close()
		end
	end)

	self:_registerItem(box, title)
	return { GetSelected = function() return selected end, Close = close }
end

-- ============================================================================
-- CLASE WINDOW (Chasis Noir, Barra con Buscador, Dynamic Island, Toasts y Modal)
-- ============================================================================
local Window = {}
Window.__index = Window

-- Notificación flotante minimalista monocromática con barra de progreso blanca
function Window:Notify(opts)
	opts = opts or {}
	local dur = opts.Duration or 3.2
	local badgeTxt = (opts.Type == "Success" and "OK") or (opts.Type == "Warning" and "!") or (opts.Type == "Error" and "X") or "i"

	self._toastOrder = self._toastOrder + 1
	local card = UI.New("TextButton", {
		Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = C.Void, BackgroundTransparency = 0.04,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true, LayoutOrder = self._toastOrder, ZIndex = 20,
	}, self._toastBox)
	UI.Corner(card, 12)
	UI.Gradient(UI.Stroke(card, C.PureWhite, 1, 0.65), C.PureWhite, C.Hairline, 45)
	local sc = UI.New("UIScale", { Scale = 0.86 }, card)

	local iconBox = UI.New("Frame", {
		Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(0, 12, 0.5, -1), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.PureWhite, BorderSizePixel = 0, ZIndex = 21,
	}, card)
	UI.Corner(iconBox, 7)
	UI.New("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = badgeTxt, TextColor3 = C.PureBlack, Font = Enum.Font.GothamBold, TextSize = 10, ZIndex = 21 }, iconBox)

	UI.New("TextLabel", { Size = UDim2.new(1, -54, 0, 15), Position = UDim2.new(0, 46, 0, 10), BackgroundTransparency = 1, Text = opts.Title or self._title, TextColor3 = C.InkPrimary, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 }, card)
	UI.New("TextLabel", { Size = UDim2.new(1, -54, 0, 24), Position = UDim2.new(0, 46, 0, 26), BackgroundTransparency = 1, Text = opts.Message or "", TextColor3 = C.InkSecondary, Font = Enum.Font.Gotham, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 21 }, card)
	local prog = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = C.PureWhite, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 21 }, card)

	local gone = false
	local function dismiss()
		if gone or not card.Parent then return end
		gone = true
		local tw = UI.Tween(sc, TW.Close, { Scale = 0.86 })
		UI.Tween(card, TW.Close, { BackgroundTransparency = 1 })
		tw.Completed:Wait()
		if card.Parent then card:Destroy() end
	end

	card.MouseButton1Click:Connect(dismiss)
	UI.Tween(sc, TW.Spring, { Scale = 1 })
	UI.Tween(prog, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 1) })
	task.spawn(function() task.wait(dur) dismiss() end)
end

function Window:ShowAlert(message, onConfirm)
	self._modalMsg.Text = message
	self._modalCb = onConfirm
	self._modalOpen = true
	self._backdrop.Visible, self._modal.Visible = true, true
	self._modalScale.Scale = 0.88
	UI.Tween(self._backdrop, TW.Smooth, { BackgroundTransparency = 0.42 })
	UI.Tween(self._modalScale, TW.Spring, { Scale = 1 })
end

function Window:CloseAlert()
	if not self._modalOpen then return end
	self._modalOpen = false
	UI.Tween(self._backdrop, TW.Fast, { BackgroundTransparency = 1 })
	local tw = UI.Tween(self._modalScale, TW.Close, { Scale = 0.88 })
	tw.Completed:Wait()
	if not self._modalOpen then self._modal.Visible, self._backdrop.Visible = false, false end
end

function Window:Minimize()
	if self._animating or self._minimized then return end
	self._animating, self._minimized = true, true
	local tw = UI.Tween(self._winScale, TW.Close, { Scale = self._baseScale * 0.85 })
	UI.Tween(self.MainFrame, TW.Close, { BackgroundTransparency = 1 })
	tw.Completed:Wait()
	self._wrapper.Visible, self._dock.Visible = false, true
	self._dockScale.Scale = 0.01
	UI.Tween(self._dockScale, TW.Spring, { Scale = 1 }).Completed:Wait()
	self._animating = false
end

function Window:Restore()
	if self._animating or not self._minimized then return end
	self._animating, self._minimized = true, false
	UI.Tween(self._dockScale, TW.Close, { Scale = 0.01 }).Completed:Wait()
	self._dock.Visible, self._wrapper.Visible = false, true
	self._baseScale = UI.ComputeResponsiveScale()
	self._winScale.Scale = self._baseScale * 0.88
	UI.Tween(self.MainFrame, TW.Smooth, { BackgroundTransparency = 0.02 })
	UI.Tween(self._winScale, TW.Spring, { Scale = self._baseScale }).Completed:Wait()
	self._animating = false
end

function Window:Destroy()
	if self._animating then return end
	self._animating = true
	local tw = UI.Tween(self._winScale, TW.Close, { Scale = self._baseScale * 0.85 })
	UI.Tween(self.MainFrame, TW.Close, { BackgroundTransparency = 1 })
	tw.Completed:Wait()
	self.Cleanup:DestroyAll()
	self.ScreenGui:Destroy()
end

-- Filtra los controles de la pestaña activa cuando escribes en el buscador superior
function Window:_applySearch(query)
	local tab = self._activeTab
	if not tab or not tab._items then return end
	local q = string.lower(query or "")
	for _, entry in ipairs(tab._items) do
		entry.frame.Visible = (q == "") or (string.find(entry.key, q, 1, true) ~= nil)
	end
end

-- Selecciona una pestaña iluminándola en píldora blanca de alto contraste
function Window:SelectTab(tab)
	if not tab or tab.Locked or self._activeTab == tab then return end

	if self._activeTab then
		UI.Tween(self._activeTab._btn, TW.Hover, { BackgroundColor3 = C.SurfaceRaised, BackgroundTransparency = 1 })
		UI.Tween(self._activeTab._lbl, TW.Hover, { TextColor3 = C.InkSecondary })
		UI.Tween(self._activeTab._dot, TW.Hover, { BackgroundColor3 = C.InkMuted })
		if self._activeTab._page then self._activeTab._page.Visible = false end
	end

	self._activeTab = tab
	self._breadcrumb.Text = "/  " .. tab.Name
	self._searchBox.Text = ""

	UI.Tween(tab._btn, TW.Smooth, { BackgroundColor3 = C.PureWhite, BackgroundTransparency = 0 })
	UI.Tween(tab._lbl, TW.Smooth, { TextColor3 = C.PureBlack })
	UI.Tween(tab._dot, TW.Smooth, { BackgroundColor3 = C.PureBlack })

	if tab._page then
		tab._page.Visible = true
		tab._page.CanvasPosition = Vector2.new(0, 0)
		self:_applySearch("")
		tab._layout.Padding = UDim.new(0, 20)
		UI.Tween(tab._layout, TW.Cascade, { Padding = UDim.new(0, 8) })
	end
end

-- Añade una etiqueta de grupo editorial en el menú lateral (ej: "NAVEGACIÓN", "SISTEMA")
function Window:AddSidebarSection(label)
	self._sbOrder = self._sbOrder + 1
	local wrap = UI.New("Frame", { LayoutOrder = self._sbOrder, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, ZIndex = 2 }, self._tabList)
	UI.New("TextLabel", {
		Size = UDim2.new(1, -12, 1, 0), Position = UDim2.new(0, 10, 0, 4), BackgroundTransparency = 1,
		Text = string.upper(label), TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold,
		TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, wrap)
end

function Window:AddTab(name, opts)
	opts = opts or {}
	local locked = opts.Locked == true
	self._sbOrder = self._sbOrder + 1

	local btn = UI.New("TextButton", {
		LayoutOrder = self._sbOrder, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.SurfaceRaised,
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3,
	}, self._tabList)
	UI.Corner(btn, 8)

	local dot = UI.New("Frame", {
		Size = UDim2.new(0, 5, 0, 5), Position = UDim2.new(0, 12, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = locked and C.InkDisabled or C.InkMuted, BorderSizePixel = 0, ZIndex = 3,
	}, btn)
	UI.Corner(dot, "pill")

	local idleColor = locked and C.InkDisabled or C.InkSecondary
	local lbl = UI.New("TextLabel", {
		Size = UDim2.new(1, -30, 1, 0), Position = UDim2.new(0, 24, 0, 0), BackgroundTransparency = 1,
		Text = locked and (name .. "  (Pronto)") or name, TextColor3 = idleColor, Font = Enum.Font.GothamBold,
		TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, btn)

	local page, pageLayout = nil, nil
	if not locked then
		page = UI.New("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 2, ScrollBarImageColor3 = C.Scroll, CanvasSize = UDim2.new(0, 0, 0, 0), Visible = false, ZIndex = 2,
		}, self._content)
		UI.New("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, page)
		pageLayout = UI.New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, page)
		pageLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			page.CanvasSize = UDim2.new(0, 0, 0, pageLayout.AbsoluteContentSize.Y + 28)
		end)

		local sub = opts.Subtitle or ""
		local hdr = UI.New("Frame", { Size = UDim2.new(1, 0, 0, sub ~= "" and 44 or 30), BackgroundTransparency = 1, LayoutOrder = -10, ZIndex = 2 }, page)
		UI.New("TextLabel", { Size = UDim2.new(0.75, 0, 0, 24), BackgroundTransparency = 1, Text = name, TextColor3 = C.InkPrimary, Font = Enum.Font.GothamBold, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }, hdr)
		if sub ~= "" then
			UI.New("TextLabel", { Size = UDim2.new(0.85, 0, 0, 14), Position = UDim2.new(0, 0, 0, 24), BackgroundTransparency = 1, Text = sub, TextColor3 = C.InkMuted, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }, hdr)
		end
	end

	local tab = setmetatable({
		Name = name, Locked = locked, _win = self, _btn = btn, _lbl = lbl, _dot = dot,
		_page = page, _layout = pageLayout, _order = 0, _items = {},
	}, Tab)

	btn.MouseEnter:Connect(function()
		if not locked and self._activeTab ~= tab then
			UI.Tween(btn, TW.Hover, { BackgroundTransparency = 0.25 })
			UI.Tween(lbl, TW.Hover, { TextColor3 = C.InkPrimary })
		end
	end)
	btn.MouseLeave:Connect(function()
		if not locked and self._activeTab ~= tab then
			UI.Tween(btn, TW.Hover, { BackgroundTransparency = 1 })
			UI.Tween(lbl, TW.Hover, { TextColor3 = idleColor })
		end
	end)
	btn.MouseButton1Click:Connect(function() if not locked then self:SelectTab(tab) end end)
	return tab
end

-- ============================================================================
-- CONSTRUCTOR PRINCIPAL: GxeUI.CreateWindow
-- ============================================================================
local GxeUI = {}

function GxeUI.CreateWindow(opts)
	opts = opts or {}
	local title     = opts.Title or Config.Title
	local version   = opts.Version or Config.Version
	local guiName   = opts.GuiName or Config.GuiName
	local toggleKey = (opts.ToggleKey ~= nil) and opts.ToggleKey or Config.ToggleKey
	local closeMsg  = opts.CloseMessage or ("¿Seguro que quieres cerrar " .. title .. "?")

	UI.CleanOld(guiName, { "GxeHub_", "GroxHud_" })
	local cleanup = createCleanup()

	-- ScreenGui raíz montado en CoreGui / gethui (respaldo a PlayerGui)
	local screenGui = UI.New("ScreenGui", { Name = guiName, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local okMount = UI_CONTAINER and pcall(function() screenGui.Parent = UI_CONTAINER end)
	if not okMount and hasRealPlayer then
		pcall(function() screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui", 5) end)
	end
	pcall(function() screenGui.Destroying:Connect(function() cleanup:DestroyAll() end) end)

	-- Chasis principal con sombra difusa multicapa y escala responsiva automática
	local baseScale = UI.ComputeResponsiveScale()
	local wrapper = UI.New("Frame", {
		Name = "WindowWrapper", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, Config.WindowWidth, 0, Config.WindowHeight), BackgroundTransparency = 1, Active = true,
	}, screenGui)
	local winScale = UI.New("UIScale", { Scale = baseScale * 0.90 }, wrapper)

	local sh1 = UI.New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 10), Size = UDim2.new(1, 34, 1, 34), BackgroundColor3 = C.PureBlack, BackgroundTransparency = 0.76, BorderSizePixel = 0, ZIndex = 0 }, wrapper)
	UI.Corner(sh1, 24)
	local sh2 = UI.New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 4), Size = UDim2.new(1, 14, 1, 14), BackgroundColor3 = C.PureBlack, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 0 }, wrapper)
	UI.Corner(sh2, 18)

	local main = UI.New("Frame", {
		Name = "MainFrame", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.PureWhite,
		BackgroundTransparency = 0.02, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 1,
	}, wrapper)
	UI.Corner(main, 14)
	UI.Gradient(main, C.Canvas, C.Void, 90)
	-- Borde metálico platino sutil alrededor de todo el chasis
	UI.Gradient(UI.Stroke(main, C.PureWhite, 1.1, 0.58), C.PureWhite, C.Hairline, 35)

	-- Corona especular de 1px arriba (efecto cristal mecanizado)
	local crown = UI.New("Frame", { Size = UDim2.new(0.82, 0, 0, 1), Position = UDim2.new(0.09, 0, 0, 0), BackgroundColor3 = C.PureWhite, BorderSizePixel = 0, ZIndex = 6 }, main)
	UI.Gradient(crown, nil, nil, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) }))

	-- Cápsula minimizada estilo Dynamic Island (arrastrable en PC y móvil)
	local dock = UI.New("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 134, 0, 38), Position = UDim2.new(0.5, 0, 0.06, 0),
		BackgroundColor3 = C.Void, BackgroundTransparency = 0.04, BorderSizePixel = 0, Text = "",
		Visible = false, Active = true, AutoButtonColor = false, ZIndex = 8,
	}, screenGui)
	UI.Corner(dock, "pill")
	local dockSt = UI.Stroke(dock, C.PureWhite, 1.1, 0.52)
	UI.Gradient(dockSt, C.PureWhite, C.HairlineMid, 25)
	local dockScale = UI.New("UIScale", { Scale = 0.01 }, dock)

	local dockImg = UI.New("ImageLabel", {
		Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(0, 7, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.Surface, Image = opts.LogoAssetId or Config.LogoAssetId, ZIndex = 9,
	}, dock)
	UI.Corner(dockImg, "pill")
	UI.New("TextLabel", { Size = UDim2.new(1, -56, 1, 0), Position = UDim2.new(0, 38, 0, 0), BackgroundTransparency = 1, Text = title, TextColor3 = C.InkPrimary, Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9 }, dock)
	local dockDot = UI.New("Frame", { Size = UDim2.new(0, 6, 0, 6), Position = UDim2.new(1, -14, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = C.PureWhite, BorderSizePixel = 0, ZIndex = 9 }, dock)
	UI.Corner(dockDot, "pill")

	dock.MouseEnter:Connect(function() UI.Tween(dockScale, TW.Spring, { Scale = 1.05 }); UI.Tween(dockSt, TW.Hover, { Transparency = 0.2 }) end)
	dock.MouseLeave:Connect(function() UI.Tween(dockScale, TW.Smooth, { Scale = 1 }); UI.Tween(dockSt, TW.Hover, { Transparency = 0.52 }) end)

	-- Barra superior arquitectónica (Emblema G + Marca + Breadcrumb + Buscador + Controles)
	local header = UI.New("Frame", { Size = UDim2.new(1, 0, 0, Config.HeaderHeight), BackgroundColor3 = C.Void, BackgroundTransparency = 0.35, BorderSizePixel = 0, Active = true, ZIndex = 4 }, main)
	UI.MakeDraggable(wrapper, header, cleanup)

	-- Emblema "G" monocromático invertido
	local emblem = UI.New("Frame", { Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(0, 14, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = C.PureWhite, BorderSizePixel = 0, ZIndex = 5 }, header)
	UI.Corner(emblem, 7)
	UI.Gradient(emblem, C.PureWhite, C.Platinum, 135)
	UI.New("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "G", TextColor3 = C.PureBlack, Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 5 }, emblem)

	UI.New("TextLabel", { Size = UDim2.new(0, 82, 0, 18), Position = UDim2.new(0, 48, 0.5, -9), BackgroundTransparency = 1, Text = title, TextColor3 = C.InkPrimary, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, header)
	local vChip = UI.New("Frame", { Size = UDim2.new(0, 30, 0, 16), Position = UDim2.new(0, 114, 0.5, -8), BackgroundColor3 = C.SurfaceRaised, BorderSizePixel = 0, ZIndex = 5 }, header)
	UI.Corner(vChip, 5)
	UI.Stroke(vChip, C.HairlineMid, 1, 0.35)
	UI.New("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = version, TextColor3 = C.InkSecondary, Font = Enum.Font.GothamBold, TextSize = 9, ZIndex = 5 }, vChip)

	local breadcrumb = UI.New("TextLabel", {
		Size = UDim2.new(0, 135, 1, 0), Position = UDim2.new(0, 178, 0, 0), BackgroundTransparency = 1,
		Text = "/  Inicio", TextColor3 = C.InkMuted, Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
	}, header)

	-- Buscador real en tiempo real (filtra las opciones de la pestaña activa)
	local searchWrap = UI.New("Frame", {
		Size = UDim2.new(0, 148, 0, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -84, 0.5, 0),
		BackgroundColor3 = C.Recessed, BorderSizePixel = 0, ZIndex = 5,
	}, header)
	UI.Corner(searchWrap, 7)
	local searchSt = UI.Stroke(searchWrap, C.Hairline, 1, 0.2)
	local searchBox = UI.New("TextBox", {
		Size = UDim2.new(1, -18, 1, 0), Position = UDim2.new(0, 9, 0, 0), BackgroundTransparency = 1,
		PlaceholderText = "Buscar control...", PlaceholderColor3 = C.InkMuted, Text = "", TextColor3 = C.InkPrimary,
		Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 6,
	}, searchWrap)
	searchBox.Focused:Connect(function() UI.Tween(searchSt, TW.Hover, { Color = C.PureWhite, Transparency = 0.25 }) end)
	searchBox.FocusLost:Connect(function() UI.Tween(searchSt, TW.Hover, { Color = C.Hairline, Transparency = 0.2 }) end)

	-- Botones de ventana monocromáticos (- y X)
	local ctrls = UI.New("Frame", { Size = UDim2.new(0, 66, 1, 0), Position = UDim2.new(1, -76, 0, 0), BackgroundTransparency = 1, ZIndex = 5 }, header)
	UI.New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, ctrls)

	local function mkTopBtn(txt, ord)
		local b = UI.New("TextButton", { Size = UDim2.new(0, 26, 0, 26), BackgroundColor3 = C.Surface, BackgroundTransparency = 0.2, Text = txt, TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold, TextSize = 12, LayoutOrder = ord, AutoButtonColor = false, ZIndex = 5 }, ctrls)
		UI.Corner(b, 7)
		local s = UI.Stroke(b, C.Hairline, 1, 0.2)
		UI.Press(b, b, 0.92)
		b.MouseEnter:Connect(function()
			UI.Tween(b, TW.Hover, { BackgroundColor3 = C.PureWhite, BackgroundTransparency = 0, TextColor3 = C.PureBlack })
			UI.Tween(s, TW.Hover, { Color = C.PureWhite, Transparency = 0 })
		end)
		b.MouseLeave:Connect(function()
			UI.Tween(b, TW.Hover, { BackgroundColor3 = C.Surface, BackgroundTransparency = 0.2, TextColor3 = C.InkMuted })
			UI.Tween(s, TW.Hover, { Color = C.Hairline, Transparency = 0.2 })
		end)
		return b
	end
	local btnMin, btnCls = mkTopBtn("-", 1), mkTopBtn("X", 2)

	-- Líneas arquitectónicas de 1px dividiendo Header, Rail y Canvas
	UI.New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0, Config.HeaderHeight), BackgroundColor3 = C.Hairline, BorderSizePixel = 0, ZIndex = 4 }, main)
	UI.New("Frame", { Size = UDim2.new(0, 1, 1, -Config.HeaderHeight), Position = UDim2.new(0, Config.RailWidth, 0, Config.HeaderHeight), BackgroundColor3 = C.Hairline, BorderSizePixel = 0, ZIndex = 4 }, main)

	-- Panel lateral izquierdo (Rail) + Perfil Ejecutivo
	local rail = UI.New("Frame", { Size = UDim2.new(0, Config.RailWidth, 1, -(Config.HeaderHeight + 1)), Position = UDim2.new(0, 0, 0, Config.HeaderHeight + 1), BackgroundColor3 = C.Rail, BorderSizePixel = 0, ZIndex = 2 }, main)
	local sbScroll = UI.New("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -72), Position = UDim2.new(0, 0, 0, 6), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(0, 0, 0, 0), ZIndex = 2 }, rail)
	local tabList = UI.New("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 2 }, sbScroll)
	UI.New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 2) }, tabList)
	local sbLayout = UI.New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, tabList)
	sbLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		local h = sbLayout.AbsoluteContentSize.Y + 12
		sbScroll.CanvasSize = UDim2.new(0, 0, 0, h)
		tabList.Size = UDim2.new(1, 0, 0, math.max(h, sbScroll.AbsoluteSize.Y))
	end)

	-- Dock de perfil abajo del Rail
	local prof = UI.New("Frame", { Size = UDim2.new(1, -18, 0, 54), Position = UDim2.new(0, 9, 1, -63), BackgroundColor3 = C.Surface, BorderSizePixel = 0, ZIndex = 3 }, rail)
	UI.Corner(prof, 10)
	UI.Stroke(prof, C.Hairline, 1, 0.2)

	local avBox = UI.New("Frame", { Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(0, 10, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = C.Recessed, ZIndex = 3 }, prof)
	UI.Corner(avBox, "pill")
	UI.Stroke(avBox, C.HairlineMid, 1.2, 0.2)
	local avImg = UI.New("ImageLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=60&h=60", ZIndex = 3 }, avBox)
	UI.Corner(avImg, "pill")
	local dotOn = UI.New("Frame", { Size = UDim2.new(0, 7, 0, 7), Position = UDim2.new(1, 0, 1, 0), AnchorPoint = Vector2.new(1, 1), BackgroundColor3 = C.PureWhite, BorderSizePixel = 0, ZIndex = 4 }, avBox)
	UI.Corner(dotOn, "pill")
	UI.Stroke(dotOn, C.Surface, 1.5, 0)

	local function pLbl(y, h, txt, col, font, maxS)
		local l = UI.New("TextLabel", { Size = UDim2.new(1, -54, 0, h), Position = UDim2.new(0, 48, 0, y), BackgroundTransparency = 1, Text = txt, TextColor3 = col, Font = font, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, prof)
		UI.New("UITextSizeConstraint", { MaxTextSize = maxS }, l)
		return l
	end
	pLbl(8, 13, LocalPlayer.DisplayName, C.InkPrimary, Enum.Font.GothamBold, 11)
	pLbl(22, 11, "@" .. LocalPlayer.Name, C.InkMuted, Enum.Font.Gotham, 9)
	local sessLbl = pLbl(35, 11, "00:00  ACTIVE", C.InkSecondary, Enum.Font.GothamMedium, 8)

	local tStart = os.time()
	task.spawn(function()
		while not cleanup.isCleaned and sessLbl.Parent do
			sessLbl.Text = UI.FormatTime(os.time() - tStart) .. "  ACTIVE"
			task.wait(1)
		end
	end)

	-- Canvas derecho de contenido
	local content = UI.New("Frame", { Size = UDim2.new(1, -(Config.RailWidth + 1), 1, -(Config.HeaderHeight + 1)), Position = UDim2.new(0, Config.RailWidth + 1, 0, Config.HeaderHeight + 1), BackgroundTransparency = 1, ZIndex = 2 }, main)

	-- Modal de confirmación minimalista con velo oscuro
	local backdrop = UI.New("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.PureBlack, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 9 }, main)
	local modal = UI.New("Frame", { Size = UDim2.new(0, 296, 0, 148), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.Void, BorderSizePixel = 0, Visible = false, ClipsDescendants = true, ZIndex = 10 }, main)
	UI.Corner(modal, 14)
	UI.Gradient(UI.Stroke(modal, C.PureWhite, 1.1, 0.55), C.PureWhite, C.Hairline, 45)
	local modalScale = UI.New("UIScale", { Scale = 0.88 }, modal)

	UI.New("TextLabel", { Size = UDim2.new(1, -36, 0, 24), Position = UDim2.new(0, 18, 0, 16), BackgroundTransparency = 1, Text = "CONFIRMAR ACCIÓN", TextColor3 = C.InkPrimary, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11 }, modal)
	local modalMsg = UI.New("TextLabel", { Size = UDim2.new(1, -36, 0, 40), Position = UDim2.new(0, 18, 0, 42), BackgroundTransparency = 1, Text = "¿Estás seguro?", TextColor3 = C.InkSecondary, Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 11 }, modal)

	local btnCnc = UI.New("TextButton", { Size = UDim2.new(0, 124, 0, 34), Position = UDim2.new(0, 18, 1, -48), BackgroundColor3 = C.Surface, TextColor3 = C.InkSecondary, Text = "Cancelar", Font = Enum.Font.GothamMedium, TextSize = 11, AutoButtonColor = false, ZIndex = 11 }, modal)
	UI.Corner(btnCnc, 8)
	UI.Stroke(btnCnc, C.Hairline, 1, 0.15)
	UI.Press(btnCnc, btnCnc, 0.95)

	local btnCnf = UI.New("TextButton", { Size = UDim2.new(0, 124, 0, 34), Position = UDim2.new(1, -142, 1, -48), BackgroundColor3 = C.PureWhite, TextColor3 = C.PureBlack, Text = "Cerrar HUD", Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false, ZIndex = 11 }, modal)
	UI.Corner(btnCnf, 8)
	UI.Press(btnCnf, btnCnf, 0.95)

	-- Contenedor de notificaciones (abajo a la derecha)
	local toastBox = UI.New("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.new(0, 276, 1, -32), BackgroundTransparency = 1, ZIndex = 20 }, screenGui)
	UI.New("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, toastBox)

	local self = setmetatable({
		ScreenGui = screenGui, MainFrame = main, Cleanup = cleanup,
		_title = title, _wrapper = wrapper, _winScale = winScale, _baseScale = baseScale,
		_dock = dock, _dockScale = dockScale, _breadcrumb = breadcrumb, _searchBox = searchBox,
		_backdrop = backdrop, _modal = modal, _modalScale = modalScale, _modalMsg = modalMsg,
		_tabList = tabList, _content = content, _toastBox = toastBox,
		_sbOrder = 0, _toastOrder = 0, _animating = false, _minimized = false, _modalOpen = false,
	}, Window)

	-- Conexión del buscador en vivo
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		self:_applySearch(searchBox.Text)
	end)

	-- Acciones de ventana, Dynamic Island, modal y atajo de teclado
	btnMin.MouseButton1Click:Connect(function() self:Minimize() end)
	UI.MakeDraggable(dock, dock, cleanup, function() self:Restore() end)
	btnCls.MouseButton1Click:Connect(function() self:ShowAlert(closeMsg, function() self:Destroy() end) end)
	btnCnc.MouseButton1Click:Connect(function() self:CloseAlert() end)
	backdrop.MouseButton1Click:Connect(function() self:CloseAlert() end)
	btnCnf.MouseButton1Click:Connect(function()
		local cb = self._modalCb
		self:CloseAlert()
		if cb then cb() end
	end)

	if toggleKey then
		cleanup:Add(UserInputService.InputBegan:Connect(function(inp, gp)
			if not gp and inp.KeyCode == toggleKey then
				if self._minimized then self:Restore() else self:Minimize() end
			end
		end))
	end

	-- Animación de apertura fluida
	UI.Tween(winScale, TW.Spring, { Scale = baseScale })
	return self
end

-- ============================================================================
-- 6. ZONA DE TRABAJO (Construye aquí tu proyecto con Gxe Hub Noir v3.0)
-- ============================================================================
local hub = GxeUI.CreateWindow({
	Title        = "GXE HUB",
	Version      = "3.0",
	LogoAssetId  = Config.LogoAssetId,
	ToggleKey    = Enum.KeyCode.RightControl,
	CloseMessage = "¿Seguro que quieres cerrar Gxe Hub?",
})

-- Menú lateral organizado por secciones editoriales
hub:AddSidebarSection("Navegación")
local tabInicio    = hub:AddTab("Inicio",    { Subtitle = "Panel ejecutivo y resumen en vivo" })
local tabControles = hub:AddTab("Controles", { Subtitle = "Componentes interactivos monocromáticos" })
local tabPronto    = hub:AddTab("Módulos",   { Locked = true })

hub:AddSidebarSection("Sistema")
local tabCreditos  = hub:AddTab("Créditos",  { Subtitle = "Información de Gxe Hub Noir" })

-- --- INICIO ---
local bento = tabInicio:AddBentoBanner({
	Title    = LocalPlayer.DisplayName,
	Subtitle = "@" .. LocalPlayer.Name .. "  •  Noir Monochrome",
	Tag      = "GXE PRO",
	Stats = {
		{ Label = "PERFIL",  Value = LocalPlayer.Name },
		{ Label = "ID",      Value = tostring(LocalPlayer.UserId) },
		{ Label = "ESTADO",  Value = "LISTO" },
	},
})

tabInicio:AddSectionTitle("Acciones Rápidas")

tabInicio:AddButton({
	Title = "Probar Notificación",
	Description = "Lanza una alerta flotante monocromática y actualiza el panel Bento",
	Badge = "RUN",
	Callback = function()
		bento:SetStat(3, "ACTIVO")
		hub:Notify({ Title = "GXE HUB", Message = "Sistema funcionando con fluidez total.", Type = "Success", Duration = 3 })
	end,
})

local modoActivo = false
tabInicio:AddToggle({
	Title = "Proceso de Ejemplo",
	Description = "Interruptor de alto contraste conectado a un bucle limpio",
	Default = false,
	Callback = function(activado)
		modoActivo = activado
		bento:SetStat(3, activado and "ON" or "OFF")
		hub:Notify({
			Title = "Interruptor",
			Message = activado and "Proceso iniciado correctamente." or "Proceso detenido.",
			Type = activado and "Success" or "Info",
			Duration = 2.2,
		})
		if activado then
			task.spawn(function()
				while modoActivo and not hub.Cleanup.isCleaned do
					task.wait(1)
				end
			end)
		end
	end,
})

-- --- CONTROLES ---
tabControles:AddSectionTitle("Selectores y Precisión")
local estado = tabControles:AddLabel("Esperando interacción — prueba también la barra Buscar arriba.")

tabControles:AddSegmented({
	Title = "Perfil de Rendimiento",
	Options = { "Suave", "Equilibrado", "Máximo" },
	Default = 2,
	Callback = function(opcion)
		estado:SetText("Perfil seleccionado: " .. opcion)
	end,
})

tabControles:AddSlider({
	Title = "Intensidad",
	Description = "Desliza con ratón o dedo",
	Min = 0, Max = 100, Default = 50, Step = 5, Suffix = "%",
	Callback = function(valor)
		estado:SetText("Intensidad ajustada a: " .. tostring(valor) .. "%")
	end,
})

tabControles:AddInputToggle({
	Title = "Valor Numérico",
	Placeholder = "0 - 100",
	NumbersOnly = true, MaxValue = 100,
	Callback = function(activado, texto)
		estado:SetText("Input: " .. (activado and "ON" or "OFF") .. " (" .. (texto ~= "" and texto or "vacío") .. ")")
	end,
})

tabControles:AddSectionTitle("Listas Desplegables")

tabControles:AddDropdown({
	Title = "Modo de Visualización",
	Options = { "Minimalista", "Compacto", "Extendido" },
	Callback = function(opcion) estado:SetText("Visualización: " .. opcion) end,
})

tabControles:AddDropdown({
	Title = "Jugadores en Sala",
	GetOptions = function()
		local lista = {}
		for _, j in ipairs(Players:GetPlayers()) do
			if j ~= LocalPlayer then table.insert(lista, { Label = j.DisplayName, Value = j.Name }) end
		end
		return lista
	end,
	Callback = function(username, displayName)
		estado:SetText("Jugador: " .. displayName .. " (@" .. username .. ")")
	end,
})

tabControles:AddToggle({ Title = "Función en Desarrollo", Description = "Vista de componente deshabilitado", Locked = true })

-- --- CRÉDITOS ---
tabCreditos:AddSectionTitle("Arquitectura")
tabCreditos:AddLabel("Proyecto: Gxe Hub — Noir Monochrome Edition v3.0")
tabCreditos:AddLabel("Autor: Lianh")
tabCreditos:AddLabel("Atajo PC: RightControl  |  Móvil: cápsula flotante")
tabCreditos:AddSeparator()
tabCreditos:AddLabel("Edita la SECCIÓN 6 para agregar tus propias pestañas y funciones.")

-- Arranca en Inicio con aviso de bienvenida
hub:SelectTab(tabInicio)
hub:Notify({ Title = "GXE HUB 3.0", Message = "Noir Monochrome cargado. Usa Buscar para filtrar controles.", Type = "Info", Duration = 3.5 })
