--[[
================================================================================
    Gxe Hub v2.0 - Plantilla UI Obsidian Glass (Compacta, Modular y Fluida)
================================================================================
    Montada desde `ScreenGui` en `CoreGui` / `gethui()` (con respaldo a PlayerGui).

    Estructura del archivo (arquitectura OOP limpia):
    1. Servicios de Roblox y contenedor seguro (`CoreGui` / `gethui`).
    2. Configuración centralizada y 5 temas (`Config`).
    3. Gestor de limpieza (`Cleanup`) para cero fugas de memoria.
    4. Helpers visuales (`UIHelper`: crear instancias, bordes, degradados, arrastre).
    5. Clases `Tab` y `Window` (toda la librería visual `GxeUI` en funciones cortas).
    6. Zona de trabajo: donde agregas tus propias pestañas y funciones.
================================================================================
]]

-- ============================================================================
-- 1. SERVICIOS DE ROBLOX Y CONTENEDOR (CoreGui / gethui)
-- ============================================================================
local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- Espera breve por LocalPlayer si el script se ejecuta al entrar al servidor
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

-- Obtiene el contenedor donde vivirá el ScreenGui probando permisos reales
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
-- 2. CONFIGURACIÓN CENTRALIZADA Y TEMAS
-- ============================================================================
local Config = {
	GuiName      = "GxeHub_Premium_V2",
	Title        = "Gxe Hub",
	Version      = "v2.0",
	Subtitle     = "Obsidian Glass Edition",
	LogoAssetId  = "rbxassetid://136246175223185",
	ToggleKey    = Enum.KeyCode.RightControl,
	DefaultTheme = "Obsidian",

	WindowWidth  = 560,
	WindowHeight = 365,
	TopBarHeight = 44,
	SidebarWidth = 152,
	LogoSize     = 50,

	-- Cambia `Theme` al crear la ventana: Obsidian, Monochrome, CyberCyan, Emerald, Crimson
	Themes = {
		Obsidian   = { Accent = Color3.fromRGB(130, 150, 255), Accent2 = Color3.fromRGB(185, 138, 255), KnobOn = Color3.fromRGB(255, 255, 255) },
		Monochrome = { Accent = Color3.fromRGB(245, 245, 250), Accent2 = Color3.fromRGB(175, 180, 198), KnobOn = Color3.fromRGB(15, 16, 22) },
		CyberCyan  = { Accent = Color3.fromRGB(70, 215, 255),  Accent2 = Color3.fromRGB(110, 145, 255), KnobOn = Color3.fromRGB(10, 18, 26) },
		Emerald    = { Accent = Color3.fromRGB(66, 218, 152),  Accent2 = Color3.fromRGB(115, 235, 195), KnobOn = Color3.fromRGB(10, 24, 18) },
		Crimson    = { Accent = Color3.fromRGB(255, 88, 112),  Accent2 = Color3.fromRGB(255, 145, 115), KnobOn = Color3.fromRGB(255, 255, 255) },
	},

	Colors = {
		WinTop    = Color3.fromRGB(15, 16, 22),
		WinBottom = Color3.fromRGB(8, 9, 13),
		Sidebar   = Color3.fromRGB(11, 12, 17),
		Card      = Color3.fromRGB(18, 19, 27),
		Elevated  = Color3.fromRGB(24, 26, 36),
		Hover     = Color3.fromRGB(29, 31, 44),
		Input     = Color3.fromRGB(13, 14, 20),
		InputFoc  = Color3.fromRGB(20, 22, 31),
		LogoBg    = Color3.fromRGB(12, 13, 18),
		Border    = Color3.fromRGB(46, 49, 66),
		White     = Color3.fromRGB(255, 255, 255),
		Black     = Color3.fromRGB(0, 0, 0),
		Text      = Color3.fromRGB(245, 246, 252),
		TextSoft  = Color3.fromRGB(195, 200, 218),
		TextMuted = Color3.fromRGB(135, 140, 162),
		TextDim   = Color3.fromRGB(100, 105, 126),
		Locked    = Color3.fromRGB(74, 78, 95),
		OffTrack  = Color3.fromRGB(34, 36, 48),
		OffKnob   = Color3.fromRGB(130, 136, 158),
		Success   = Color3.fromRGB(72, 218, 148),
		Warning   = Color3.fromRGB(248, 190, 72),
		Danger    = Color3.fromRGB(230, 70, 88),
		Scroll    = Color3.fromRGB(78, 84, 108),
	},

	Tweens = {
		Fast    = TweenInfo.new(0.14, Enum.EasingStyle.Quad,  Enum.EasingDirection.Out),
		Hover   = TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		Smooth  = TweenInfo.new(0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		Slide   = TweenInfo.new(0.36, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		Spring  = TweenInfo.new(0.40, Enum.EasingStyle.Back,  Enum.EasingDirection.Out),
		Close   = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
		Cascade = TweenInfo.new(0.42, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	},
}

-- Atajos locales para acceder a colores y animaciones de forma más limpia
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
-- 4. HELPERS VISUALES Y UTILIDADES
-- ============================================================================
local UI = {}

-- Crea una instancia aplicando propiedades primero y `.Parent` al final (más rápido)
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

function UI.Corner(parent, radius)
	return UI.New("UICorner", { CornerRadius = UDim.new(radius == "pill" and 1 or 0, radius == "pill" and 0 or (radius or 10)) }, parent)
end

function UI.Stroke(parent, color, thickness, transparency)
	return UI.New("UIStroke", {
		Color = color or C.Border,
		Thickness = thickness or 1,
		Transparency = transparency or 0.35,
	}, parent)
end

function UI.Gradient(parent, c1, c2, rotation, transSeq)
	local props = { Rotation = rotation or 0 }
	if c1 and c2 then
		props.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c1),
			ColorSequenceKeypoint.new(1, c2),
		})
	end
	if transSeq then props.Transparency = transSeq end
	return UI.New("UIGradient", props, parent)
end

function UI.Tween(obj, info, goals)
	local ok, t = pcall(function()
		local tw = TweenService:Create(obj, info, goals)
		tw:Play()
		return tw
	end)
	return ok and t or { Completed = { Wait = function() end } }
end

-- Efecto táctil suave con UIScale (no mueve ni sacude las filas vecinas)
function UI.PressEffect(card, trigger)
	local scale = UI.New("UIScale", { Scale = 1 }, card)
	trigger.MouseButton1Down:Connect(function() UI.Tween(scale, TW.Fast, { Scale = 0.982 }) end)
	trigger.MouseButton1Up:Connect(function() UI.Tween(scale, TW.Spring, { Scale = 1 }) end)
	trigger.MouseLeave:Connect(function() UI.Tween(scale, TW.Smooth, { Scale = 1 }) end)
end

function UI.FormatTime(sec)
	return string.format("%02d:%02d", math.floor(sec / 60), sec % 60)
end

-- Elimina copias previas del HUD en CoreGui/gethui/PlayerGui
function UI.CleanOld(guiName, prefixes)
	if not UI_CONTAINER then return end
	local ok, list = pcall(function() return UI_CONTAINER:GetChildren() end)
	if not ok or type(list) ~= "table" then return end
	for _, child in ipairs(list) do
		pcall(function()
			if child:IsA("ScreenGui") and type(child.Name) == "string" then
				local match = (child.Name == guiName)
				if not match then
					for _, p in ipairs(prefixes) do
						if string.find(child.Name, p, 1, true) then match = true break end
					end
				end
				if match then child:Destroy() end
			end
		end)
	end
end

-- Arrastre compatible con Ratón (PC) y Táctil (Móvil), limpiando conexiones al cerrar
function UI.MakeDraggable(target, handle, cleanup, onClick)
	local dragging, moved, touchInput = false, false, nil
	local startMouse, startPos = Vector3.new(0, 0, 0), target.Position

	cleanup:Add(handle.InputBegan:Connect(function(input)
		local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
		local isTouch = input.UserInputType == Enum.UserInputType.Touch
		if isMouse or isTouch then
			dragging, moved = true, false
			touchInput = isTouch and input or nil
			startMouse = input.Position
			startPos = target.Position
		end
	end))

	cleanup:Add(UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		local valid = touchInput and (input == touchInput) or (not touchInput and input.UserInputType == Enum.UserInputType.MouseMovement)
		if not valid then return end

		local delta = input.Position - startMouse
		if delta.Magnitude > 5 then moved = true end
		if moved then
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end))

	cleanup:Add(UserInputService.InputEnded:Connect(function(input)
		if not dragging then return end
		local valid = touchInput and (input == touchInput) or (not touchInput and input.UserInputType == Enum.UserInputType.MouseButton1)
		if not valid then return end
		dragging, touchInput = false, nil
		if not moved and onClick then onClick() end
	end))
end

-- ============================================================================
-- 5. LIBRERÍA GxeUI (Arquitectura OOP: clases Tab y Window)
-- ============================================================================
-- Separar los métodos en `Tab` y `Window` hace cada función corta, limpia y
-- súper rápida para Luau tanto en PC como en dispositivos móviles.

local Tab = {}
Tab.__index = Tab

function Tab:_nextOrder()
	self._order = self._order + 1
	return self._order
end

-- [1] Banner de perfil con aro degradado y líneas editables (`:SetLine`)
function Tab:AddProfileBanner(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local theme = self._win.Theme
	local lines = opts.Lines or { "Usuario: @" .. LocalPlayer.Name, "ID: " .. tostring(LocalPlayer.UserId), "Estado: Activo" }

	local banner = UI.New("Frame", {
		Size = UDim2.new(0.96, 0, 0, 84), BackgroundColor3 = C.White,
		BackgroundTransparency = 0.08, BorderSizePixel = 0, ClipsDescendants = true,
		LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(banner, 12)
	UI.Gradient(banner, C.Elevated, C.Card, 135)
	UI.Gradient(UI.Stroke(banner, C.White, 1, 0.50), theme.Accent, C.Border, 35)

	local glow = UI.New("Frame", { Size = UDim2.new(0.42, 0, 1, 0), BackgroundColor3 = theme.Accent, BackgroundTransparency = 0.92, BorderSizePixel = 0, ZIndex = 2 }, banner)
	UI.Gradient(glow, nil, nil, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }))

	local av = UI.New("ImageLabel", {
		Size = UDim2.new(0, 56, 0, 56), Position = UDim2.new(0, 14, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.Input, Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150", ZIndex = 3,
	}, banner)
	UI.Corner(av, "pill")
	UI.Gradient(UI.Stroke(av, C.White, 1.8, 0.1), theme.Accent, theme.Accent2, 45)

	local list = UI.New("Frame", { Size = UDim2.new(1, -88, 1, 0), Position = UDim2.new(0, 84, 0, 0), BackgroundTransparency = 1, ZIndex = 3 }, banner)
	UI.New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, list)
	UI.New("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = opts.Title or LocalPlayer.DisplayName,
		TextColor3 = C.Text, Font = Enum.Font.GothamBold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 0, ZIndex = 3,
	}, list)

	local labels = {}
	for i, txt in ipairs(lines) do
		labels[i] = UI.New("TextLabel", {
			Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = "• " .. tostring(txt),
			TextColor3 = C.TextSoft, Font = Enum.Font.GothamMedium, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i, ZIndex = 3,
		}, list)
	end
	return { SetLine = function(_, i, txt) if labels[i] then labels[i].Text = "• " .. tostring(txt) end end }
end

-- [2] Separador fino con degradado
function Tab:AddSeparator()
	assert(self._page, "Pestaña bloqueada")
	local wrap = UI.New("Frame", { Size = UDim2.new(0.96, 0, 0, 8), BackgroundTransparency = 1, LayoutOrder = self:_nextOrder(), ZIndex = 2 }, self._page)
	local line = UI.New("Frame", { Size = UDim2.new(0.94, 0, 0, 1), Position = UDim2.new(0.03, 0, 0.5, 0), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 2 }, wrap)
	UI.Gradient(line, nil, nil, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.78), NumberSequenceKeypoint.new(1, 1) }))
end

-- [3] Subtítulo de sección con barrita luminosa vertical
function Tab:AddSectionTitle(text)
	assert(self._page, "Pestaña bloqueada")
	local theme = self._win.Theme
	local wrap = UI.New("Frame", { Size = UDim2.new(0.96, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = self:_nextOrder(), ZIndex = 2 }, self._page)
	local bar = UI.New("Frame", { Size = UDim2.new(0, 3, 0, 12), Position = UDim2.new(0, 2, 0.5, 2), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 2 }, wrap)
	UI.Corner(bar, "pill")
	UI.Gradient(bar, theme.Accent, theme.Accent2, 90)
	UI.New("TextLabel", {
		Size = UDim2.new(1, -14, 1, 0), Position = UDim2.new(0, 12, 0, 2), BackgroundTransparency = 1,
		Text = string.upper(text), TextColor3 = C.TextSoft, Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, wrap)
end

-- [4] Etiqueta informativa actualizable (`:SetText`)
function Tab:AddLabel(text)
	assert(self._page, "Pestaña bloqueada")
	local card = UI.New("Frame", { Size = UDim2.new(0.96, 0, 0, 30), BackgroundColor3 = C.Card, BackgroundTransparency = 0.55, BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2 }, self._page)
	UI.Corner(card, 8)
	local lbl = UI.New("TextLabel", {
		Size = UDim2.new(1, -24, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1,
		Text = text, TextColor3 = C.TextSoft, Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, card)
	return { SetText = function(_, t) lbl.Text = tostring(t) end }
end

-- [5] Botón interactivo con borde brillante al pasar el cursor y badge opcional
function Tab:AddButton(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local theme, locked = self._win.Theme, opts.Locked == true
	local title, desc = opts.Title or "Button", opts.Description or ""
	local hasDesc = desc ~= ""
	local h = hasDesc and 50 or 38

	local btn = UI.New("TextButton", {
		Size = UDim2.new(0.96, 0, 0, h), BackgroundColor3 = C.Card, BackgroundTransparency = 0.12,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(btn, 10)
	local st = UI.Stroke(btn, C.Border, 1, 0.35)

	UI.New("TextLabel", {
		Size = UDim2.new(0.72, 0, 0, 16), Position = UDim2.new(0, 14, 0, hasDesc and 9 or 11), BackgroundTransparency = 1,
		Text = locked and (title .. " (Bloqueado)") or title, TextColor3 = locked and C.Locked or C.Text,
		Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, btn)

	if hasDesc then
		UI.New("TextLabel", {
			Size = UDim2.new(0.72, 0, 0, 13), Position = UDim2.new(0, 14, 0, 27), BackgroundTransparency = 1,
			Text = desc, TextColor3 = C.TextDim, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
		}, btn)
	end

	if opts.Badge and opts.Badge ~= "" then
		local badge = UI.New("Frame", {
			Size = UDim2.new(0, 44, 0, 18), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -32, 0.5, 0),
			BackgroundColor3 = theme.Accent, BackgroundTransparency = 0.84, BorderSizePixel = 0, ZIndex = 2,
		}, btn)
		UI.Corner(badge, "pill")
		UI.New("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = opts.Badge, TextColor3 = theme.Accent, Font = Enum.Font.GothamBold, TextSize = 9, ZIndex = 2 }, badge)
	end

	local arrow = UI.New("TextLabel", {
		Size = UDim2.new(0, 18, 0, 18), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		BackgroundTransparency = 1, Text = "›", TextColor3 = C.TextDim, Font = Enum.Font.GothamBold, TextSize = 18, ZIndex = 2,
	}, btn)

	if not locked then
		UI.PressEffect(btn, btn)
		btn.MouseEnter:Connect(function()
			UI.Tween(btn, TW.Hover, { BackgroundColor3 = C.Hover })
			UI.Tween(st, TW.Hover, { Color = theme.Accent, Transparency = 0.28 })
			UI.Tween(arrow, TW.Hover, { TextColor3 = theme.Accent, Position = UDim2.new(1, -9, 0.5, 0) })
		end)
		btn.MouseLeave:Connect(function()
			UI.Tween(btn, TW.Hover, { BackgroundColor3 = C.Card })
			UI.Tween(st, TW.Hover, { Color = C.Border, Transparency = 0.35 })
			UI.Tween(arrow, TW.Hover, { TextColor3 = C.TextDim, Position = UDim2.new(1, -12, 0.5, 0) })
		end)
		btn.MouseButton1Click:Connect(function() if opts.Callback then task.spawn(opts.Callback) end end)
	end
end

-- [6] Interruptor On/Off (devuelve `:GetState()` y `:SetState(bool)`)
function Tab:AddToggle(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local theme, locked = self._win.Theme, opts.Locked == true
	local title, desc, on = opts.Title or "Toggle", opts.Description or "", opts.Default == true
	local hasDesc = desc ~= ""
	local h = hasDesc and 50 or 38

	local row = UI.New("Frame", {
		Size = UDim2.new(0.96, 0, 0, h), BackgroundColor3 = C.Card, BackgroundTransparency = 0.12,
		BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(row, 10)
	local st = UI.Stroke(row, on and theme.Accent or C.Border, 1, on and 0.35 or 0.35)

	local tLbl = UI.New("TextLabel", {
		Size = UDim2.new(0.72, 0, 0, 16), Position = UDim2.new(0, 14, 0, hasDesc and 9 or 11), BackgroundTransparency = 1,
		Text = locked and (title .. " (Bloqueado)") or title,
		TextColor3 = locked and C.Locked or (on and C.Text or C.TextSoft),
		Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row)

	if hasDesc then
		UI.New("TextLabel", {
			Size = UDim2.new(0.72, 0, 0, 13), Position = UDim2.new(0, 14, 0, 27), BackgroundTransparency = 1,
			Text = desc, TextColor3 = C.TextDim, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
		}, row)
	end

	local track = UI.New("Frame", {
		Size = UDim2.new(0, 40, 0, 20), Position = UDim2.new(1, -14, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = on and theme.Accent or C.OffTrack, BorderSizePixel = 0, ZIndex = 2,
	}, row)
	UI.Corner(track, "pill")

	local knob = UI.New("Frame", {
		Size = UDim2.new(0, 14, 0, 14), Position = on and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = on and theme.KnobOn or C.OffKnob, BorderSizePixel = 0, ZIndex = 3,
	}, track)
	UI.Corner(knob, "pill")

	local hit = UI.New("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 4 }, row)

	local function setState(v, fire)
		on = v == true
		UI.Tween(track, TW.Smooth, { BackgroundColor3 = on and theme.Accent or C.OffTrack })
		UI.Tween(knob, TW.Spring, {
			Position = on and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = on and theme.KnobOn or C.OffKnob,
		})
		UI.Tween(tLbl, TW.Smooth, { TextColor3 = on and C.Text or C.TextSoft })
		UI.Tween(st, TW.Smooth, { Color = on and theme.Accent or C.Border })
		if fire and opts.Callback then task.spawn(opts.Callback, on) end
	end

	if not locked then
		UI.PressEffect(row, hit)
		hit.MouseEnter:Connect(function() UI.Tween(row, TW.Hover, { BackgroundColor3 = C.Hover }) end)
		hit.MouseLeave:Connect(function() UI.Tween(row, TW.Hover, { BackgroundColor3 = C.Card }) end)
		hit.MouseButton1Click:Connect(function() setState(not on, true) end)
	end
	return { GetState = function() return on end, SetState = function(_, v, f) setState(v, f ~= false) end }
end

-- [7] Slider arrastrable (PC + Móvil) con relleno degradado y píldora de valor
function Tab:AddSlider(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local theme, cleanup = self._win.Theme, self._win.Cleanup
	local minV, maxV, step = opts.Min or 0, opts.Max or 100, opts.Step or 1
	local suffix, desc = opts.Suffix or "", opts.Description or ""
	local val = math.clamp(opts.Default or minV, minV, maxV)
	local hasDesc = desc ~= ""

	local row = UI.New("Frame", {
		Size = UDim2.new(0.96, 0, 0, hasDesc and 64 or 52), BackgroundColor3 = C.Card,
		BackgroundTransparency = 0.12, BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(row, 10)
	local st = UI.Stroke(row, C.Border, 1, 0.35)

	UI.New("TextLabel", {
		Size = UDim2.new(0.68, 0, 0, 16), Position = UDim2.new(0, 14, 0, 8), BackgroundTransparency = 1,
		Text = opts.Title or "Slider", TextColor3 = C.Text, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row)

	if hasDesc then
		UI.New("TextLabel", {
			Size = UDim2.new(0.7, 0, 0, 12), Position = UDim2.new(0, 14, 0, 25), BackgroundTransparency = 1,
			Text = desc, TextColor3 = C.TextDim, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
		}, row)
	end

	local pill = UI.New("Frame", { Size = UDim2.new(0, 56, 0, 18), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), BackgroundColor3 = C.Elevated, BorderSizePixel = 0, ZIndex = 2 }, row)
	UI.Corner(pill, 6)
	local valLbl = UI.New("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = tostring(val) .. suffix, TextColor3 = theme.Accent, Font = Enum.Font.GothamBold, TextSize = 10, ZIndex = 2 }, pill)

	local area = UI.New("TextButton", { Size = UDim2.new(1, -28, 0, 18), Position = UDim2.new(0, 14, 1, -23), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3 }, row)
	local bar = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 5), Position = UDim2.new(0, 0, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = C.OffTrack, BorderSizePixel = 0, ZIndex = 2 }, area)
	UI.Corner(bar, "pill")

	local alpha0 = (maxV > minV) and ((val - minV) / (maxV - minV)) or 0
	local fill = UI.New("Frame", { Size = UDim2.new(alpha0, 0, 1, 0), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 3 }, bar)
	UI.Corner(fill, "pill")
	UI.Gradient(fill, theme.Accent, theme.Accent2, 0)

	local thumb = UI.New("Frame", { Size = UDim2.new(0, 13, 0, 13), Position = UDim2.new(alpha0, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 4 }, bar)
	UI.Corner(thumb, "pill")
	UI.Stroke(thumb, theme.Accent, 1.5, 0)
	local thumbScale = UI.New("UIScale", { Scale = 1 }, thumb)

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
			UI.Tween(thumbScale, TW.Spring, { Scale = 1.25 })
			UI.Tween(st, TW.Hover, { Color = theme.Accent, Transparency = 0.25 })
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
			UI.Tween(thumbScale, TW.Smooth, { Scale = 1 })
			UI.Tween(st, TW.Hover, { Color = C.Border, Transparency = 0.35 })
		end
	end))

	return { GetValue = function() return val end, SetValue = function(_, v, f) setVal(v, f ~= false) end }
end

-- [8] Caja de texto + Interruptor integrado
function Tab:AddInputToggle(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local theme, locked, on = self._win.Theme, opts.Locked == true, opts.Default == true

	local row = UI.New("Frame", {
		Size = UDim2.new(0.96, 0, 0, 42), BackgroundColor3 = C.Card, BackgroundTransparency = 0.12,
		BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(row, 10)
	local rowSt = UI.Stroke(row, on and theme.Accent or C.Border, 1, 0.35)

	local tLbl = UI.New("TextLabel", {
		Size = UDim2.new(0.40, 0, 1, 0), Position = UDim2.new(0, 14, 0, 0), BackgroundTransparency = 1,
		Text = opts.Title or "Valor", TextColor3 = locked and C.Locked or C.TextSoft,
		Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row)

	local box = UI.New("TextBox", {
		Size = UDim2.new(0.28, 0, 0, 26), Position = UDim2.new(0.44, 0, 0.5, -13), BackgroundColor3 = C.Input,
		PlaceholderText = opts.Placeholder or "Escribe...", PlaceholderColor3 = C.TextDim, TextColor3 = C.Text,
		Font = Enum.Font.GothamMedium, TextSize = 11, Text = opts.DefaultValue and tostring(opts.DefaultValue) or "",
		ClearTextOnFocus = false, TextEditable = not locked, ZIndex = 5,
	}, row)
	UI.Corner(box, 7)
	local boxSt = UI.Stroke(box, C.Border, 1, 0.25)

	box.Focused:Connect(function()
		if locked then return end
		UI.Tween(box, TW.Hover, { BackgroundColor3 = C.InputFoc })
		UI.Tween(boxSt, TW.Hover, { Color = theme.Accent, Transparency = 0.1 })
	end)
	box.FocusLost:Connect(function()
		UI.Tween(box, TW.Hover, { BackgroundColor3 = C.Input })
		UI.Tween(boxSt, TW.Hover, { Color = C.Border, Transparency = 0.25 })
		if opts.NumbersOnly and box.Text ~= "" then
			local n = tonumber(box.Text)
			if not n then box.Text = "" elseif opts.MaxValue and n > opts.MaxValue then box.Text = tostring(opts.MaxValue) end
		end
		if on and opts.Callback then task.spawn(opts.Callback, true, box.Text) end
	end)

	local track = UI.New("Frame", {
		Size = UDim2.new(0, 40, 0, 20), Position = UDim2.new(1, -14, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = on and theme.Accent or C.OffTrack, BorderSizePixel = 0, ZIndex = 2,
	}, row)
	UI.Corner(track, "pill")
	local knob = UI.New("Frame", {
		Size = UDim2.new(0, 14, 0, 14), Position = on and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = on and theme.KnobOn or C.OffKnob, BorderSizePixel = 0, ZIndex = 3,
	}, track)
	UI.Corner(knob, "pill")

	local hit = UI.New("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 3 }, row)

	local function setState(v, fire)
		on = v == true
		UI.Tween(track, TW.Smooth, { BackgroundColor3 = on and theme.Accent or C.OffTrack })
		UI.Tween(knob, TW.Spring, {
			Position = on and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = on and theme.KnobOn or C.OffKnob,
		})
		UI.Tween(tLbl, TW.Smooth, { TextColor3 = on and C.Text or C.TextSoft })
		UI.Tween(rowSt, TW.Smooth, { Color = on and theme.Accent or C.Border })
		if fire and opts.Callback then task.spawn(opts.Callback, on, box.Text) end
	end

	if not locked then
		UI.PressEffect(row, hit)
		hit.MouseButton1Click:Connect(function() setState(not on, true) end)
	end
	return {
		GetState = function() return on end, SetState = function(_, v, f) setState(v, f ~= false) end,
		GetValue = function() return box.Text end, SetValue = function(_, v) box.Text = tostring(v) end,
	}
end

-- [9] Menú desplegable (acepta lista fija `Options` o función dinámica `GetOptions`)
function Tab:AddDropdown(opts)
	assert(self._page, "Pestaña bloqueada")
	opts = opts or {}
	local theme = self._win.Theme
	local isOpen, selected = false, nil

	local box = UI.New("Frame", {
		Size = UDim2.new(0.96, 0, 0, 40), BackgroundColor3 = C.Card, BackgroundTransparency = 0.12,
		ClipsDescendants = true, BorderSizePixel = 0, LayoutOrder = self:_nextOrder(), ZIndex = 2,
	}, self._page)
	UI.Corner(box, 10)
	local st = UI.Stroke(box, C.Border, 1, 0.35)

	local headBtn = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Text = "", ZIndex = 3 }, box)
	UI.New("TextLabel", {
		Size = UDim2.new(0.50, 0, 0, 40), Position = UDim2.new(0, 14, 0, 0), BackgroundTransparency = 1,
		Text = opts.Title or "Seleccionar", TextColor3 = C.Text, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, box)

	local pill = UI.New("Frame", { Size = UDim2.new(0, 110, 0, 20), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -34, 0, 20), BackgroundColor3 = C.Elevated, BorderSizePixel = 0, ZIndex = 2 }, box)
	UI.Corner(pill, 6)
	local selLbl = UI.New("TextLabel", { Size = UDim2.new(1, -10, 1, 0), Position = UDim2.new(0, 5, 0, 0), BackgroundTransparency = 1, Text = "Ninguno", TextColor3 = C.TextMuted, Font = Enum.Font.GothamMedium, TextSize = 10, ZIndex = 2 }, pill)

	local arrow = UI.New("TextLabel", {
		Size = UDim2.new(0, 20, 0, 20), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, 20),
		BackgroundTransparency = 1, Text = "v", TextColor3 = C.TextMuted, Font = Enum.Font.GothamBold, TextSize = 11, Rotation = 0, ZIndex = 2,
	}, box)

	local scroll = UI.New("ScrollingFrame", {
		Size = UDim2.new(1, -16, 0, 112), Position = UDim2.new(0, 8, 0, 42), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = C.Scroll, CanvasSize = UDim2.new(0, 0, 0, 0), ZIndex = 2,
	}, box)
	local layout = UI.New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 6)
	end)

	local function close()
		isOpen = false
		UI.Tween(box, TW.Smooth, { Size = UDim2.new(0.96, 0, 0, 40) })
		UI.Tween(arrow, TW.Smooth, { Rotation = 0, TextColor3 = C.TextMuted })
		UI.Tween(st, TW.Hover, { Color = C.Border, Transparency = 0.35 })
	end

	local function populate()
		for _, ch in ipairs(scroll:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
		local items = opts.GetOptions and opts.GetOptions() or (opts.Options or {})
		for idx, item in ipairs(items) do
			local label = type(item) == "table" and (item.Label or tostring(item.Value)) or tostring(item)
			local value = type(item) == "table" and item.Value or item
			local active = (selected == value)
			local opt = UI.New("TextButton", {
				Size = UDim2.new(1, -6, 0, 28), BackgroundColor3 = active and theme.Accent or C.Elevated,
				BackgroundTransparency = active and 0.80 or 0.15, TextColor3 = active and C.Text or C.TextSoft,
				Text = "   " .. label, Font = active and Enum.Font.GothamBold or Enum.Font.Gotham, TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = idx, ZIndex = 3,
			}, scroll)
			UI.Corner(opt, 7)
			opt.MouseEnter:Connect(function() if not active then UI.Tween(opt, TW.Hover, { BackgroundColor3 = C.Hover, TextColor3 = C.Text }) end end)
			opt.MouseLeave:Connect(function() if not active then UI.Tween(opt, TW.Hover, { BackgroundColor3 = C.Elevated, TextColor3 = C.TextSoft }) end end)
			opt.MouseButton1Click:Connect(function()
				selected = value
				selLbl.Text, selLbl.TextColor3 = label, theme.Accent
				close()
				if opts.Callback then task.spawn(opts.Callback, value, label) end
			end)
		end
	end

	headBtn.MouseEnter:Connect(function() UI.Tween(box, TW.Hover, { BackgroundColor3 = C.Hover }) end)
	headBtn.MouseLeave:Connect(function() UI.Tween(box, TW.Hover, { BackgroundColor3 = C.Card }) end)
	headBtn.MouseButton1Click:Connect(function()
		isOpen = not isOpen
		if isOpen then
			populate()
			UI.Tween(box, TW.Smooth, { Size = UDim2.new(0.96, 0, 0, 160) })
			UI.Tween(arrow, TW.Smooth, { Rotation = 180, TextColor3 = theme.Accent })
			UI.Tween(st, TW.Hover, { Color = theme.Accent, Transparency = 0.28 })
		else
			close()
		end
	end)
	return { GetSelected = function() return selected end, Close = close }
end

-- ============================================================================
-- CLASE WINDOW (Ventana principal, Barra superior, Modal, Toasts y Sidebar)
-- ============================================================================
local Window = {}
Window.__index = Window

function Window:Notify(opts)
	opts = opts or {}
	local dur = opts.Duration or 3.5
	local kind = opts.Type or "Info"
	local accent = (kind == "Success" and C.Success) or (kind == "Warning" and C.Warning) or (kind == "Error" and C.Danger) or self.Theme.Accent

	self._toastOrder = self._toastOrder + 1
	local card = UI.New("TextButton", {
		Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = C.Card, BackgroundTransparency = 0.06,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true, LayoutOrder = self._toastOrder, ZIndex = 20,
	}, self._toastBox)
	UI.Corner(card, 11)
	UI.Stroke(card, accent, 1, 0.50)
	local sc = UI.New("UIScale", { Scale = 0.85 }, card)

	local barL = UI.New("Frame", { Size = UDim2.new(0, 3, 1, -18), Position = UDim2.new(0, 10, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = accent, BorderSizePixel = 0, ZIndex = 21 }, card)
	UI.Corner(barL, "pill")
	UI.New("TextLabel", { Size = UDim2.new(1, -30, 0, 16), Position = UDim2.new(0, 22, 0, 9), BackgroundTransparency = 1, Text = opts.Title or self._title, TextColor3 = C.Text, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 }, card)
	UI.New("TextLabel", { Size = UDim2.new(1, -30, 0, 26), Position = UDim2.new(0, 22, 0, 26), BackgroundTransparency = 1, Text = opts.Message or "", TextColor3 = C.TextSoft, Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 21 }, card)
	local prog = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = accent, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 21 }, card)

	local gone = false
	local function dismiss()
		if gone or not card.Parent then return end
		gone = true
		local tw = UI.Tween(sc, TW.Close, { Scale = 0.85 })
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
	self._modalScale.Scale = 0.85
	UI.Tween(self._backdrop, TW.Smooth, { BackgroundTransparency = 0.48 })
	UI.Tween(self._modalScale, TW.Spring, { Scale = 1 })
end

function Window:CloseAlert()
	if not self._modalOpen then return end
	self._modalOpen = false
	UI.Tween(self._backdrop, TW.Fast, { BackgroundTransparency = 1 })
	local tw = UI.Tween(self._modalScale, TW.Close, { Scale = 0.85 })
	tw.Completed:Wait()
	if not self._modalOpen then self._modal.Visible, self._backdrop.Visible = false, false end
end

function Window:Minimize()
	if self._animating or self._minimized then return end
	self._animating, self._minimized = true, true
	local tw = UI.Tween(self._winScale, TW.Close, { Scale = 0.82 })
	UI.Tween(self.MainFrame, TW.Close, { BackgroundTransparency = 1 })
	tw.Completed:Wait()
	self._wrapper.Visible, self._logo.Visible = false, true
	self._logoScale.Scale = 0.01
	UI.Tween(self._logoScale, TW.Spring, { Scale = 1 }).Completed:Wait()
	self._animating = false
end

function Window:Restore()
	if self._animating or not self._minimized then return end
	self._animating, self._minimized = true, false
	UI.Tween(self._logoScale, TW.Close, { Scale = 0.01 }).Completed:Wait()
	self._logo.Visible, self._wrapper.Visible = false, true
	self._winScale.Scale = 0.86
	UI.Tween(self.MainFrame, TW.Smooth, { BackgroundTransparency = 0.04 })
	UI.Tween(self._winScale, TW.Spring, { Scale = 1 }).Completed:Wait()
	self._animating = false
end

function Window:Destroy()
	if self._animating then return end
	self._animating = true
	local tw = UI.Tween(self._winScale, TW.Close, { Scale = 0.82 })
	UI.Tween(self.MainFrame, TW.Close, { BackgroundTransparency = 1 })
	tw.Completed:Wait()
	self.Cleanup:DestroyAll()
	self.ScreenGui:Destroy()
end

function Window:SelectTab(tab)
	if not tab or tab.Locked or self._activeTab == tab then return end
	if self._activeTab then
		UI.Tween(self._activeTab._btn, TW.Hover, { BackgroundTransparency = 1 })
		UI.Tween(self._activeTab._st, TW.Hover, { Transparency = 1 })
		UI.Tween(self._activeTab._lbl, TW.Hover, { TextColor3 = C.TextMuted })
		UI.Tween(self._activeTab._icon, TW.Hover, { TextColor3 = C.TextDim })
		if self._activeTab._page then self._activeTab._page.Visible = false end
	end

	self._activeTab = tab
	UI.Tween(tab._btn, TW.Hover, { BackgroundTransparency = 0.84 })
	UI.Tween(tab._st, TW.Hover, { Transparency = 0.58 })
	UI.Tween(tab._lbl, TW.Hover, { TextColor3 = C.Text })
	UI.Tween(tab._icon, TW.Hover, { TextColor3 = self.Theme.Accent })

	task.defer(function()
		local sc = math.max(self._winScale.Scale, 0.01)
		local relY = (tab._btn.AbsolutePosition.Y - self._tabList.AbsolutePosition.Y) / sc + 7
		self._indicator.Visible = true
		UI.Tween(self._indicator, TW.Slide, { Position = UDim2.new(0, 5, 0, relY) })
	end)

	if tab._page then
		tab._page.Visible = true
		tab._page.CanvasPosition = Vector2.new(0, 0)
		tab._layout.Padding = UDim.new(0, 22)
		UI.Tween(tab._layout, TW.Cascade, { Padding = UDim.new(0, 8) })
	end
end

function Window:AddSidebarSeparator()
	self._sbOrder = self._sbOrder + 1
	local wrap = UI.New("Frame", { LayoutOrder = self._sbOrder, Size = UDim2.new(1, 0, 0, 12), BackgroundTransparency = 1, ZIndex = 2 }, self._tabList)
	local line = UI.New("Frame", { Size = UDim2.new(0.88, 0, 0, 1), Position = UDim2.new(0.06, 0, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 2 }, wrap)
	UI.Gradient(line, nil, nil, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.80), NumberSequenceKeypoint.new(1, 1) }))
end

function Window:AddTab(name, opts)
	opts = opts or {}
	local locked = opts.Locked == true
	self._sbOrder = self._sbOrder + 1

	local btn = UI.New("TextButton", {
		LayoutOrder = self._sbOrder, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = self.Theme.Accent,
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3,
	}, self._tabList)
	UI.Corner(btn, 9)
	local st = UI.Stroke(btn, self.Theme.Accent, 1, 1)

	local idleC = locked and C.Locked or C.TextMuted
	local icon = UI.New("TextLabel", {
		Size = UDim2.new(0, 18, 1, 0), Position = UDim2.new(0, 8, 0, 0), BackgroundTransparency = 1,
		Text = locked and "x" or (opts.Icon or ">"), TextColor3 = locked and C.Locked or C.TextDim,
		Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 3,
	}, btn)
	local lbl = UI.New("TextLabel", {
		Size = UDim2.new(1, -30, 1, 0), Position = UDim2.new(0, 26, 0, 0), BackgroundTransparency = 1,
		Text = locked and (name .. " (Pronto)") or name, TextColor3 = idleC, Font = Enum.Font.GothamBold,
		TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, btn)

	local page, pageLayout = nil, nil
	if not locked then
		page = UI.New("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 2, ScrollBarImageColor3 = C.Scroll, CanvasSize = UDim2.new(0, 0, 0, 0), Visible = false, ZIndex = 2,
		}, self._content)
		UI.New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 12), PaddingRight = UDim.new(0, 6) }, page)
		pageLayout = UI.New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, page)
		pageLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			page.CanvasSize = UDim2.new(0, 0, 0, pageLayout.AbsoluteContentSize.Y + 24)
		end)

		local sub = opts.Subtitle or ""
		local hdr = UI.New("Frame", { Size = UDim2.new(0.96, 0, 0, sub ~= "" and 48 or 36), BackgroundTransparency = 1, LayoutOrder = -10, ZIndex = 2 }, page)
		UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = name, TextColor3 = C.Text, Font = Enum.Font.GothamBold, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }, hdr)
		if sub ~= "" then
			UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 23), BackgroundTransparency = 1, Text = sub, TextColor3 = C.TextDim, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }, hdr)
		end
		local ul = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 2 }, hdr)
		UI.Gradient(ul, self.Theme.Accent, C.Border, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.7), NumberSequenceKeypoint.new(1, 1) }))
	end

	local tab = setmetatable({
		Name = name, Locked = locked, _win = self, _btn = btn, _st = st, _lbl = lbl, _icon = icon,
		_page = page, _layout = pageLayout, _order = 0,
	}, Tab)

	btn.MouseEnter:Connect(function()
		if not locked and self._activeTab ~= tab then
			UI.Tween(btn, TW.Hover, { BackgroundTransparency = 0.93 })
			UI.Tween(lbl, TW.Hover, { TextColor3 = C.TextSoft })
		end
	end)
	btn.MouseLeave:Connect(function()
		if not locked and self._activeTab ~= tab then
			UI.Tween(btn, TW.Hover, { BackgroundTransparency = 1 })
			UI.Tween(lbl, TW.Hover, { TextColor3 = idleC })
		end
	end)
	btn.MouseButton1Click:Connect(function() if not locked then self:SelectTab(tab) end end)
	return tab
end

-- Constructor principal de la librería GxeUI
local GxeUI = {}

function GxeUI.CreateWindow(opts)
	opts = opts or {}
	local title     = opts.Title or Config.Title
	local version   = opts.Version or Config.Version
	local subtitle  = opts.Subtitle or Config.Subtitle
	local guiName   = opts.GuiName or Config.GuiName
	local theme     = Config.Themes[opts.Theme or Config.DefaultTheme] or Config.Themes.Obsidian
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

	-- Contenedor flotante con doble sombra + UIScale cinematográfico
	local wrapper = UI.New("Frame", {
		Name = "WindowWrapper", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, Config.WindowWidth, 0, Config.WindowHeight), BackgroundTransparency = 1, Active = true,
	}, screenGui)
	local winScale = UI.New("UIScale", { Scale = 0.86 }, wrapper)

	local sh1 = UI.New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.new(1, 26, 1, 26), BackgroundColor3 = C.Black, BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 0 }, wrapper)
	UI.Corner(sh1, 20)
	local sh2 = UI.New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 2), Size = UDim2.new(1, 10, 1, 10), BackgroundColor3 = C.Black, BackgroundTransparency = 0.58, BorderSizePixel = 0, ZIndex = 0 }, wrapper)
	UI.Corner(sh2, 16)

	local main = UI.New("Frame", {
		Name = "MainFrame", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.White,
		BackgroundTransparency = 0.04, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 1,
	}, wrapper)
	UI.Corner(main, 14)
	UI.Gradient(main, C.WinTop, C.WinBottom, 90)
	UI.Gradient(UI.Stroke(main, C.White, 1.2, 0.25), theme.Accent, C.Border, 45)

	-- Brillo especular superior + halo ambiental sutil
	local spec = UI.New("Frame", { Size = UDim2.new(0.75, 0, 0, 1), Position = UDim2.new(0.5, 0, 0, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 5 }, main)
	UI.Gradient(spec, theme.Accent, theme.Accent2, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) }))
	local glow = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 70), BackgroundColor3 = theme.Accent, BackgroundTransparency = 0.94, BorderSizePixel = 0, ZIndex = 1 }, main)
	UI.Gradient(glow, nil, nil, 90, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }))

	-- Botón flotante minimizado
	local logo = UI.New("ImageButton", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, Config.LogoSize, 0, Config.LogoSize),
		Position = UDim2.new(0.5, 0, 0.08, 0), BackgroundColor3 = C.LogoBg,
		Image = opts.LogoAssetId or Config.LogoAssetId, Visible = false, Active = true, AutoButtonColor = false, ZIndex = 5,
	}, screenGui)
	UI.Corner(logo, 14)
	local logoScale = UI.New("UIScale", { Scale = 0.01 }, logo)
	local logoSt = UI.Stroke(logo, C.White, 1.5, 0.15)
	UI.Gradient(logoSt, theme.Accent, theme.Accent2, 45)
	logo.MouseEnter:Connect(function() UI.Tween(logoScale, TW.Spring, { Scale = 1.08 }); UI.Tween(logoSt, TW.Hover, { Transparency = 0 }) end)
	logo.MouseLeave:Connect(function() UI.Tween(logoScale, TW.Smooth, { Scale = 1 }); UI.Tween(logoSt, TW.Hover, { Transparency = 0.15 }) end)

	-- Barra superior: marca, versión y botones (- y X)
	local topBar = UI.New("Frame", { Size = UDim2.new(1, 0, 0, Config.TopBarHeight), BackgroundTransparency = 1, Active = true, ZIndex = 3 }, main)
	UI.MakeDraggable(wrapper, topBar, cleanup)

	local dot = UI.New("Frame", { Size = UDim2.new(0, 8, 0, 8), Position = UDim2.new(0, 15, 0, 12), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 3 }, topBar)
	UI.Corner(dot, "pill")
	UI.Gradient(dot, theme.Accent, theme.Accent2, 45)

	UI.New("TextLabel", { Size = UDim2.new(0, 120, 0, 18), Position = UDim2.new(0, 30, 0, 7), BackgroundTransparency = 1, Text = title, TextColor3 = C.Text, Font = Enum.Font.GothamBold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, topBar)
	local vBadge = UI.New("Frame", { Size = UDim2.new(0, 36, 0, 16), Position = UDim2.new(0, 102, 0, 8), BackgroundColor3 = theme.Accent, BackgroundTransparency = 0.84, BorderSizePixel = 0, ZIndex = 3 }, topBar)
	UI.Corner(vBadge, "pill")
	UI.Stroke(vBadge, theme.Accent, 1, 0.55)
	UI.New("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = version, TextColor3 = C.Text, Font = Enum.Font.GothamBold, TextSize = 9, ZIndex = 3 }, vBadge)
	UI.New("TextLabel", { Size = UDim2.new(0.6, 0, 0, 12), Position = UDim2.new(0, 30, 0, 26), BackgroundTransparency = 1, Text = subtitle, TextColor3 = C.TextDim, Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, topBar)

	local ctrls = UI.New("Frame", { Size = UDim2.new(0, 76, 1, 0), Position = UDim2.new(1, -86, 0, 0), BackgroundTransparency = 1, ZIndex = 3 }, topBar)
	UI.New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, ctrls)

	local function mkTopBtn(txt, ord, hovBg)
		local b = UI.New("TextButton", { Size = UDim2.new(0, 26, 0, 26), BackgroundColor3 = C.Elevated, BackgroundTransparency = 0.55, Text = txt, TextColor3 = C.TextMuted, Font = Enum.Font.GothamBold, TextSize = 13, LayoutOrder = ord, AutoButtonColor = false, ZIndex = 3 }, ctrls)
		UI.Corner(b, 8)
		local s = UI.Stroke(b, C.Border, 1, 0.45)
		UI.PressEffect(b, b)
		b.MouseEnter:Connect(function() UI.Tween(b, TW.Hover, { BackgroundColor3 = hovBg, BackgroundTransparency = 0.1, TextColor3 = C.Text }); UI.Tween(s, TW.Hover, { Transparency = 0.1 }) end)
		b.MouseLeave:Connect(function() UI.Tween(b, TW.Hover, { BackgroundColor3 = C.Elevated, BackgroundTransparency = 0.55, TextColor3 = C.TextMuted }); UI.Tween(s, TW.Hover, { Transparency = 0.45 }) end)
		return b
	end
	local btnMin, btnCls = mkTopBtn("-", 1, C.Hover), mkTopBtn("X", 2, C.Danger)

	local topSep = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0, Config.TopBarHeight), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 3 }, main)
	UI.Gradient(topSep, nil, nil, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.95), NumberSequenceKeypoint.new(0.5, 0.80), NumberSequenceKeypoint.new(1, 0.95) }))

	-- Modal de confirmación con fondo oscuro
	local backdrop = UI.New("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.Black, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 9 }, main)
	local modal = UI.New("Frame", { Size = UDim2.new(0, 290, 0, 148), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.Card, BorderSizePixel = 0, Visible = false, ClipsDescendants = true, ZIndex = 10 }, main)
	UI.Corner(modal, 14)
	UI.Gradient(UI.Stroke(modal, C.White, 1.2, 0.25), theme.Accent, C.Border, 45)
	local modalScale = UI.New("UIScale", { Scale = 0.85 }, modal)
	local mBar = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 11 }, modal)
	UI.Gradient(mBar, theme.Accent, theme.Accent2, 0)

	UI.New("TextLabel", { Size = UDim2.new(1, -32, 0, 26), Position = UDim2.new(0, 16, 0, 12), BackgroundTransparency = 1, Text = "SYSTEM CONFIRMATION", TextColor3 = C.Text, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11 }, modal)
	local modalMsg = UI.New("TextLabel", { Size = UDim2.new(1, -32, 0, 42), Position = UDim2.new(0, 16, 0, 40), BackgroundTransparency = 1, Text = "Are you sure?", TextColor3 = C.TextSoft, Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 11 }, modal)

	local btnCnc = UI.New("TextButton", { Size = UDim2.new(0, 120, 0, 32), Position = UDim2.new(0, 16, 1, -46), BackgroundColor3 = C.Elevated, TextColor3 = C.TextSoft, Text = "Cancel", Font = Enum.Font.GothamMedium, TextSize = 12, AutoButtonColor = false, ZIndex = 11 }, modal)
	UI.Corner(btnCnc, 9)
	UI.Stroke(btnCnc, C.Border, 1, 0.3)
	UI.PressEffect(btnCnc, btnCnc)

	local btnCnf = UI.New("TextButton", { Size = UDim2.new(0, 120, 0, 32), Position = UDim2.new(1, -136, 1, -46), BackgroundColor3 = C.White, TextColor3 = C.Black, Text = "Proceed", Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, ZIndex = 11 }, modal)
	UI.Corner(btnCnf, 9)
	UI.Gradient(btnCnf, theme.Accent, theme.Accent2, 0)
	UI.PressEffect(btnCnf, btnCnf)

	-- Panel lateral (Sidebar) + Perfil + Área de contenido
	local sbPanel = UI.New("Frame", { Size = UDim2.new(0, Config.SidebarWidth, 1, -(Config.TopBarHeight + 1)), Position = UDim2.new(0, 0, 0, Config.TopBarHeight + 1), BackgroundColor3 = C.Sidebar, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 2 }, main)
	local vSep = UI.New("Frame", { Size = UDim2.new(0, 1, 1, -(Config.TopBarHeight + 14)), Position = UDim2.new(0, Config.SidebarWidth, 0, Config.TopBarHeight + 7), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 3 }, main)
	UI.Gradient(vSep, nil, nil, 90, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.78), NumberSequenceKeypoint.new(1, 1) }))

	local sbScroll = UI.New("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -76), Position = UDim2.new(0, 0, 0, 8), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(0, 0, 0, 0), ZIndex = 2 }, sbPanel)
	local tabList = UI.New("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 2 }, sbScroll)
	UI.New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 2) }, tabList)
	local sbLayout = UI.New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, tabList)
	sbLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		local h = sbLayout.AbsoluteContentSize.Y + 12
		sbScroll.CanvasSize = UDim2.new(0, 0, 0, h)
		tabList.Size = UDim2.new(1, 0, 0, math.max(h, sbScroll.AbsoluteSize.Y))
	end)

	local indicator = UI.New("Frame", { Size = UDim2.new(0, 3, 0, 18), Position = UDim2.new(0, 5, 0, 8), BackgroundColor3 = C.White, BorderSizePixel = 0, Visible = false, ZIndex = 4 }, sbScroll)
	UI.Corner(indicator, "pill")
	UI.Gradient(indicator, theme.Accent, theme.Accent2, 90)

	-- Tarjeta de perfil inferior izquierda
	local prof = UI.New("Frame", { Size = UDim2.new(1, -16, 0, 56), Position = UDim2.new(0, 8, 1, -64), BackgroundColor3 = C.Card, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 3 }, sbPanel)
	UI.Corner(prof, 11)
	UI.Stroke(prof, C.Border, 1, 0.35)

	local avBox = UI.New("Frame", { Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(0, 9, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = C.Elevated, ZIndex = 3 }, prof)
	UI.Corner(avBox, "pill")
	UI.Gradient(UI.Stroke(avBox, C.White, 1.4, 0.15), theme.Accent, theme.Accent2, 45)
	local avImg = UI.New("ImageLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=60&h=60", ZIndex = 3 }, avBox)
	UI.Corner(avImg, "pill")
	local onDot = UI.New("Frame", { Size = UDim2.new(0, 8, 0, 8), Position = UDim2.new(1, -1, 1, -1), AnchorPoint = Vector2.new(1, 1), BackgroundColor3 = C.Success, BorderSizePixel = 0, ZIndex = 4 }, avBox)
	UI.Corner(onDot, "pill")
	UI.Stroke(onDot, C.Card, 1.5, 0)

	local function pTxt(y, h, txt, col, font, maxS)
		local l = UI.New("TextLabel", { Size = UDim2.new(1, -54, 0, h), Position = UDim2.new(0, 50, 0, y), BackgroundTransparency = 1, Text = txt, TextColor3 = col, Font = font, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, prof)
		UI.New("UITextSizeConstraint", { MaxTextSize = maxS }, l)
		return l
	end
	pTxt(8, 14, LocalPlayer.DisplayName, C.Text, Enum.Font.GothamBold, 12)
	pTxt(23, 12, "@" .. LocalPlayer.Name, C.TextMuted, Enum.Font.Gotham, 10)
	local sessLbl = pTxt(37, 11, "Session 00:00", C.TextDim, Enum.Font.GothamMedium, 9)

	local tStart = os.time()
	task.spawn(function()
		while not cleanup.isCleaned and sessLbl.Parent do
			sessLbl.Text = "Session " .. UI.FormatTime(os.time() - tStart)
			task.wait(1)
		end
	end)

	local content = UI.New("Frame", { Size = UDim2.new(1, -(Config.SidebarWidth + 16), 1, -(Config.TopBarHeight + 14)), Position = UDim2.new(0, Config.SidebarWidth + 8, 0, Config.TopBarHeight + 7), BackgroundTransparency = 1, ZIndex = 2 }, main)

	-- Contenedor de notificaciones (Toasts) abajo a la derecha
	local toastBox = UI.New("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -18), Size = UDim2.new(0, 280, 1, -36), BackgroundTransparency = 1, ZIndex = 20 }, screenGui)
	UI.New("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, toastBox)

	-- Construimos el objeto Window con toda su API
	local self = setmetatable({
		ScreenGui = screenGui, MainFrame = main, Cleanup = cleanup, Theme = theme,
		_title = title, _wrapper = wrapper, _winScale = winScale, _logo = logo, _logoScale = logoScale,
		_backdrop = backdrop, _modal = modal, _modalScale = modalScale, _modalMsg = modalMsg,
		_tabList = tabList, _indicator = indicator, _content = content, _toastBox = toastBox,
		_sbOrder = 0, _toastOrder = 0, _animating = false, _minimized = false, _modalOpen = false,
	}, Window)

	-- Conectamos acciones de ventana, modal y atajo de teclado
	btnMin.MouseButton1Click:Connect(function() self:Minimize() end)
	UI.MakeDraggable(logo, logo, cleanup, function() self:Restore() end)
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

	-- Animación de apertura elástica
	UI.Tween(winScale, TW.Spring, { Scale = 1 })
	return self
end

-- ============================================================================
-- 6. ZONA DE TRABAJO (Aquí armas tus pestañas y funciones en Gxe Hub)
-- ============================================================================
-- Temas disponibles: "Obsidian", "Monochrome", "CyberCyan", "Emerald", "Crimson"
local hub = GxeUI.CreateWindow({
	Title        = "Gxe Hub",
	Version      = "v2.0",
	Subtitle     = "Obsidian Glass Edition",
	Theme        = "Obsidian",
	LogoAssetId  = Config.LogoAssetId,
	ToggleKey    = Enum.KeyCode.RightControl,
	CloseMessage = "¿Seguro que quieres cerrar Gxe Hub?",
})

local tabInicio    = hub:AddTab("Inicio", { Icon = "*", Subtitle = "Resumen general y controles principales" })
local tabControles = hub:AddTab("Controles", { Icon = "+", Subtitle = "Sliders, inputs y listas desplegables" })
hub:AddSidebarSeparator()
local tabPronto    = hub:AddTab("Próximamente", { Locked = true })
hub:AddSidebarSeparator()
local tabCreditos  = hub:AddTab("Créditos", { Icon = "i", Subtitle = "Información de Gxe Hub" })

-- --- INICIO ---
local banner = tabInicio:AddProfileBanner({
	Title = LocalPlayer.DisplayName,
	Lines = {
		"Usuario: @" .. LocalPlayer.Name,
		"ID: " .. tostring(LocalPlayer.UserId),
		"Estado: Gxe Hub listo",
	},
})

tabInicio:AddSeparator()
tabInicio:AddSectionTitle("Acciones Rápidas")

tabInicio:AddButton({
	Title = "Probar Notificación",
	Description = "Lanza un aviso flotante en la esquina inferior derecha",
	Badge = "TEST",
	Callback = function()
		banner:SetLine(3, "Estado: Notificación enviada")
		hub:Notify({ Title = "Gxe Hub", Message = "¡Todo funcionando súper fluido!", Type = "Success", Duration = 3 })
	end,
})

local ejemploActivo = false
tabInicio:AddToggle({
	Title = "Interruptor de Ejemplo",
	Description = "Enciende o apaga un bucle seguro que se detiene al cerrar",
	Default = false,
	Callback = function(activado)
		ejemploActivo = activado
		hub:Notify({
			Title = "Interruptor",
			Message = activado and "Opción activada." or "Opción desactivada.",
			Type = activado and "Info" or "Warning",
			Duration = 2.2,
		})
		if activado then
			task.spawn(function()
				while ejemploActivo and not hub.Cleanup.isCleaned do
					task.wait(1)
				end
			end)
		end
	end,
})

-- --- CONTROLES ---
tabControles:AddSectionTitle("Sliders y Entradas")
local estadoLabel = tabControles:AddLabel("Estado actual: esperando interacción...")

tabControles:AddSlider({
	Title = "Nivel de Intensidad",
	Description = "Arrastra la barra con el ratón o el dedo",
	Min = 0, Max = 100, Default = 50, Step = 5, Suffix = "%",
	Callback = function(valor)
		estadoLabel:SetText("Intensidad ajustada a: " .. tostring(valor) .. "%")
	end,
})

tabControles:AddInputToggle({
	Title = "Valor Numérico",
	Placeholder = "0 - 100",
	NumbersOnly = true, MaxValue = 100,
	Callback = function(activado, texto)
		estadoLabel:SetText("Input: " .. (activado and "ON" or "OFF") .. " | Valor: " .. (texto ~= "" and texto or "vacío"))
	end,
})

tabControles:AddSeparator()
tabControles:AddSectionTitle("Listas Desplegables")

tabControles:AddDropdown({
	Title = "Modo de Operación",
	Options = { "Equilibrado", "Alto Rendimiento", "Silencioso" },
	Callback = function(opcion) estadoLabel:SetText("Modo seleccionado: " .. opcion) end,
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
		estadoLabel:SetText("Jugador: " .. displayName .. " (@" .. username .. ")")
	end,
})

tabControles:AddSeparator()
tabControles:AddSectionTitle("Elemento Bloqueado")
tabControles:AddToggle({ Title = "Módulo en Desarrollo", Description = "Control bloqueado (`Locked = true`)", Locked = true })

-- --- CRÉDITOS ---
tabCreditos:AddSectionTitle("Gxe Hub Framework")
tabCreditos:AddLabel("Autor: Lianh")
tabCreditos:AddLabel("Diseño: Obsidian Glass UI v2.0")
tabCreditos:AddLabel("Atajo de teclado: RightControl (ocultar / mostrar)")
tabCreditos:AddSeparator()
tabCreditos:AddSectionTitle("Guía Rápida")
tabCreditos:AddLabel("Edita la SECCIÓN 6 para agregar tus propias pestañas y funciones.")

-- Arranca mostrando la pestaña Inicio y un aviso de bienvenida
hub:SelectTab(tabInicio)
hub:Notify({ Title = "Gxe Hub v2.0", Message = "Interfaz cargada. Pulsa RightControl para ocultar/mostrar.", Type = "Info", Duration = 3.5 })
