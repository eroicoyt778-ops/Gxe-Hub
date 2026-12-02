--[[
================================================================================
    Gxe Hub v4.0 — Minimalist Monochrome Edition (Flat & Editorial)
================================================================================
    Diseño limpio, plano y profesional (sin "cajas dentro de cajas" ni bordes
    saturados): tipografía nítida, espacio abierto, líneas divisorias finas de
    1px y animaciones fluidas, montado desde `ScreenGui` en `CoreGui`/`gethui()`.

    Estructura del archivo:
    1. Servicios de Roblox y contenedor seguro (`CoreGui` / `gethui` / `PlayerGui`).
    2. Paleta monocromática y curvas de animación (`Config`).
    3. Gestor de limpieza (`Cleanup`) para cero fugas de memoria.
    4. Helpers visuales y arrastre PC/Móvil (`UI`).
    5. Librería OOP `GxeUI` (`Tab` y `Window`).
    6. Zona de trabajo: donde agregas tus pestañas, timers y funciones.
================================================================================
]]

-- ============================================================================
-- 1. SERVICIOS DE ROBLOX Y CONTENEDOR (CoreGui / gethui)
-- ============================================================================
local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local StatsService     = game:GetService("Stats")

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
-- 2. SISTEMA DE DISEÑO MINIMALISTA MONOCROMÁTICO
-- ============================================================================
local Config = {
	GuiName      = "GxeHub_Minimal_V4",
	Title        = "Gxe Hub",
	LogoAssetId  = "rbxassetid://136246175223185",
	ToggleKey    = Enum.KeyCode.RightControl,

	WindowWidth  = 590,
	WindowHeight = 380,
	HeaderHeight = 46,
	RailWidth    = 156,

	Colors = {
		Base        = Color3.fromRGB(11, 11, 13),    -- Fondo único sólido limpio
		Surface     = Color3.fromRGB(18, 18, 22),    -- Hover sutil, inputs y modal
		SurfaceSoft = Color3.fromRGB(24, 24, 30),    -- Pestaña activa y chips
		Divider     = Color3.fromRGB(26, 26, 32),    -- Líneas divisorias finas de 1px
		DividerSoft = Color3.fromRGB(21, 21, 26),    -- Separador suave entre filas

		White       = Color3.fromRGB(248, 248, 252), -- Acento puro luminoso
		Black       = Color3.fromRGB(10, 10, 12),    -- Texto sobre blanco

		Ink         = Color3.fromRGB(242, 243, 247), -- Títulos principales
		InkSoft     = Color3.fromRGB(154, 157, 170), -- Texto secundario
		InkMuted    = Color3.fromRGB(96, 99, 112),   -- Descripciones y subtítulos
		InkDisabled = Color3.fromRGB(60, 62, 74),    -- Opciones bloqueadas

		TrackOff    = Color3.fromRGB(34, 34, 42),
		KnobOff     = Color3.fromRGB(122, 125, 138),
		Scroll      = Color3.fromRGB(58, 60, 72),
	},

	Tweens = {
		Fast    = TweenInfo.new(0.14, Enum.EasingStyle.Quad,  Enum.EasingDirection.Out),
		Hover   = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		Smooth  = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		Slide   = TweenInfo.new(0.34, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		Spring  = TweenInfo.new(0.38, Enum.EasingStyle.Back,  Enum.EasingDirection.Out),
		Close   = TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
		Cascade = TweenInfo.new(0.40, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	},
}

local C  = Config.Colors
local TW = Config.Tweens

-- ============================================================================
-- 3. GESTOR DE LIMPIEZA (Cero fugas de memoria al cerrar o recargar)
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
-- 4. HELPERS VISUALES Y MOTOR DE INTERACCIÓN (UI)
-- ============================================================================
local UI = {}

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
	local ud = (r == "pill") and UDim.new(1, 0) or UDim.new(0, r or 8)
	return UI.New("UICorner", { CornerRadius = ud }, parent)
end

function UI.Tween(obj, info, goals)
	local ok, tw = pcall(function()
		local t = TweenService:Create(obj, info, goals)
		t:Play()
		return t
	end)
	return ok and tw or { Completed = { Wait = function() end } }
end

function UI.Divider(parent, yAnchor)
	return UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		Position = yAnchor and UDim2.new(0, 0, 1, -1) or UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = C.DividerSoft,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, parent)
end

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
-- 5. LIBRERÍA GxeUI (Diseño Abierto y Editorial — Sin "cajas dentro de cajas")
-- ============================================================================
local Tab = {}
Tab.__index = Tab

function Tab:_nextOrder()
	self._order = self._order + 1
	return self._order
end

function Tab:_registerItem(frame, searchText)
	table.insert(self._items, { frame = frame, key = string.lower(searchText or "") })
end

-- [1] Cabecera Editorial de Perfil + 3 métricas limpias separadas por líneas finas (SIN cajas)
function Tab:AddSummary(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local stats = opts.Stats or {
		{ Label = "USUARIO", Value = "@" .. LocalPlayer.Name },
		{ Label = "ID",      Value = tostring(LocalPlayer.UserId) },
		{ Label = "ESTADO",  Value = "LISTO" },
	}

	local block = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, 112), BackgroundTransparency = 1,
		BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)

	-- Fila superior: avatar limpio + nombre + subtítulo (directo sobre el lienzo)
	local av = UI.New("ImageLabel", {
		Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(0, 2, 0, 4), BackgroundColor3 = C.Surface,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150", ZIndex = 3,
	}, block)
	UI.Corner(av, "pill")

	UI.New("TextLabel", {
		Size = UDim2.new(1, -56, 0, 20), Position = UDim2.new(0, 54, 0, 5), BackgroundTransparency = 1,
		Text = opts.Title or LocalPlayer.DisplayName, TextColor3 = C.Ink, Font = Enum.Font.GothamBold,
		TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, block)
	UI.New("TextLabel", {
		Size = UDim2.new(1, -56, 0, 14), Position = UDim2.new(0, 54, 0, 26), BackgroundTransparency = 1,
		Text = opts.Subtitle or ("@" .. LocalPlayer.Name), TextColor3 = C.InkMuted,
		Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, block)

	-- Línea fina separando perfil y métricas
	UI.New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0, 56), BackgroundColor3 = C.Divider, BorderSizePixel = 0, ZIndex = 2 }, block)

	-- Fila inferior: 3 columnas abiertas de métricas divididas por líneas verticales finas
	local row = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0, 62), BackgroundTransparency = 1, ZIndex = 2 }, block)
	local valueLabels = {}
	local count = math.max(#stats, 1)
	local colW = 1 / count

	for i, s in ipairs(stats) do
		local col = UI.New("Frame", {
			Size = UDim2.new(colW, 0, 1, 0), Position = UDim2.new((i - 1) * colW, 0, 0, 0),
			BackgroundTransparency = 1, ZIndex = 3,
		}, row)

		if i > 1 then
			UI.New("Frame", { Size = UDim2.new(0, 1, 0, 26), Position = UDim2.new(0, 0, 0.5, -13), BackgroundColor3 = C.Divider, BorderSizePixel = 0, ZIndex = 3 }, col)
		end

		local padX = (i > 1) and 12 or 2
		UI.New("TextLabel", {
			Size = UDim2.new(1, -(padX + 6), 0, 12), Position = UDim2.new(0, padX, 0, 6), BackgroundTransparency = 1,
			Text = string.upper(s.Label or "DATO"), TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold,
			TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, col)
		valueLabels[i] = UI.New("TextLabel", {
			Size = UDim2.new(1, -(padX + 6), 0, 18), Position = UDim2.new(0, padX, 0, 20), BackgroundTransparency = 1,
			Text = tostring(s.Value or "---"), TextColor3 = C.Ink, Font = Enum.Font.GothamBold,
			TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, col)
	end

	UI.Divider(block, true)
	return {
		SetStat = function(_, idx, val)
			if valueLabels[idx] then valueLabels[idx].Text = tostring(val) end
		end,
	}
end

-- Alias compatible con versiones anteriores
Tab.AddBentoBanner = Tab.AddSummary

-- [2] Encabezado de sección limpio (tipografía en micro-mayúsculas)
function Tab:AddSectionTitle(text)
	assert(self._page, "Pestaña bloqueada")
	local wrap = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = self:_nextOrder(), ZIndex = 2 }, self._page)
	UI.New("TextLabel", {
		Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 2, 0, 12), BackgroundTransparency = 1,
		Text = string.upper(text), TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold,
		TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, wrap)
end

-- [3] Separador fino horizontal
function Tab:AddSeparator()
	assert(self._page, "Pestaña bloqueada")
	local wrap = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 10), BackgroundTransparency = 1, LayoutOrder = self:_nextOrder(), ZIndex = 2 }, self._page)
	UI.New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = C.Divider, BorderSizePixel = 0, ZIndex = 2 }, wrap)
end

-- [4] Etiqueta de texto limpia directamente sobre el lienzo (sin caja)
function Tab:AddLabel(text)
	assert(self._page, "Pestaña bloqueada")
	local wrap = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = self:_nextOrder(), ZIndex = 2 }, self._page)
	local lbl = UI.New("TextLabel", {
		Size = UDim2.new(1, -4, 1, 0), Position = UDim2.new(0, 2, 0, 0), BackgroundTransparency = 1,
		Text = text, TextColor3 = C.InkSoft, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, wrap)
	self:_registerItem(wrap, text)
	return { SetText = function(_, t) lbl.Text = tostring(t) end }
end

-- [5] Fila de Botón abierta (fondo transparente en reposo, suave highlight al pasar el cursor)
function Tab:AddButton(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local locked = opts.Locked == true
	local title, desc = opts.Title or "Acción", opts.Description or ""
	local hasDesc = desc ~= ""
	local h = hasDesc and 50 or 38

	local row = UI.New("TextButton", {
		Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.Surface, BackgroundTransparency = 1,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(row, 8)
	UI.Divider(row, true)

	local tLbl = UI.New("TextLabel", {
		Size = UDim2.new(0.74, 0, 0, 16), Position = UDim2.new(0, 8, 0, hasDesc and 8 or 11), BackgroundTransparency = 1,
		Text = locked and (title .. "  (Pronto)") or title, TextColor3 = locked and C.InkDisabled or C.Ink,
		Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, row)

	if hasDesc then
		UI.New("TextLabel", {
			Size = UDim2.new(0.74, 0, 0, 13), Position = UDim2.new(0, 8, 0, 26), BackgroundTransparency = 1,
			Text = desc, TextColor3 = C.InkMuted, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, row)
	end

	if opts.Badge and opts.Badge ~= "" then
		UI.New("TextLabel", {
			Size = UDim2.new(0, 56, 0, 16), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 0),
			BackgroundTransparency = 1, Text = opts.Badge, TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold,
			TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3,
		}, row)
	end

	local arrow = UI.New("TextLabel", {
		Size = UDim2.new(0, 16, 0, 16), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
		BackgroundTransparency = 1, Text = ">", TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 3,
	}, row)

	if not locked then
		row.MouseEnter:Connect(function()
			UI.Tween(row, TW.Hover, { BackgroundTransparency = 0 })
			UI.Tween(arrow, TW.Hover, { TextColor3 = C.White, Position = UDim2.new(1, -3, 0.5, 0) })
		end)
		row.MouseLeave:Connect(function()
			UI.Tween(row, TW.Hover, { BackgroundTransparency = 1 })
			UI.Tween(arrow, TW.Hover, { TextColor3 = C.InkMuted, Position = UDim2.new(1, -6, 0.5, 0) })
		end)
		row.MouseButton1Down:Connect(function() UI.Tween(tLbl, TW.Fast, { TextColor3 = C.InkSoft }) end)
		row.MouseButton1Up:Connect(function() UI.Tween(tLbl, TW.Fast, { TextColor3 = C.Ink }) end)
		row.MouseButton1Click:Connect(function() if opts.Callback then task.spawn(opts.Callback) end end)
	end

	self:_registerItem(row, title .. " " .. desc)
end

-- [6] Fila de Interruptor abierta (limpia, sin borde exterior, switch monocromático fluido)
function Tab:AddToggle(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local locked, on = opts.Locked == true, opts.Default == true
	local title, desc = opts.Title or "Interruptor", opts.Description or ""
	local hasDesc = desc ~= ""
	local h = hasDesc and 50 or 38

	local row = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.Surface, BackgroundTransparency = 1,
		BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(row, 8)
	UI.Divider(row, true)

	local tLbl = UI.New("TextLabel", {
		Size = UDim2.new(0.74, 0, 0, 16), Position = UDim2.new(0, 8, 0, hasDesc and 8 or 11), BackgroundTransparency = 1,
		Text = locked and (title .. "  (Pronto)") or title,
		TextColor3 = locked and C.InkDisabled or (on and C.White or C.InkSoft),
		Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, row)

	if hasDesc then
		UI.New("TextLabel", {
			Size = UDim2.new(0.74, 0, 0, 13), Position = UDim2.new(0, 8, 0, 26), BackgroundTransparency = 1,
			Text = desc, TextColor3 = C.InkMuted, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, row)
	end

	local track = UI.New("Frame", {
		Size = UDim2.new(0, 38, 0, 20), Position = UDim2.new(1, -8, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = on and C.White or C.TrackOff, BorderSizePixel = 0, ZIndex = 3,
	}, row)
	UI.Corner(track, "pill")

	local knob = UI.New("Frame", {
		Size = UDim2.new(0, 14, 0, 14), Position = on and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = on and C.Black or C.KnobOff, BorderSizePixel = 0, ZIndex = 4,
	}, track)
	UI.Corner(knob, "pill")

	local hit = UI.New("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, row)

	local function setState(v, fire)
		on = v == true
		UI.Tween(track, TW.Smooth, { BackgroundColor3 = on and C.White or C.TrackOff })
		UI.Tween(knob, TW.Spring, {
			Position = on and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = on and C.Black or C.KnobOff,
		})
		UI.Tween(tLbl, TW.Smooth, { TextColor3 = on and C.White or C.InkSoft })
		if fire and opts.Callback then task.spawn(opts.Callback, on) end
	end

	if not locked then
		hit.MouseEnter:Connect(function() UI.Tween(row, TW.Hover, { BackgroundTransparency = 0 }) end)
		hit.MouseLeave:Connect(function() UI.Tween(row, TW.Hover, { BackgroundTransparency = 1 }) end)
		hit.MouseButton1Click:Connect(function() setState(not on, true) end)
	end

	self:_registerItem(row, title .. " " .. desc)
	return { GetState = function() return on end, SetState = function(_, v, f) setState(v, f ~= false) end }
end

-- [7] Control Segmentado minimalista (una sola barra suave sin bordes + píldora blanca deslizante)
function Tab:AddSegmented(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local options = opts.Options or { "Bajo", "Medio", "Alto" }
	local selectedIdx = opts.Default or 1
	local title = opts.Title or "Modo"

	local row = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, 66), BackgroundTransparency = 1,
		BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Divider(row, true)

	UI.New("TextLabel", {
		Size = UDim2.new(1, -16, 0, 16), Position = UDim2.new(0, 8, 0, 8), BackgroundTransparency = 1,
		Text = title, TextColor3 = C.Ink, Font = Enum.Font.GothamMedium, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, row)

	local tray = UI.New("Frame", {
		Size = UDim2.new(1, -16, 0, 28), Position = UDim2.new(0, 8, 0, 29),
		BackgroundColor3 = C.Surface, BorderSizePixel = 0, ZIndex = 3,
	}, row)
	UI.Corner(tray, 8)

	local n = math.max(#options, 1)
	local segW = 1 / n
	local activePill = UI.New("Frame", {
		Size = UDim2.new(segW, -4, 1, -4), Position = UDim2.new((selectedIdx - 1) * segW, 2, 0, 2),
		BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 4,
	}, tray)
	UI.Corner(activePill, 6)

	local buttons = {}
	local function selectIndex(idx, fire)
		selectedIdx = math.clamp(idx, 1, n)
		UI.Tween(activePill, TW.Spring, { Position = UDim2.new((selectedIdx - 1) * segW, 2, 0, 2) })
		for i, b in ipairs(buttons) do
			UI.Tween(b, TW.Smooth, { TextColor3 = (i == selectedIdx) and C.Black or C.InkMuted })
		end
		if fire and opts.Callback then task.spawn(opts.Callback, options[selectedIdx], selectedIdx) end
	end

	for i, label in ipairs(options) do
		local b = UI.New("TextButton", {
			Size = UDim2.new(segW, 0, 1, 0), Position = UDim2.new((i - 1) * segW, 0, 0, 0),
			BackgroundTransparency = 1, Text = tostring(label),
			TextColor3 = (i == selectedIdx) and C.Black or C.InkMuted,
			Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false, ZIndex = 5,
		}, tray)
		buttons[i] = b
		b.MouseButton1Click:Connect(function() selectIndex(i, true) end)
	end

	self:_registerItem(row, title .. " " .. table.concat(options, " "))
	return { GetValue = function() return options[selectedIdx] end, SetIndex = function(_, idx, f) selectIndex(idx, f ~= false) end }
end

-- [8] Slider abierto minimalista (sin caja externa ni caja en el número)
function Tab:AddSlider(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local cleanup = self._win.Cleanup
	local minV, maxV, step = opts.Min or 0, opts.Max or 100, opts.Step or 1
	local suffix, desc, title = opts.Suffix or "", opts.Description or "", opts.Title or "Slider"
	local val = math.clamp(opts.Default or minV, minV, maxV)
	local hasDesc = desc ~= ""

	local row = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, hasDesc and 66 or 52), BackgroundTransparency = 1,
		BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Divider(row, true)

	UI.New("TextLabel", {
		Size = UDim2.new(0.70, 0, 0, 16), Position = UDim2.new(0, 8, 0, 8), BackgroundTransparency = 1,
		Text = title, TextColor3 = C.Ink, Font = Enum.Font.GothamMedium, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, row)

	if hasDesc then
		UI.New("TextLabel", {
			Size = UDim2.new(0.70, 0, 0, 12), Position = UDim2.new(0, 8, 0, 26), BackgroundTransparency = 1,
			Text = desc, TextColor3 = C.InkMuted, Font = Enum.Font.Gotham, TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, row)
	end

	local valLbl = UI.New("TextLabel", {
		Size = UDim2.new(0, 72, 0, 16), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8),
		BackgroundTransparency = 1, Text = tostring(val) .. suffix, TextColor3 = C.White,
		Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3,
	}, row)

	local area = UI.New("TextButton", { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.new(0, 8, 1, -24), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 4 }, row)
	local bar = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = C.TrackOff, BorderSizePixel = 0, ZIndex = 3 }, area)
	UI.Corner(bar, "pill")

	local a0 = (maxV > minV) and ((val - minV) / (maxV - minV)) or 0
	local fill = UI.New("Frame", { Size = UDim2.new(a0, 0, 1, 0), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 4 }, bar)
	UI.Corner(fill, "pill")

	local thumb = UI.New("Frame", { Size = UDim2.new(0, 12, 0, 12), Position = UDim2.new(a0, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 5 }, bar)
	UI.Corner(thumb, "pill")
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
		end
	end))

	self:_registerItem(row, title .. " " .. desc)
	return { GetValue = function() return val end, SetValue = function(_, v, f) setVal(v, f ~= false) end }
end

-- [9] Fila abierta con Campo de Texto limpio + Switch
function Tab:AddInputToggle(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local locked, on, title = opts.Locked == true, opts.Default == true, opts.Title or "Valor"

	local row = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.Surface, BackgroundTransparency = 1,
		BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(row, 8)
	UI.Divider(row, true)

	local tLbl = UI.New("TextLabel", {
		Size = UDim2.new(0.42, 0, 1, 0), Position = UDim2.new(0, 8, 0, 0), BackgroundTransparency = 1,
		Text = title, TextColor3 = locked and C.InkDisabled or C.InkSoft, Font = Enum.Font.GothamMedium,
		TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, row)

	local box = UI.New("TextBox", {
		Size = UDim2.new(0.28, 0, 0, 26), Position = UDim2.new(0.44, 0, 0.5, -13), BackgroundColor3 = C.Surface,
		PlaceholderText = opts.Placeholder or "Escribe...", PlaceholderColor3 = C.InkMuted, TextColor3 = C.Ink,
		Font = Enum.Font.GothamMedium, TextSize = 11, Text = opts.DefaultValue and tostring(opts.DefaultValue) or "",
		ClearTextOnFocus = false, TextEditable = not locked, ZIndex = 5,
	}, row)
	UI.Corner(box, 7)

	box.Focused:Connect(function() if not locked then UI.Tween(box, TW.Hover, { BackgroundColor3 = C.SurfaceSoft }) end end)
	box.FocusLost:Connect(function()
		UI.Tween(box, TW.Hover, { BackgroundColor3 = C.Surface })
		if opts.NumbersOnly and box.Text ~= "" then
			local n = tonumber(box.Text)
			if not n then box.Text = "" elseif opts.MaxValue and n > opts.MaxValue then box.Text = tostring(opts.MaxValue) end
		end
		if on and opts.Callback then task.spawn(opts.Callback, true, box.Text) end
	end)

	local track = UI.New("Frame", {
		Size = UDim2.new(0, 38, 0, 20), Position = UDim2.new(1, -8, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = on and C.White or C.TrackOff, BorderSizePixel = 0, ZIndex = 3,
	}, row)
	UI.Corner(track, "pill")
	local knob = UI.New("Frame", {
		Size = UDim2.new(0, 14, 0, 14), Position = on and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = on and C.Black or C.KnobOff, BorderSizePixel = 0, ZIndex = 4,
	}, track)
	UI.Corner(knob, "pill")

	local hit = UI.New("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 4 }, row)

	local function setState(v, fire)
		on = v == true
		UI.Tween(track, TW.Smooth, { BackgroundColor3 = on and C.White or C.TrackOff })
		UI.Tween(knob, TW.Spring, {
			Position = on and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = on and C.Black or C.KnobOff,
		})
		UI.Tween(tLbl, TW.Smooth, { TextColor3 = on and C.White or C.InkSoft })
		if fire and opts.Callback then task.spawn(opts.Callback, on, box.Text) end
	end

	if not locked then
		hit.MouseButton1Click:Connect(function() setState(not on, true) end)
	end

	self:_registerItem(row, title)
	return {
		GetState = function() return on end, SetState = function(_, v, f) setState(v, f ~= false) end,
		GetValue = function() return box.Text end, SetValue = function(_, v) box.Text = tostring(v) end,
	}
end

-- [10] Desplegable abierto y limpio (sin caja externa pesada ni caja en el texto seleccionado)
function Tab:AddDropdown(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local title = opts.Title or "Seleccionar"
	local isOpen, selected = false, nil

	local box = UI.New("Frame", {
		Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.Surface, BackgroundTransparency = 1,
		ClipsDescendants = true, BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(box, 8)
	UI.Divider(box, true)

	local headBtn = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Text = "", ZIndex = 4 }, box)
	UI.New("TextLabel", {
		Size = UDim2.new(0.50, 0, 0, 40), Position = UDim2.new(0, 8, 0, 0), BackgroundTransparency = 1,
		Text = title, TextColor3 = C.Ink, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, box)

	local selLbl = UI.New("TextLabel", {
		Size = UDim2.new(0.38, 0, 0, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 0),
		BackgroundTransparency = 1, Text = "Ninguno", TextColor3 = C.InkMuted, Font = Enum.Font.Gotham,
		TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3,
	}, box)

	local arrow = UI.New("TextLabel", {
		Size = UDim2.new(0, 16, 0, 16), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0, 20),
		BackgroundTransparency = 1, Text = "v", TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold, TextSize = 10, Rotation = 0, ZIndex = 3,
	}, box)

	local scroll = UI.New("ScrollingFrame", {
		Size = UDim2.new(1, -12, 0, 108), Position = UDim2.new(0, 6, 0, 42), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = C.Scroll, CanvasSize = UDim2.new(0, 0, 0, 0), ZIndex = 3,
	}, box)
	local layout = UI.New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 4)
	end)

	local function close()
		isOpen = false
		UI.Tween(box, TW.Smooth, { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 })
		UI.Tween(arrow, TW.Smooth, { Rotation = 0, TextColor3 = C.InkMuted })
	end

	local function populate()
		for _, ch in ipairs(scroll:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
		local items = opts.GetOptions and opts.GetOptions() or (opts.Options or {})
		for idx, item in ipairs(items) do
			local label = type(item) == "table" and (item.Label or tostring(item.Value)) or tostring(item)
			local value = type(item) == "table" and item.Value or item
			local active = (selected == value)

			local opt = UI.New("TextButton", {
				Size = UDim2.new(1, -4, 0, 26), BackgroundColor3 = C.SurfaceSoft,
				BackgroundTransparency = active and 0 or 1, TextColor3 = active and C.White or C.InkSoft,
				Text = (active and "  •  " or "     ") .. label, Font = active and Enum.Font.GothamBold or Enum.Font.Gotham,
				TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = idx, ZIndex = 4,
			}, scroll)
			UI.Corner(opt, 6)

			opt.MouseEnter:Connect(function() if not active then UI.Tween(opt, TW.Hover, { BackgroundTransparency = 0.35, TextColor3 = C.Ink }) end end)
			opt.MouseLeave:Connect(function() if not active then UI.Tween(opt, TW.Hover, { BackgroundTransparency = 1, TextColor3 = C.InkSoft }) end end)
			opt.MouseButton1Click:Connect(function()
				selected = value
				selLbl.Text, selLbl.TextColor3 = label, C.White
				close()
				if opts.Callback then task.spawn(opts.Callback, value, label) end
			end)
		end
	end

	headBtn.MouseEnter:Connect(function() if not isOpen then UI.Tween(box, TW.Hover, { BackgroundTransparency = 0 }) end end)
	headBtn.MouseLeave:Connect(function() if not isOpen then UI.Tween(box, TW.Hover, { BackgroundTransparency = 1 }) end end)
	headBtn.MouseButton1Click:Connect(function()
		isOpen = not isOpen
		if isOpen then
			populate()
			UI.Tween(box, TW.Smooth, { Size = UDim2.new(1, 0, 0, 156), BackgroundTransparency = 0 })
			UI.Tween(arrow, TW.Smooth, { Rotation = 180, TextColor3 = C.White })
		else
			close()
		end
	end)

	self:_registerItem(box, title)
	return { GetSelected = function() return selected end, Close = close }
end

-- ============================================================================
-- CLASE WINDOW (Un solo chasis limpio, plano, sólido y fluido)
-- ============================================================================
local Window = {}
Window.__index = Window

function Window:Notify(opts)
	if self.NotificationsEnabled == false then return end
	opts = opts or {}
	local dur = opts.Duration or 3.2
	local badgeTxt = (opts.Type == "Success" and "OK") or (opts.Type == "Warning" and "!") or (opts.Type == "Error" and "X") or "i"

	self._toastOrder = self._toastOrder + 1
	local card = UI.New("TextButton", {
		Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = C.Surface, BackgroundTransparency = 0,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true, LayoutOrder = self._toastOrder, ZIndex = 20,
	}, self._toastBox)
	UI.Corner(card, 10)
	local sc = UI.New("UIScale", { Scale = 0.88 }, card)

	local iconBox = UI.New("Frame", {
		Size = UDim2.new(0, 22, 0, 22), Position = UDim2.new(0, 12, 0.5, -1), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 21,
	}, card)
	UI.Corner(iconBox, "pill")
	UI.New("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = badgeTxt, TextColor3 = C.Black, Font = Enum.Font.GothamBold, TextSize = 9, ZIndex = 21 }, iconBox)

	UI.New("TextLabel", { Size = UDim2.new(1, -52, 0, 15), Position = UDim2.new(0, 44, 0, 9), BackgroundTransparency = 1, Text = opts.Title or self._title, TextColor3 = C.Ink, Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 }, card)
	UI.New("TextLabel", { Size = UDim2.new(1, -52, 0, 24), Position = UDim2.new(0, 44, 0, 25), BackgroundTransparency = 1, Text = opts.Message or "", TextColor3 = C.InkSoft, Font = Enum.Font.Gotham, TextSize = 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 21 }, card)
	local prog = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = C.White, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 21 }, card)

	local gone = false
	local function dismiss()
		if gone or not card.Parent then return end
		gone = true
		local tw = UI.Tween(sc, TW.Close, { Scale = 0.88 })
		UI.Tween(card, TW.Close, { BackgroundTransparency = 1 })
		tw.Completed:Wait()
		if card.Parent then card:Destroy() end
	end

	card.MouseButton1Click:Connect(dismiss)
	UI.Tween(sc, TW.Spring, { Scale = 1 })
	UI.Tween(prog, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) })
	task.spawn(function() task.wait(dur) dismiss() end)
end

function Window:ShowAlert(message, onConfirm)
	self._modalMsg.Text = message
	self._modalCb = onConfirm
	self._modalOpen = true
	self._backdrop.Visible, self._modal.Visible = true, true
	self._modalScale.Scale = 0.88
	UI.Tween(self._backdrop, TW.Smooth, { BackgroundTransparency = 0.35 })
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
	UI.Tween(self._winScale, TW.Close, { Scale = self._baseScale * 0.86 }).Completed:Wait()
	self.MainFrame.Visible, self._dock.Visible = false, true
	self._dockScale.Scale = 0.01
	UI.Tween(self._dockScale, TW.Spring, { Scale = 1 }).Completed:Wait()
	self._animating = false
end

function Window:SetScale(scaleVal)
	self._baseScale = math.clamp(scaleVal, 0.55, 1.25)
	if not self._minimized then
		UI.Tween(self._winScale, TW.Smooth, { Scale = self._baseScale })
	end
end

function Window:SetOpacity(transparency)
	self.MainFrame.BackgroundTransparency = math.clamp(transparency, 0, 0.35)
end

function Window:Restore()
	if self._animating or not self._minimized then return end
	self._animating, self._minimized = true, false
	UI.Tween(self._dockScale, TW.Close, { Scale = 0.01 }).Completed:Wait()
	self._dock.Visible, self.MainFrame.Visible = false, true
	self._winScale.Scale = self._baseScale * 0.88
	UI.Tween(self._winScale, TW.Spring, { Scale = self._baseScale }).Completed:Wait()
	self._animating = false
end

function Window:Destroy()
	if self._animating then return end
	self._animating = true
	UI.Tween(self._winScale, TW.Close, { Scale = self._baseScale * 0.86 }).Completed:Wait()
	self.Cleanup:DestroyAll()
	self.ScreenGui:Destroy()
end

function Window:_applySearch(query)
	local tab = self._activeTab
	if not tab or not tab._items then return end
	local q = string.lower(query or "")
	for _, entry in ipairs(tab._items) do
		entry.frame.Visible = (q == "") or (string.find(entry.key, q, 1, true) ~= nil)
	end
end

function Window:SelectTab(tab)
	if not tab or tab.Locked or self._activeTab == tab then return end

	if self._activeTab then
		UI.Tween(self._activeTab._btn, TW.Hover, { BackgroundTransparency = 1 })
		UI.Tween(self._activeTab._lbl, TW.Hover, { TextColor3 = C.InkSoft })
		UI.Tween(self._activeTab._bar, TW.Hover, { BackgroundTransparency = 1 })
		if self._activeTab._page then self._activeTab._page.Visible = false end
	end

	self._activeTab = tab
	self._searchBox.Text = ""

	UI.Tween(tab._btn, TW.Smooth, { BackgroundTransparency = 0 })
	UI.Tween(tab._lbl, TW.Smooth, { TextColor3 = C.White })
	UI.Tween(tab._bar, TW.Smooth, { BackgroundTransparency = 0 })

	if tab._page then
		tab._page.Visible = true
		tab._page.CanvasPosition = Vector2.new(0, 0)
		self:_applySearch("")
		tab._layout.Padding = UDim.new(0, 14)
		UI.Tween(tab._layout, TW.Cascade, { Padding = UDim.new(0, 2) })
	end
end

function Window:AddSidebarSection(label)
	self._sbOrder = self._sbOrder + 1
	local wrap = UI.New("Frame", { LayoutOrder = self._sbOrder, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, ZIndex = 2 }, self._tabList)
	UI.New("TextLabel", {
		Size = UDim2.new(1, -12, 1, 0), Position = UDim2.new(0, 10, 0, 6), BackgroundTransparency = 1,
		Text = string.upper(label), TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold,
		TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, wrap)
end

function Window:AddTab(name, opts)
	opts = opts or {}
	local locked = opts.Locked == true
	self._sbOrder = self._sbOrder + 1

	local btn = UI.New("TextButton", {
		LayoutOrder = self._sbOrder, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.SurfaceSoft,
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3,
	}, self._tabList)
	UI.Corner(btn, 7)

	-- Barrita vertical blanca de 2px solo visible en la pestaña activa
	local bar = UI.New("Frame", {
		Size = UDim2.new(0, 2, 0, 14), Position = UDim2.new(0, 4, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.White, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4,
	}, btn)
	UI.Corner(bar, "pill")

	local idleColor = locked and C.InkDisabled or C.InkSoft
	local lbl = UI.New("TextLabel", {
		Size = UDim2.new(1, -22, 1, 0), Position = UDim2.new(0, 14, 0, 0), BackgroundTransparency = 1,
		Text = locked and (name .. "  (Pronto)") or name, TextColor3 = idleColor, Font = Enum.Font.GothamMedium,
		TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, btn)

	local page, pageLayout = nil, nil
	if not locked then
		page = UI.New("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 2, ScrollBarImageColor3 = C.Scroll, CanvasSize = UDim2.new(0, 0, 0, 0), Visible = false, ZIndex = 2,
		}, self._content)
		UI.New("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, page)
		pageLayout = UI.New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, page)
		pageLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			page.CanvasSize = UDim2.new(0, 0, 0, pageLayout.AbsoluteContentSize.Y + 32)
		end)

		local sub = opts.Subtitle or ""
		local hdr = UI.New("Frame", { Size = UDim2.new(1, 0, 0, sub ~= "" and 46 or 30), BackgroundTransparency = 1, LayoutOrder = -10, ZIndex = 2 }, page)
		UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = name, TextColor3 = C.Ink, Font = Enum.Font.GothamBold, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }, hdr)
		if sub ~= "" then
			UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 24), BackgroundTransparency = 1, Text = sub, TextColor3 = C.InkMuted, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }, hdr)
		end
	end

	local tab = setmetatable({
		Name = name, Locked = locked, _win = self, _btn = btn, _lbl = lbl, _bar = bar,
		_page = page, _layout = pageLayout, _order = 0, _items = {},
	}, Tab)

	btn.MouseEnter:Connect(function()
		if not locked and self._activeTab ~= tab then
			UI.Tween(btn, TW.Hover, { BackgroundTransparency = 0.5 })
			UI.Tween(lbl, TW.Hover, { TextColor3 = C.Ink })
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
	local guiName   = opts.GuiName or Config.GuiName
	local toggleKey = (opts.ToggleKey ~= nil) and opts.ToggleKey or Config.ToggleKey
	local closeMsg  = opts.CloseMessage or ("¿Seguro que quieres cerrar " .. title .. "?")

	UI.CleanOld(guiName, { "GxeHub_", "GroxHud_" })
	local cleanup = createCleanup()

	local screenGui = UI.New("ScreenGui", { Name = guiName, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local okMount = UI_CONTAINER and pcall(function() screenGui.Parent = UI_CONTAINER end)
	if not okMount and hasRealPlayer then
		pcall(function() screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui", 5) end)
	end
	pcall(function() screenGui.Destroying:Connect(function() cleanup:DestroyAll() end) end)

	-- Un único contenedor sólido y limpio (sin capas ocultas, sin transparencia, sin bordes)
	local baseScale = UI.ComputeResponsiveScale()
	local main = UI.New("Frame", {
		Name = "MainFrame", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, Config.WindowWidth, 0, Config.WindowHeight), BackgroundColor3 = C.Base,
		BackgroundTransparency = 0, BorderSizePixel = 0, Active = true, ClipsDescendants = true, ZIndex = 1,
	}, screenGui)
	UI.Corner(main, 16)
	local winScale = UI.New("UIScale", { Scale = baseScale * 0.90 }, main)

	-- Cápsula flotante minimizada (sólida, limpia, sin bordes)
	local dock = UI.New("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 126, 0, 36), Position = UDim2.new(0.5, 0, 0.06, 0),
		BackgroundColor3 = C.Base, BackgroundTransparency = 0, BorderSizePixel = 0, Text = "",
		Visible = false, Active = true, AutoButtonColor = false, ZIndex = 8,
	}, screenGui)
	UI.Corner(dock, "pill")
	local dockScale = UI.New("UIScale", { Scale = 0.01 }, dock)

	local dockImg = UI.New("ImageLabel", {
		Size = UDim2.new(0, 22, 0, 22), Position = UDim2.new(0, 7, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.Surface, Image = opts.LogoAssetId or Config.LogoAssetId, ZIndex = 9,
	}, dock)
	UI.Corner(dockImg, "pill")
	UI.New("TextLabel", { Size = UDim2.new(1, -50, 1, 0), Position = UDim2.new(0, 36, 0, 0), BackgroundTransparency = 1, Text = title, TextColor3 = C.Ink, Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9 }, dock)
	local dockDot = UI.New("Frame", { Size = UDim2.new(0, 5, 0, 5), Position = UDim2.new(1, -14, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 9 }, dock)
	UI.Corner(dockDot, "pill")

	dock.MouseEnter:Connect(function() UI.Tween(dockScale, TW.Spring, { Scale = 1.05 }); UI.Tween(dock, TW.Hover, { BackgroundColor3 = C.Surface }) end)
	dock.MouseLeave:Connect(function() UI.Tween(dockScale, TW.Smooth, { Scale = 1 }); UI.Tween(dock, TW.Hover, { BackgroundColor3 = C.Base }) end)

	-- Barra superior ultra-limpia: solo "Gxe Hub" + buscador discreto + botones "-" y "X" sin cajas
	local header = UI.New("Frame", { Size = UDim2.new(1, 0, 0, Config.HeaderHeight), BackgroundTransparency = 1, Active = true, ZIndex = 4 }, main)
	UI.MakeDraggable(main, header, cleanup)

	UI.New("TextLabel", {
		Size = UDim2.new(0, 150, 1, 0), Position = UDim2.new(0, 20, 0, 0), BackgroundTransparency = 1,
		Text = title, TextColor3 = C.Ink, Font = Enum.Font.GothamBold, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
	}, header)

	local searchWrap = UI.New("Frame", {
		Size = UDim2.new(0, 144, 0, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -80, 0.5, 0),
		BackgroundColor3 = C.Surface, BorderSizePixel = 0, ZIndex = 5,
	}, header)
	UI.Corner(searchWrap, "pill")
	local searchBox = UI.New("TextBox", {
		Size = UDim2.new(1, -22, 1, 0), Position = UDim2.new(0, 11, 0, 0), BackgroundTransparency = 1,
		PlaceholderText = "Buscar...", PlaceholderColor3 = C.InkMuted, Text = "", TextColor3 = C.Ink,
		Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 6,
	}, searchWrap)
	searchBox.Focused:Connect(function() UI.Tween(searchWrap, TW.Hover, { BackgroundColor3 = C.SurfaceSoft }) end)
	searchBox.FocusLost:Connect(function() UI.Tween(searchWrap, TW.Hover, { BackgroundColor3 = C.Surface }) end)

	local ctrls = UI.New("Frame", { Size = UDim2.new(0, 62, 1, 0), Position = UDim2.new(1, -72, 0, 0), BackgroundTransparency = 1, ZIndex = 5 }, header)
	UI.New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, ctrls)

	local function mkTopBtn(txt, ord)
		local b = UI.New("TextButton", { Size = UDim2.new(0, 26, 0, 26), BackgroundColor3 = C.SurfaceSoft, BackgroundTransparency = 1, Text = txt, TextColor3 = C.InkMuted, Font = Enum.Font.GothamBold, TextSize = 13, LayoutOrder = ord, AutoButtonColor = false, ZIndex = 5 }, ctrls)
		UI.Corner(b, "pill")
		b.MouseEnter:Connect(function() UI.Tween(b, TW.Hover, { BackgroundTransparency = 0, TextColor3 = C.White }) end)
		b.MouseLeave:Connect(function() UI.Tween(b, TW.Hover, { BackgroundTransparency = 1, TextColor3 = C.InkMuted }) end)
		return b
	end
	local btnMin, btnCls = mkTopBtn("-", 1), mkTopBtn("X", 2)

	-- Líneas finas internas con margen limpio (no tocan los bordes redondeados)
	UI.New("Frame", { Size = UDim2.new(1, -32, 0, 1), Position = UDim2.new(0, 16, 0, Config.HeaderHeight), BackgroundColor3 = C.Divider, BorderSizePixel = 0, ZIndex = 4 }, main)
	UI.New("Frame", { Size = UDim2.new(0, 1, 1, -(Config.HeaderHeight + 24)), Position = UDim2.new(0, Config.RailWidth, 0, Config.HeaderHeight + 12), BackgroundColor3 = C.Divider, BorderSizePixel = 0, ZIndex = 4 }, main)

	-- Panel lateral abierto (transparente, sin fondo separado)
	local rail = UI.New("Frame", { Size = UDim2.new(0, Config.RailWidth, 1, -(Config.HeaderHeight + 1)), Position = UDim2.new(0, 0, 0, Config.HeaderHeight + 1), BackgroundTransparency = 1, ZIndex = 2 }, main)
	local sbScroll = UI.New("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -64), Position = UDim2.new(0, 0, 0, 8), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(0, 0, 0, 0), ZIndex = 2 }, rail)
	local tabList = UI.New("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 2 }, sbScroll)
	UI.New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 2) }, tabList)
	local sbLayout = UI.New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, tabList)
	sbLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		local h = sbLayout.AbsoluteContentSize.Y + 12
		sbScroll.CanvasSize = UDim2.new(0, 0, 0, h)
		tabList.Size = UDim2.new(1, 0, 0, math.max(h, sbScroll.AbsoluteSize.Y))
	end)

	-- Pie de perfil limpio directamente sobre la barra lateral (SIN caja rodeándolo)
	UI.New("Frame", { Size = UDim2.new(1, -24, 0, 1), Position = UDim2.new(0, 12, 1, -54), BackgroundColor3 = C.Divider, BorderSizePixel = 0, ZIndex = 3 }, rail)
	local footer = UI.New("Frame", { Size = UDim2.new(1, -20, 0, 44), Position = UDim2.new(0, 10, 1, -48), BackgroundTransparency = 1, ZIndex = 3 }, rail)

	local avImg = UI.New("ImageLabel", {
		Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(0, 4, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.Surface, Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=60&h=60", ZIndex = 3,
	}, footer)
	UI.Corner(avImg, "pill")

	local function fLbl(y, h, txt, col, font, maxS)
		local l = UI.New("TextLabel", { Size = UDim2.new(1, -42, 0, h), Position = UDim2.new(0, 40, 0, y), BackgroundTransparency = 1, Text = txt, TextColor3 = col, Font = font, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, footer)
		UI.New("UITextSizeConstraint", { MaxTextSize = maxS }, l)
		return l
	end
	fLbl(8, 13, LocalPlayer.DisplayName, C.Ink, Enum.Font.GothamBold, 11)
	local sessLbl = fLbl(23, 11, "00:00", C.InkMuted, Enum.Font.Gotham, 9)

	local tStart = os.time()
	task.spawn(function()
		while not cleanup.isCleaned and sessLbl.Parent do
			sessLbl.Text = UI.FormatTime(os.time() - tStart)
			task.wait(1)
		end
	end)

	-- Área derecha de contenido
	local content = UI.New("Frame", { Size = UDim2.new(1, -(Config.RailWidth + 1), 1, -(Config.HeaderHeight + 1)), Position = UDim2.new(0, Config.RailWidth + 1, 0, Config.HeaderHeight + 1), BackgroundTransparency = 1, ZIndex = 2 }, main)

	-- Modal de confirmación minimalista sin bordes
	local backdrop = UI.New("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.Black, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 9 }, main)
	UI.Corner(backdrop, 16)
	local modal = UI.New("Frame", { Size = UDim2.new(0, 286, 0, 140), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.Surface, BorderSizePixel = 0, Visible = false, ClipsDescendants = true, ZIndex = 10 }, main)
	UI.Corner(modal, 14)
	local modalScale = UI.New("UIScale", { Scale = 0.88 }, modal)

	UI.New("TextLabel", { Size = UDim2.new(1, -36, 0, 22), Position = UDim2.new(0, 18, 0, 16), BackgroundTransparency = 1, Text = "Confirmar cierre", TextColor3 = C.Ink, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11 }, modal)
	local modalMsg = UI.New("TextLabel", { Size = UDim2.new(1, -36, 0, 38), Position = UDim2.new(0, 18, 0, 40), BackgroundTransparency = 1, Text = "¿Estás seguro?", TextColor3 = C.InkSoft, Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 11 }, modal)

	local btnCnc = UI.New("TextButton", { Size = UDim2.new(0, 118, 0, 32), Position = UDim2.new(0, 18, 1, -46), BackgroundColor3 = C.SurfaceSoft, TextColor3 = C.InkSoft, Text = "Cancelar", Font = Enum.Font.GothamMedium, TextSize = 11, AutoButtonColor = false, ZIndex = 11 }, modal)
	UI.Corner(btnCnc, 8)
	local btnCnf = UI.New("TextButton", { Size = UDim2.new(0, 118, 0, 32), Position = UDim2.new(1, -136, 1, -46), BackgroundColor3 = C.White, TextColor3 = C.Black, Text = "Cerrar", Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false, ZIndex = 11 }, modal)
	UI.Corner(btnCnf, 8)

	local toastBox = UI.New("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.new(0, 270, 1, -32), BackgroundTransparency = 1, ZIndex = 20 }, screenGui)
	UI.New("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, toastBox)

	local self = setmetatable({
		ScreenGui = screenGui, MainFrame = main, Cleanup = cleanup, NotificationsEnabled = true,
		_title = title, _winScale = winScale, _baseScale = baseScale,
		_dock = dock, _dockScale = dockScale, _searchBox = searchBox,
		_backdrop = backdrop, _modal = modal, _modalScale = modalScale, _modalMsg = modalMsg,
		_tabList = tabList, _content = content, _toastBox = toastBox,
		_sbOrder = 0, _toastOrder = 0, _animating = false, _minimized = false, _modalOpen = false,
	}, Window)

	searchBox:GetPropertyChangedSignal("Text"):Connect(function() self:_applySearch(searchBox.Text) end)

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

	UI.Tween(winScale, TW.Spring, { Scale = baseScale })
	return self
end

-- ============================================================================
-- 6. ZONA DE TRABAJO — GXE HUB COMPANION SUITE (Datos en vivo, Timers y Atlas)
-- ============================================================================
-- Todas las utilidades de esta sección son 100% de lectura/información visual,
-- temporizadores locales, brújula informativa y rendimiento (sin tocar remotes).

-- Helpers seguros de lectura de datos y formato
local function formatNum(n)
	n = tonumber(n)
	if not n then return "0" end
	local abs = math.abs(n)
	if abs < 1000 then return tostring(math.floor(n)) end
	local suf = { "", "K", "M", "B", "T" }
	local idx = math.min(math.floor(math.log10(abs) / 3) + 1, #suf)
	return string.format("%.1f%s", n / (10 ^ ((idx - 1) * 3)), suf[idx])
end

local function formatHMS(sec)
	sec = math.max(0, math.floor(sec))
	local h = math.floor(sec / 3600)
	local m = math.floor((sec % 3600) / 60)
	local s = sec % 60
	if h > 0 then
		return string.format("%02d:%02d:%02d", h, m, s)
	end
	return string.format("%02d:%02d", m, s)
end

local function readChildVal(parent, name, fallback)
	if not parent then return fallback end
	local ok, val = pcall(function()
		local c = parent:FindFirstChild(name)
		return c and c.Value
	end)
	if ok and val ~= nil and val ~= "" then return val end
	return fallback
end

local function readAttr(obj, name, fallback)
	if not obj then return fallback end
	local ok, val = pcall(function() return obj:GetAttribute(name) end)
	if ok and val ~= nil and val ~= "" then return val end
	return fallback
end

local function getPlayerPos(plr)
	local ok, pos = pcall(function()
		local ch = plr and plr.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		return hrp and hrp.Position
	end)
	return ok and pos or nil
end

local function getCompassText(fromPos, toPos)
	if not fromPos or not toPos then return "Posición no disponible" end
	local dx, dz = toPos.X - fromPos.X, toPos.Z - fromPos.Z
	local dist = math.floor((toPos - fromPos).Magnitude)
	local deg = (math.deg(math.atan2(dx, -dz)) + 360) % 360
	local dirs = { "N", "NE", "E", "SE", "S", "SO", "O", "NO" }
	local dir = dirs[(math.floor((deg + 22.5) / 45) % 8) + 1]
	return string.format("%d studs  |  Dirección: %s", dist, dir)
end

-- Datos de referencia del mapa Sea 1 (extraídos de _WorldOrigin.Locations y NPCs)
local SEA1_ISLANDS = {
	{ Name = "Pirate Starter",   Pos = Vector3.new(1014.5, 15.8, 1462.9) },
	{ Name = "Marine Starter",   Pos = Vector3.new(-2921.1, -10.8, 2111.8) },
	{ Name = "Jungle",           Pos = Vector3.new(-1516.1, -3.8, -130.3) },
	{ Name = "Pirate Village",   Pos = Vector3.new(-1133.2, -3.8, 4199.1) },
	{ Name = "Middle Town",      Pos = Vector3.new(-826.5, -3.8, 1613.3) },
	{ Name = "Desert",           Pos = Vector3.new(1066.8, -13.8, 4430.1) },
	{ Name = "Frozen Village",   Pos = Vector3.new(1276.8, -13.8, -1472.9) },
	{ Name = "Marine Fortress",  Pos = Vector3.new(-4935.2, -13.8, 4318.1) },
	{ Name = "Skylands (Bajo)",  Pos = Vector3.new(-5024.2, 794.4, -639.7) },
	{ Name = "Skylands (Medio)", Pos = Vector3.new(-4248.4, 1102.2, -369.5) },
	{ Name = "Skylands (Alto)",  Pos = Vector3.new(-6774.6, 5719.2, 1237.1) },
	{ Name = "Prison",           Pos = Vector3.new(5277.8, -13.8, 743.1) },
	{ Name = "Colosseum",        Pos = Vector3.new(-1666.2, -13.8, -3241.9) },
	{ Name = "Magma Village",    Pos = Vector3.new(-5528.2, -13.8, 8691.1) },
	{ Name = "Whirlpool",        Pos = Vector3.new(4078.9, -13.8, -1814.9) },
	{ Name = "Underwater City",  Pos = Vector3.new(61379.8, -13.8, 1221.8) },
	{ Name = "Fountain City",    Pos = Vector3.new(5657.1, -13.8, 4418.7) },
	{ Name = "Sewers",           Pos = Vector3.new(-196.8, -545.6, 106.8) },
}

local SEA1_NPCS = {
	{ Name = "Blox Fruit Gacha (Zioles)", Zone = "Jungle",          Cat = "Gacha",   Pos = Vector3.new(-1476.7, 69.6, 41.0) },
	{ Name = "Blox Fruit Dealer",         Zone = "Marine Starter",  Cat = "Tienda",  Pos = Vector3.new(-2515.2, 1.6, 2084.0) },
	{ Name = "Ability Teacher",           Zone = "Frozen Village",  Cat = "Maestro", Pos = Vector3.new(1445.5, 19.9, -1404.3) },
	{ Name = "Dark Step Teacher",         Zone = "Pirate Village",  Cat = "Maestro", Pos = Vector3.new(-990.7, 23.6, 4025.7) },
	{ Name = "Water Kung-fu Teacher",     Zone = "Underwater City", Cat = "Maestro", Pos = Vector3.new(61715.2, 48.5, 871.9) },
	{ Name = "Instinct Teacher",          Zone = "Skylands (Alto)", Cat = "Maestro", Pos = Vector3.new(-7374.4, 5788.7, 383.2) },
	{ Name = "Blacksmith",                Zone = "Pirate Village",  Cat = "Mejora",  Pos = Vector3.new(-1049.4, 23.6, 4007.7) },
	{ Name = "Aura Editor",               Zone = "Middle Town",     Cat = "Visual",  Pos = Vector3.new(-1043.4, 6.5, 1792.2) },
	{ Name = "Remove Blox Fruit",         Zone = "Prison",          Cat = "Util",    Pos = Vector3.new(5262.8, 343.7, 766.7) },
	{ Name = "Master Sword Dealer",       Zone = "Skylands",        Cat = "Tienda",  Pos = Vector3.new(-4913.7, 923.7, -804.5) },
	{ Name = "Advanced Weapon Dealer",    Zone = "Marine Fortress", Cat = "Tienda",  Pos = Vector3.new(-4687.0, 2.2, 4070.4) },
	{ Name = "Weapon Dealer",             Zone = "Middle Town",     Cat = "Tienda",  Pos = Vector3.new(-628.8, 1.3, 1512.5) },
	{ Name = "Sword Dealer",              Zone = "Marine Starter",  Cat = "Tienda",  Pos = Vector3.new(-2511.4, 1.6, 2046.0) },
	{ Name = "Bandit Quest Giver",        Zone = "Pirate Starter",  Cat = "Misión",  Pos = Vector3.new(1051.8, 11.0, 1557.7) },
	{ Name = "Adventurer (Jungle)",       Zone = "Jungle",          Cat = "Misión",  Pos = Vector3.new(-1679.8, 46.4, 175.6) },
	{ Name = "Pirate Adventurer",         Zone = "Pirate Village",  Cat = "Misión",  Pos = Vector3.new(-1151.6, 13.6, 3863.1) },
	{ Name = "Desert Adventurer",         Zone = "Desert",          Cat = "Misión",  Pos = Vector3.new(922.3, 2.2, 4202.4) },
	{ Name = "Colosseum Quest Giver",     Zone = "Colosseum",       Cat = "Misión",  Pos = Vector3.new(-1342.3, 8.8, -2928.6) },
	{ Name = "Sky Adventurer",            Zone = "Skylands",        Cat = "Misión",  Pos = Vector3.new(-5406.3, 407.1, -694.0) },
	{ Name = "Sky Quest Giver 2",         Zone = "Skylands (Alto)", Cat = "Misión",  Pos = Vector3.new(-7033.1, 5588.2, 1353.1) },
	{ Name = "Jail Keeper / Head Jailer", Zone = "Prison",          Cat = "Misión",  Pos = Vector3.new(5320.7, 15.9, 856.3) },
	{ Name = "The Mayor",                 Zone = "Magma Village",   Cat = "Misión",  Pos = Vector3.new(-5308.9, 14.8, 8482.7) },
	{ Name = "Freezeburg Quest Giver",    Zone = "Fountain City",   Cat = "Misión",  Pos = Vector3.new(5263.5, 72.6, 4087.6) },
	{ Name = "Experienced Captain",       Zone = "Middle Town",     Cat = "Sea 2",   Pos = Vector3.new(-1130.2, 5.4, 1716.7) },
	{ Name = "Military Detective",        Zone = "Prison",          Cat = "Sea 2",   Pos = Vector3.new(4875.6, 6.9, 715.2) },
	{ Name = "Rich Man (Saber Quest)",    Zone = "Pirate Village",  Cat = "Puzzle",  Pos = Vector3.new(-939.3, 23.6, 4114.8) },
	{ Name = "Fisherman",                 Zone = "Frozen Village",  Cat = "Pesca",   Pos = Vector3.new(1065.1, 3.1, -1083.5) },
	{ Name = "Angler",                    Zone = "Skylands",        Cat = "Pesca",   Pos = Vector3.new(-4628.0, 0.4, -565.0) },
}

local SEA1_BOSSES = {
	{ Name = "The Gorilla King (Lv 25)",  Zone = "Jungle",          Pos = Vector3.new(-1516.1, -3.8, -130.3) },
	{ Name = "Bobby / Pirate (Lv 55)",    Zone = "Pirate Village",  Pos = Vector3.new(-1133.2, -3.8, 4199.1) },
	{ Name = "The Saw (Lv 100)",          Zone = "Middle Town",     Pos = Vector3.new(-773.4, 13.2, 1604.9) },
	{ Name = "Yeti (Lv 110)",             Zone = "Frozen Village",  Pos = Vector3.new(1276.8, -13.8, -1472.9) },
	{ Name = "Mob Leader (Lv 120)",       Zone = "Pirate Village",  Pos = Vector3.new(-2850.0, 7.0, 5350.0) },
	{ Name = "Vice Admiral (Lv 130)",     Zone = "Marine Fortress", Pos = Vector3.new(-4935.2, -13.8, 4318.1) },
	{ Name = "Saber Expert (Lv 200)",     Zone = "Jungle",          Pos = Vector3.new(-1400.0, 30.0, 20.0) },
	{ Name = "Warden / Swan (Lv 220+)",   Zone = "Prison",          Pos = Vector3.new(5277.8, -13.8, 743.1) },
	{ Name = "Magma Admiral (Lv 350)",    Zone = "Magma Village",   Pos = Vector3.new(-5528.2, -13.8, 8691.1) },
	{ Name = "Fishman Lord (Lv 425)",     Zone = "Underwater City", Pos = Vector3.new(61379.8, -13.8, 1221.8) },
	{ Name = "Wysper (Lv 500)",           Zone = "Skylands",        Pos = Vector3.new(-5024.2, 794.4, -639.7) },
	{ Name = "Thunder God (Lv 575)",      Zone = "Skylands (Alto)", Pos = Vector3.new(-6774.6, 5719.2, 1237.1) },
	{ Name = "Cyborg (Lv 675)",           Zone = "Fountain City",   Pos = Vector3.new(5657.1, -13.8, 4418.7) },
	{ Name = "Greybeard (Raid Boss)",     Zone = "Marine Fortress", Pos = Vector3.new(-4953.1, 18.9, 4159.8) },
}

-- Guía automática de nivel para Sea 1 (Lv 1 a 700)
local SEA1_PROGRESSION = {
	{ Min = 1,   Max = 14,  Island = "Pirate / Marine Starter", Enemy = "Bandits / Trainees" },
	{ Min = 15,  Max = 29,  Island = "Jungle",                  Enemy = "Monkeys / Gorillas / Gorilla King" },
	{ Min = 30,  Max = 59,  Island = "Pirate Village",          Enemy = "Pirates / Brutes / Bobby" },
	{ Min = 60,  Max = 89,  Island = "Desert",                  Enemy = "Desert Bandits / Officers" },
	{ Min = 90,  Max = 119, Island = "Frozen Village",          Enemy = "Snow Bandits / Snowmen / Yeti" },
	{ Min = 120, Max = 149, Island = "Marine Fortress",         Enemy = "Chief Petty Officers / Vice Admiral" },
	{ Min = 150, Max = 189, Island = "Skylands (Bajo)",         Enemy = "Sky Bandits / Dark Masters" },
	{ Min = 190, Max = 249, Island = "Prison",                  Enemy = "Prisoners / Warden / Chief Warden / Swan" },
	{ Min = 250, Max = 299, Island = "Colosseum",               Enemy = "Toga Warriors / Gladiators" },
	{ Min = 300, Max = 374, Island = "Magma Village",           Enemy = "Military Soldiers / Spies / Magma Admiral" },
	{ Min = 375, Max = 449, Island = "Underwater City",         Enemy = "Fishman Warriors / Commandos / Fishman Lord" },
	{ Min = 450, Max = 524, Island = "Skylands (Upper)",        Enemy = "God's Guards / Shandas / Wysper" },
	{ Min = 525, Max = 624, Island = "Skylands (Alto)",         Enemy = "Royal Squad / Royal Soldiers / Thunder God" },
	{ Min = 625, Max = 699, Island = "Fountain City",           Enemy = "Galley Pirates / Captains / Cyborg" },
	{ Min = 700, Max = 99999, Island = "Listo para Sea 2",      Enemy = "Habla con Military Detective en Prison" },
}

local function getProgressionForLevel(lv)
	lv = tonumber(lv) or 1
	for _, g in ipairs(SEA1_PROGRESSION) do
		if lv >= g.Min and lv <= g.Max then return g end
	end
	return SEA1_PROGRESSION[1]
end

-- ============================================================================
-- CREACIÓN DE LA VENTANA Y PESTAÑAS
-- ============================================================================
local hub = GxeUI.CreateWindow({
	Title        = "Gxe Hub",
	LogoAssetId  = Config.LogoAssetId,
	ToggleKey    = Enum.KeyCode.RightControl,
	CloseMessage = "¿Seguro que quieres cerrar Gxe Hub?",
})

hub:AddSidebarSection("Principal")
local tabInicio  = hub:AddTab("Inicio",  { Subtitle = "Resumen de tu perfil y guía por nivel" })
local tabStats   = hub:AddTab("Stats",   { Subtitle = "Atributos, armas, maestría y pesca" })
local tabTimers  = hub:AddTab("Timers",  { Subtitle = "Contadores y notificaciones automáticas" })

hub:AddSidebarSection("Exploración")
local tabAtlas   = hub:AddTab("Atlas",   { Subtitle = "Distancias, brújula, NPCs y bosses (Sea 1)" })
local tabSala    = hub:AddTab("Sala",    { Subtitle = "Jugadores activos, equipos y top de sala" })

hub:AddSidebarSection("Sistema")
local tabSistema = hub:AddTab("Sistema", { Subtitle = "FPS, Ping, escala del HUD y créditos" })

-- ----------------------------------------------------------------------------
-- PESTAÑA 1: INICIO
-- ----------------------------------------------------------------------------
local summary = tabInicio:AddSummary({
	Title    = LocalPlayer.DisplayName,
	Subtitle = "@" .. LocalPlayer.Name,
	Stats = {
		{ Label = "NIVEL", Value = "---" },
		{ Label = "BELI",  Value = "---" },
		{ Label = "ZONA",  Value = "---" },
	},
})

tabInicio:AddSectionTitle("Resumen de Cuenta")
local lblRecursos = tabInicio:AddLabel("Bounty: ---  |  Fragments: ---  |  Puntos: ---")
local lblPerfil   = tabInicio:AddLabel("Raza: ---  |  Fruta: Ninguna  |  Equipo: ---")
local lblSpawn    = tabInicio:AddLabel("Spawn: ---  |  Último: ---")

tabInicio:AddSectionTitle("Recomendación por tu Nivel (Sea 1)")
local lblGuiaIsla = tabInicio:AddLabel("Isla sugerida: ---")
local lblGuiaMob  = tabInicio:AddLabel("Enemigos / Meta: ---")

tabInicio:AddSectionTitle("Acciones Rápidas")
tabInicio:AddButton({
	Title = "Copiar Resumen del Perfil",
	Description = "Copia tu nivel, Beli, Bounty y zona al portapapeles",
	Badge = "COPY",
	Callback = function()
		local data = hasRealPlayer and LocalPlayer:FindFirstChild("Data") or nil
		local ls = hasRealPlayer and LocalPlayer:FindFirstChild("leaderstats") or nil
		local txt = string.format(
			"[Gxe Hub] %s (@%s) | Lv: %s | Beli: %s | Bounty: %s | Zona: %s",
			LocalPlayer.DisplayName, LocalPlayer.Name,
			tostring(readChildVal(data, "Level", 1)),
			formatNum(readChildVal(data, "Beli", 0)),
			formatNum(readChildVal(ls, "Bounty/Honor", 0)),
			tostring(readAttr(LocalPlayer, "CurrentLocation", "Desconocida"))
		)
		if type(setclipboard) == "function" then
			pcall(setclipboard, txt)
			hub:Notify({ Title = "Copiado", Message = "Resumen copiado al portapapeles.", Type = "Success", Duration = 2.5 })
		else
			print(txt)
			hub:Notify({ Title = "Resumen", Message = "Impreso en consola (F9).", Type = "Info", Duration = 2.5 })
		end
	end,
})

tabInicio:AddButton({
	Title = "Probar Notificación",
	Description = "Verifica que los avisos flotantes estén activos",
	Badge = "TEST",
	Callback = function()
		hub:Notify({ Title = "Gxe Hub", Message = "Notificaciones funcionando correctamente.", Type = "Success", Duration = 2.8 })
	end,
})

-- ----------------------------------------------------------------------------
-- PESTAÑA 2: STATS Y MAESTRÍA
-- ----------------------------------------------------------------------------
tabStats:AddSectionTitle("Atributos en Vivo")
local lblMelee   = tabStats:AddLabel("Melee: ---")
local lblDefense = tabStats:AddLabel("Defense: ---")
local lblSword   = tabStats:AddLabel("Sword: ---")
local lblGun     = tabStats:AddLabel("Gun: ---")
local lblFruit   = tabStats:AddLabel("Demon Fruit: ---")
local lblExtras  = tabStats:AddLabel("Puntos libres: ---  |  Refunds: ---  |  Race Rerolls: ---")

tabStats:AddSectionTitle("Armas y Estilos (Maestría)")
local lblWeaponInfo = tabStats:AddLabel("Selecciona o actualiza para ver maestría de tu mochila.")

local function getBackpackTools()
	local list = {}
	if not hasRealPlayer then return list end
	local function scan(container)
		if not container then return end
		for _, tool in ipairs(container:GetChildren()) do
			if tool:IsA("Tool") and not readAttr(tool, "ConsoleTool", false) then
				local wType = readAttr(tool, "WeaponType", "")
				local lv = readChildVal(tool, "Level", readAttr(tool, "Level", nil))
				local exp = readChildVal(tool, "Exp", readAttr(tool, "Exp", 0))
				local tag = (wType ~= "" and ("[" .. tostring(wType) .. "] ") or "") .. tool.Name
				table.insert(list, {
					Label = tag,
					Value = { name = tool.Name, wType = wType ~= "" and wType or "Item", lv = lv or 0, exp = exp or 0 },
				})
			end
		end
	end
	pcall(function()
		scan(LocalPlayer.Character)
		scan(LocalPlayer:FindFirstChild("Backpack"))
	end)
	return list
end

tabStats:AddDropdown({
	Title = "Inspeccionar Arma / Estilo",
	GetOptions = getBackpackTools,
	Callback = function(info)
		lblWeaponInfo:SetText(string.format("%s (%s)  |  Maestría Lv %s  |  Exp: %s", info.name, info.wType, tostring(info.lv), formatNum(info.exp)))
	end,
})

tabStats:AddSectionTitle("Pesca y Eventos del Mar")
local lblSeaEvents = tabStats:AddLabel("Sea Events completados: ---")
local lblFishing   = tabStats:AddLabel("Días pescados: ---  |  Capturados: ---  |  Cofres: ---")

-- ----------------------------------------------------------------------------
-- PESTAÑA 3: TIMERS Y ALERTAS AUTOMÁTICAS
-- ----------------------------------------------------------------------------
tabTimers:AddSectionTitle("Blox Fruit Gacha (2 Horas)")
local lblGachaCost = tabTimers:AddLabel("Costo estimado: calculando...")
local lblGachaTime = tabTimers:AddLabel("Estado Gacha: Listo para iniciar")

local gachaEndTime = nil
local gachaWarned5m = false

tabTimers:AddButton({
	Title = "Iniciar / Reiniciar Timer Gacha (2h)",
	Description = "Te avisará 5 min antes y exactamente cuando se cumplan las 2 horas",
	Badge = "2H",
	Callback = function()
		gachaEndTime = os.time() + 7200
		gachaWarned5m = false
		hub:Notify({ Title = "Timer Gacha", Message = "Cuenta atrás de 2 horas iniciada.", Type = "Success", Duration = 2.8 })
	end,
})

tabTimers:AddButton({
	Title = "Detener Timer Gacha",
	Description = "Cancela la cuenta atrás actual del Gacha",
	Callback = function()
		gachaEndTime = nil
		lblGachaTime:SetText("Estado Gacha: Detenido")
	end,
})

tabTimers:AddSectionTitle("Stock del Blox Fruit Dealer (4 Horas)")
local lblStockTime = tabTimers:AddLabel("Próxima rotación de Stock: ---")
local stockAlertOn = true
local lastStockWarnCycle = -1
local lastStockDoneCycle = -1

tabTimers:AddToggle({
	Title = "Notificar Rotación de Stock",
	Description = "Avisa 5 minutos antes y al rotar el Blox Fruit Dealer",
	Default = true,
	Callback = function(v) stockAlertOn = v end,
})

tabTimers:AddSectionTitle("Recordatorio de Exploración (Reloj de Sesión)")
local lblSessionCycle = tabTimers:AddLabel("Siguiente recordatorio: 60:00")
local cycleMinutes = 60
local cycleStart = os.time()
local cycleAlertOn = false

tabTimers:AddSegmented({
	Title = "Intervalo del Recordatorio",
	Options = { "60 min", "45 min" },
	Default = 1,
	Callback = function(_, idx)
		cycleMinutes = (idx == 2) and 45 or 60
		cycleStart = os.time()
		hub:Notify({ Title = "Recordatorio", Message = "Intervalo ajustado a " .. cycleMinutes .. " min.", Type = "Info", Duration = 2.2 })
	end,
})

tabTimers:AddToggle({
	Title = "Activar Recordatorio Periódico",
	Description = "Aviso visual cada 60 o 45 min para revisar islas (reloj local)",
	Default = false,
	Callback = function(v)
		cycleAlertOn = v
		if v then cycleStart = os.time() end
	end,
})

tabTimers:AddButton({
	Title = "Reiniciar Ciclo Ahora",
	Description = "Vuelve el contador de exploración a cero",
	Callback = function()
		cycleStart = os.time()
		hub:Notify({ Title = "Ciclo Reiniciado", Message = "Nuevo conteo de " .. cycleMinutes .. " min.", Type = "Info", Duration = 2 })
	end,
})

tabTimers:AddSectionTitle("Alarma Personalizada")
local customMinutes = 15
local customEndTime = nil
local customLabelText = "Alarma personalizada"
local lblCustomAlarm = tabTimers:AddLabel("Alarma: Inactiva")

tabTimers:AddSlider({
	Title = "Duración de Alarma",
	Description = "Elige cuántos minutos esperar antes de recibir la notificación",
	Min = 1, Max = 120, Default = 15, Step = 1, Suffix = " min",
	Callback = function(v) customMinutes = v end,
})

local customAlarmCtrl
customAlarmCtrl = tabTimers:AddInputToggle({
	Title = "Nombre / Activar",
	Placeholder = "Ej: Revisar tienda",
	Default = false,
	Callback = function(on, txt)
		if on then
			customLabelText = (txt ~= "" and txt) or "Alarma personalizada"
			customEndTime = os.time() + (customMinutes * 60)
			hub:Notify({ Title = "Alarma Activa", Message = customLabelText .. " en " .. customMinutes .. " min.", Type = "Success", Duration = 2.5 })
		else
			customEndTime = nil
			lblCustomAlarm:SetText("Alarma: Inactiva")
		end
	end,
})

-- ----------------------------------------------------------------------------
-- PESTAÑA 4: ATLAS SEA 1 (Distancias, Brújula, NPCs y Bosses)
-- ----------------------------------------------------------------------------
tabAtlas:AddSectionTitle("Tu Posición Actual")
local lblMyCoords = tabAtlas:AddLabel("Isla: ---  |  Pos: (---, ---, ---)")

tabAtlas:AddSectionTitle("Brújula y Distancia a Islas (Sea 1)")
local selectedIsland = SEA1_ISLANDS[3] -- Jungle por defecto
local lblIslandDist = tabAtlas:AddLabel("Jungle: calculando...")

local islandOptions = {}
for _, isl in ipairs(SEA1_ISLANDS) do
	table.insert(islandOptions, { Label = isl.Name, Value = isl })
end

tabAtlas:AddDropdown({
	Title = "Elegir Isla de Destino",
	Options = islandOptions,
	Callback = function(isl)
		selectedIsland = isl
		local pos = getPlayerPos(LocalPlayer)
		lblIslandDist:SetText(isl.Name .. "  |  " .. getCompassText(pos, isl.Pos))
	end,
})

tabAtlas:AddSectionTitle("Directorio de NPCs Clave (Maestros, Tiendas, Misiones)")
local selectedNpc = SEA1_NPCS[1]
local lblNpcDist = tabAtlas:AddLabel("NPC: selecciona uno para ver zona y brújula")

local npcOptions = {}
for _, npc in ipairs(SEA1_NPCS) do
	table.insert(npcOptions, { Label = "[" .. npc.Cat .. "] " .. npc.Name, Value = npc })
end

tabAtlas:AddDropdown({
	Title = "Buscar NPC de Sea 1",
	Options = npcOptions,
	Callback = function(npc)
		selectedNpc = npc
		local pos = getPlayerPos(LocalPlayer)
		lblNpcDist:SetText(npc.Zone .. "  |  " .. getCompassText(pos, npc.Pos))
	end,
})

tabAtlas:AddSectionTitle("Guía de Bosses (Sea 1)")
local selectedBoss = SEA1_BOSSES[1]
local lblBossDist = tabAtlas:AddLabel("Boss: selecciona uno para ver ubicación y distancia")

local bossOptions = {}
for _, b in ipairs(SEA1_BOSSES) do
	table.insert(bossOptions, { Label = b.Name, Value = b })
end

tabAtlas:AddDropdown({
	Title = "Consultar Boss",
	Options = bossOptions,
	Callback = function(b)
		selectedBoss = b
		local pos = getPlayerPos(LocalPlayer)
		lblBossDist:SetText(b.Zone .. "  |  " .. getCompassText(pos, b.Pos))
	end,
})

-- ----------------------------------------------------------------------------
-- PESTAÑA 5: SALA E INSPECTOR DE JUGADORES
-- ----------------------------------------------------------------------------
tabSala:AddSectionTitle("Resumen del Servidor")
local lblServerCount = tabSala:AddLabel("Jugadores: ---  |  Piratas: ---  |  Marines: ---")

tabSala:AddSectionTitle("Inspector de Jugador")
local inspectedPlayerName = nil
local lblInspBasic = tabSala:AddLabel("Elige un jugador para ver sus datos públicos.")
local lblInspStats = tabSala:AddLabel("Nivel: ---  |  Bounty: ---  |  Raza: ---")
local lblInspLoc   = tabSala:AddLabel("Zona: ---  |  Distancia: ---")

tabSala:AddDropdown({
	Title = "Seleccionar Jugador",
	GetOptions = function()
		local list = {}
		for _, p in ipairs(Players:GetPlayers()) do
			table.insert(list, { Label = p.DisplayName .. " (@" .. p.Name .. ")", Value = p.Name })
		end
		return list
	end,
	Callback = function(name)
		inspectedPlayerName = name
	end,
})

tabSala:AddSectionTitle("Top 3 de la Sala")
local lblTop1 = tabSala:AddLabel("#1  ---")
local lblTop2 = tabSala:AddLabel("#2  ---")
local lblTop3 = tabSala:AddLabel("#3  ---")

local function refreshTopPlayers()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local d = p:FindFirstChild("Data")
		local ls = p:FindFirstChild("leaderstats")
		table.insert(list, {
			name = p.DisplayName,
			lv = tonumber(readChildVal(d, "Level", 0)) or 0,
			bounty = tonumber(readChildVal(ls, "Bounty/Honor", 0)) or 0,
		})
	end
	table.sort(list, function(a, b)
		if a.lv ~= b.lv then return a.lv > b.lv end
		return a.bounty > b.bounty
	end)
	local targets = { lblTop1, lblTop2, lblTop3 }
	for i = 1, 3 do
		local row = list[i]
		if row then
			targets[i]:SetText(string.format("#%d  %s  |  Lv %d  |  Bounty %s", i, row.name, row.lv, formatNum(row.bounty)))
		else
			targets[i]:SetText("#" .. i .. "  ---")
		end
	end
end

tabSala:AddButton({
	Title = "Actualizar Ranking de Sala",
	Description = "Ordena a los jugadores actuales por Nivel y Bounty",
	Badge = "TOP",
	Callback = function()
		refreshTopPlayers()
		hub:Notify({ Title = "Ranking", Message = "Top 3 de la sala actualizado.", Type = "Info", Duration = 2 })
	end,
})

-- ----------------------------------------------------------------------------
-- PESTAÑA 6: SISTEMA (FPS, PING, ESCALA Y CRÉDITOS)
-- ----------------------------------------------------------------------------
tabSistema:AddSectionTitle("Rendimiento en Tiempo Real")
local lblPerf = tabSistema:AddLabel("FPS: ---  |  Ping: --- ms")

tabSistema:AddSectionTitle("Preferencias del HUD")
tabSistema:AddToggle({
	Title = "Notificaciones Flotantes",
	Description = "Activa o silencia las alertas emergentes de Gxe Hub",
	Default = true,
	Callback = function(v) hub.NotificationsEnabled = v end,
})

tabSistema:AddSlider({
	Title = "Escala del HUD",
	Description = "Ajusta el tamaño perfecto para tu pantalla de celular o PC",
	Min = 65, Max = 115, Default = math.floor(UI.ComputeResponsiveScale() * 100), Step = 5, Suffix = "%",
	Callback = function(pct) hub:SetScale(pct / 100) end,
})

tabSistema:AddSegmented({
	Title = "Fondo de la Ventana",
	Options = { "Sólido", "95%", "90%" },
	Default = 1,
	Callback = function(_, idx)
		local t = (idx == 1 and 0) or (idx == 2 and 0.05) or 0.10
		hub:SetOpacity(t)
	end,
})

tabSistema:AddSectionTitle("Acerca de")
tabSistema:AddLabel("Gxe Hub v4.1 — Minimalist Monochrome Companion")
tabSistema:AddLabel("Autor: Lianh  |  Atajo PC: RightControl")

-- ============================================================================
-- BUCLE CENTRAL EN VIVO (Actualiza métricas, brújula, FPS, Ping y Timers)
-- ============================================================================
-- Contador de FPS limpio conectado a RenderStepped y registrado en Cleanup
local fpsValue, frameCount, lastFpsTick = 60, 0, os.clock()
hub.Cleanup:Add(RunService.RenderStepped:Connect(function()
	frameCount = frameCount + 1
	local now = os.clock()
	if (now - lastFpsTick) >= 0.5 then
		fpsValue = math.floor(frameCount / (now - lastFpsTick) + 0.5)
		frameCount = 0
		lastFpsTick = now
	end
end))

task.spawn(function()
	refreshTopPlayers()
	while not hub.Cleanup.isCleaned do
		pcall(function()
			-- 1. Datos de LocalPlayer
			local data = hasRealPlayer and LocalPlayer:FindFirstChild("Data") or nil
			local ls   = hasRealPlayer and LocalPlayer:FindFirstChild("leaderstats") or nil
			local lv   = tonumber(readChildVal(data, "Level", 1)) or 1
			local beli = tonumber(readChildVal(data, "Beli", 0)) or 0
			local frag = readChildVal(data, "Fragments", 0)
			local pts  = readChildVal(data, "Points", 0)
			local bty  = readChildVal(ls, "Bounty/Honor", 0)
			local race = readChildVal(data, "Race", "Human")
			local df   = readChildVal(data, "DevilFruit", "Ninguna")
			local sp1  = readChildVal(data, "SpawnPoint", "---")
			local sp2  = readChildVal(data, "LastSpawnPoint", "---")
			local loc  = readAttr(LocalPlayer, "CurrentLocation", "Desconocida")
			local team = (hasRealPlayer and LocalPlayer.Team and LocalPlayer.Team.Name) or "Sin equipo"

			summary:SetStat(1, tostring(lv))
			summary:SetStat(2, formatNum(beli))
			summary:SetStat(3, tostring(loc))

			lblRecursos:SetText(string.format("Bounty: %s  |  Frags: %s  |  Puntos: %s", formatNum(bty), formatNum(frag), tostring(pts)))
			lblPerfil:SetText(string.format("Raza: %s  |  Fruta: %s  |  Equipo: %s", tostring(race), tostring(df), tostring(team)))
			lblSpawn:SetText(string.format("Spawn: %s  |  Último: %s", tostring(sp1), tostring(sp2)))

			-- Guía por nivel
			local guide = getProgressionForLevel(lv)
			lblGuiaIsla:SetText(string.format("Isla (Lv %d-%d): %s", guide.Min, guide.Max, guide.Island))
			lblGuiaMob:SetText("Enemigos: " .. guide.Enemy)

			-- 2. Stats detallados
			local stFolder = data and data:FindFirstChild("Stats") or nil
			local function stTxt(statName)
				local f = stFolder and stFolder:FindFirstChild(statName) or nil
				return string.format("%s: Lv %s  (Exp %s)", statName, tostring(readChildVal(f, "Level", 1)), formatNum(readChildVal(f, "Exp", 0)))
			end
			lblMelee:SetText(stTxt("Melee"))
			lblDefense:SetText(stTxt("Defense"))
			lblSword:SetText(stTxt("Sword"))
			lblGun:SetText(stTxt("Gun"))
			lblFruit:SetText(stTxt("Demon Fruit"))
			lblExtras:SetText(string.format(
				"Puntos: %s  |  Refunds: %s  |  Rerolls: %s",
				tostring(pts), tostring(readChildVal(data, "StatRefunds", 0)), tostring(readChildVal(data, "RaceRerolls", 0))
			))

			local fish = data and data:FindFirstChild("FishingData") or nil
			lblSeaEvents:SetText("Sea Events completados: " .. tostring(readChildVal(data, "SeaEventsCleared", 0)))
			local fc = fish and fish:FindFirstChild("FishCaught") or nil
			local cc = fish and fish:FindFirstChild("ChestsCaught") or nil
			lblFishing:SetText(string.format(
				"Días pescados: %s  |  Peces: %s  |  Cofres: %s",
				tostring(readChildVal(fish, "DaysFished", 0)),
				tostring(readAttr(fc, "Total", 0)),
				tostring(readAttr(cc, "Total", 0))
			))

			-- 3. Timers y alertas
			local gachaCost = 25000 + math.max(0, lv - 1) * 150
			local canRoll = (lv >= 50) and (beli >= gachaCost)
			local statusRoll = (lv < 50) and ("Faltan " .. (50 - lv) .. " niveles") or (canRoll and "Te alcanza" or "Falta Beli")
			lblGachaCost:SetText(string.format("Costo estimado: %s Beli  (%s)", formatNum(gachaCost), statusRoll))

			local nowSec = os.time()
			if gachaEndTime then
				local rem = gachaEndTime - nowSec
				if rem <= 0 then
					gachaEndTime = nil
					lblGachaTime:SetText("Estado Gacha: ¡LISTO PARA GIRAR!")
					hub:Notify({ Title = "Gacha Listo", Message = "Ya pasaron las 2 horas. ¡Puedes girar en Zioles!", Type = "Success", Duration = 5 })
				else
					lblGachaTime:SetText("Faltan: " .. formatHMS(rem))
					if rem <= 300 and not gachaWarned5m then
						gachaWarned5m = true
						hub:Notify({ Title = "Gacha en 5 min", Message = "Faltan menos de 5 minutos para tu próximo giro.", Type = "Warning", Duration = 4 })
					end
				end
			end

			-- Reloj global de Stock (cada 4 horas = 14400 s)
			local cycle4h = math.floor(nowSec / 14400)
			local stockRem = 14400 - (nowSec % 14400)
			lblStockTime:SetText("Próximo cambio de Stock: " .. formatHMS(stockRem))
			if stockAlertOn then
				if stockRem <= 300 and lastStockWarnCycle ~= cycle4h then
					lastStockWarnCycle = cycle4h
					hub:Notify({ Title = "Stock en 5 min", Message = "El Blox Fruit Dealer cambiará stock pronto.", Type = "Warning", Duration = 4 })
				elseif stockRem <= 2 and lastStockDoneCycle ~= cycle4h then
					lastStockDoneCycle = cycle4h
					hub:Notify({ Title = "Stock Actualizado", Message = "¡El Dealer acaba de rotar frutas!", Type = "Success", Duration = 5 })
				end
			end

			-- Recordatorio de sesión (60 / 45 min)
			local cycleDur = cycleMinutes * 60
			local elapsed = nowSec - cycleStart
			local cycleRem = cycleDur - (elapsed % cycleDur)
			lblSessionCycle:SetText(string.format("Siguiente recordatorio (%dm): %s", cycleMinutes, formatHMS(cycleRem)))
			if cycleAlertOn and elapsed > 0 and (elapsed % cycleDur) == 0 then
				hub:Notify({ Title = "Recordatorio de Exploración", Message = "Se cumplió el intervalo de " .. cycleMinutes .. " min.", Type = "Info", Duration = 4.5 })
			end

			-- Alarma personalizada
			if customEndTime then
				local rem = customEndTime - nowSec
				if rem <= 0 then
					customEndTime = nil
					lblCustomAlarm:SetText("Alarma: ¡Completada!")
					customAlarmCtrl:SetState(false, false)
					hub:Notify({ Title = "Alarma", Message = customLabelText, Type = "Success", Duration = 5 })
				else
					lblCustomAlarm:SetText(customLabelText .. "  |  Faltan " .. formatHMS(rem))
				end
			end

			-- 4. Atlas y Brújula en vivo
			local myPos = getPlayerPos(LocalPlayer)
			if myPos then
				lblMyCoords:SetText(string.format("Isla: %s  |  (%d, %d, %d)", tostring(loc), math.floor(myPos.X), math.floor(myPos.Y), math.floor(myPos.Z)))
			else
				lblMyCoords:SetText("Isla: " .. tostring(loc))
			end
			if selectedIsland then lblIslandDist:SetText(selectedIsland.Name .. "  |  " .. getCompassText(myPos, selectedIsland.Pos)) end
			if selectedNpc then lblNpcDist:SetText(selectedNpc.Zone .. "  |  " .. getCompassText(myPos, selectedNpc.Pos)) end
			if selectedBoss then lblBossDist:SetText(selectedBoss.Zone .. "  |  " .. getCompassText(myPos, selectedBoss.Pos)) end

			-- 5. Sala e Inspector de Jugadores
			local allPlayers = Players:GetPlayers()
			local pirates, marines = 0, 0
			for _, p in ipairs(allPlayers) do
				local tn = p.Team and p.Team.Name or ""
				if tn == "Pirates" then pirates = pirates + 1 elseif tn == "Marines" then marines = marines + 1 end
			end
			lblServerCount:SetText(string.format("Jugadores: %d  |  Piratas: %d  |  Marines: %d", #allPlayers, pirates, marines))

			if inspectedPlayerName then
				local target = Players:FindFirstChild(inspectedPlayerName)
				if target then
					local td = target:FindFirstChild("Data")
					local tls = target:FindFirstChild("leaderstats")
					local tTeam = target.Team and target.Team.Name or "Sin equipo"
					local tLoc = readAttr(target, "CurrentLocation", "---")
					local tPos = getPlayerPos(target)
					local distTxt = (myPos and tPos) and (tostring(math.floor((tPos - myPos).Magnitude)) .. " studs") or "---"
					lblInspBasic:SetText(string.format("%s (@%s)  |  %s", target.DisplayName, target.Name, tTeam))
					lblInspStats:SetText(string.format("Lv %s  |  Bounty %s  |  Raza: %s", tostring(readChildVal(td, "Level", "?")), formatNum(readChildVal(tls, "Bounty/Honor", 0)), tostring(readChildVal(td, "Race", "?"))))
					lblInspLoc:SetText(string.format("Zona: %s  |  Fruta: %s  |  Dist: %s", tostring(tLoc), tostring(readChildVal(td, "DevilFruit", "Ninguna")), distTxt))
				else
					lblInspBasic:SetText("El jugador salió del servidor.")
				end
			end

			-- 6. Rendimiento (FPS + Ping)
			local pingMs = 0
			pcall(function()
				pingMs = math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
			end)
			lblPerf:SetText(string.format("FPS: %d  |  Ping: %d ms", fpsValue, pingMs))
		end)
		task.wait(1)
	end
end)

hub:SelectTab(tabInicio)
hub:Notify({ Title = "Gxe Hub v4.1", Message = "6 módulos activos: Inicio, Stats, Timers, Atlas, Sala y Sistema.", Type = "Info", Duration = 3.5 })
