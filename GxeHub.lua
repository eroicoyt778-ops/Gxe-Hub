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

function Window:Restore()
	if self._animating or not self._minimized then return end
	self._animating, self._minimized = true, false
	UI.Tween(self._dockScale, TW.Close, { Scale = 0.01 }).Completed:Wait()
	self._dock.Visible, self.MainFrame.Visible = false, true
	self._baseScale = UI.ComputeResponsiveScale()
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
		ScreenGui = screenGui, MainFrame = main, Cleanup = cleanup,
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
-- 6. ZONA DE TRABAJO (Construye aquí tu proyecto con Gxe Hub v4.0)
-- ============================================================================
local hub = GxeUI.CreateWindow({
	Title        = "Gxe Hub",
	LogoAssetId  = Config.LogoAssetId,
	ToggleKey    = Enum.KeyCode.RightControl,
	CloseMessage = "¿Seguro que quieres cerrar Gxe Hub?",
})

hub:AddSidebarSection("Navegación")
local tabInicio    = hub:AddTab("Inicio",    { Subtitle = "Resumen y acciones rápidas" })
local tabControles = hub:AddTab("Controles", { Subtitle = "Elementos interactivos minimalistas" })
local tabPronto    = hub:AddTab("Módulos",   { Locked = true })

hub:AddSidebarSection("Sistema")
local tabCreditos  = hub:AddTab("Créditos",  { Subtitle = "Información de Gxe Hub" })

-- --- INICIO ---
local summary = tabInicio:AddSummary({
	Title    = LocalPlayer.DisplayName,
	Subtitle = "@" .. LocalPlayer.Name,
	Stats = {
		{ Label = "PERFIL",  Value = LocalPlayer.Name },
		{ Label = "ID",      Value = tostring(LocalPlayer.UserId) },
		{ Label = "ESTADO",  Value = "LISTO" },
	},
})

tabInicio:AddSectionTitle("Acciones")

tabInicio:AddButton({
	Title = "Probar Notificación",
	Description = "Muestra una alerta flotante limpia en la esquina inferior",
	Badge = "TEST",
	Callback = function()
		summary:SetStat(3, "ACTIVO")
		hub:Notify({ Title = "Gxe Hub", Message = "Diseño limpio y fluido funcionando.", Type = "Success", Duration = 3 })
	end,
})

local ejemploOn = false
tabInicio:AddToggle({
	Title = "Interruptor de Ejemplo",
	Description = "Control plano sin cajas innecesarias",
	Default = false,
	Callback = function(activado)
		ejemploOn = activado
		summary:SetStat(3, activado and "ON" or "OFF")
		hub:Notify({
			Title = "Interruptor",
			Message = activado and "Activado correctamente." or "Desactivado.",
			Type = activado and "Success" or "Info",
			Duration = 2.2,
		})
		if activado then
			task.spawn(function()
				while ejemploOn and not hub.Cleanup.isCleaned do
					task.wait(1)
				end
			end)
		end
	end,
})

-- --- CONTROLES ---
tabControles:AddSectionTitle("Ajustes")
local estado = tabControles:AddLabel("Esperando interacción — también puedes buscar arriba.")

tabControles:AddSegmented({
	Title = "Perfil de Fluidez",
	Options = { "Suave", "Equilibrado", "Máximo" },
	Default = 2,
	Callback = function(opcion) estado:SetText("Perfil elegido: " .. opcion) end,
})

tabControles:AddSlider({
	Title = "Intensidad",
	Description = "Desliza con ratón o dedo",
	Min = 0, Max = 100, Default = 50, Step = 5, Suffix = "%",
	Callback = function(valor) estado:SetText("Intensidad: " .. tostring(valor) .. "%") end,
})

tabControles:AddInputToggle({
	Title = "Valor Numérico",
	Placeholder = "0 - 100",
	NumbersOnly = true, MaxValue = 100,
	Callback = function(activado, texto)
		estado:SetText("Input: " .. (activado and "ON" or "OFF") .. " (" .. (texto ~= "" and texto or "vacío") .. ")")
	end,
})

tabControles:AddSectionTitle("Listas")

tabControles:AddDropdown({
	Title = "Modo de Vista",
	Options = { "Minimalista", "Compacto", "Extendido" },
	Callback = function(opcion) estado:SetText("Vista: " .. opcion) end,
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

tabControles:AddToggle({ Title = "Función en Desarrollo", Description = "Vista de opción bloqueada", Locked = true })

-- --- CRÉDITOS ---
tabCreditos:AddSectionTitle("Información")
tabCreditos:AddLabel("Gxe Hub — Minimalist Monochrome Edition v4.0")
tabCreditos:AddLabel("Autor: Lianh")
tabCreditos:AddLabel("Atajo PC: RightControl  |  Móvil: cápsula flotante")
tabCreditos:AddSeparator()
tabCreditos:AddLabel("Edita la SECCIÓN 6 para añadir tus pestañas y temporizadores.")

hub:SelectTab(tabInicio)
hub:Notify({ Title = "Gxe Hub", Message = "Interfaz minimalista cargada.", Type = "Info", Duration = 3 })
