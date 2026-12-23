-- GrillaPlacas 0.9 - Nucleo
-- Grilla de placas enemigas (nameplate1..N) con celdas seguras.
-- Cada celda tiene una unidad FIJA, asi que el click-cast nunca apunta a otro mob.
-- El acomodado (que no queden huecos) corre en el entorno seguro, por eso funciona en combate.

local GP = {}
_G.GrillaPlacas = GP

GP.MAX_TOKENS = 40
GP.MAX_DOTS = 6
GP.celdas = {}
GP.casteando = {}
GP.main = nil
GP.listo = false

local LAYOUT_DEF = {
	x = nil, y = nil,
	posiciones = 12,
	columnas = 1,
	ancho = 180,
	alto = 30,
	sepH = 2,
	sepV = 3,
	fuenteTam = 12,
	estilo = 4,
	escala = 1,
	soloCombate = false,
	soloEnemigos = true,
	maxDots = 3,
	iconoPos = "dentro",
	mostrarRetrato = true,
	mostrarCasteo = true,
	mostrarAgro = true,
	anchoAgro = 5,
	altoCasteo = 0,   -- dentro | fuera | abajo
	barraRoja = false,
	iconoTam = 0,         -- 0 = automatico
	avisoDot = 30,        -- %% restante para que el icono se ponga en rojo
	mostrarVidaTexto = true,
	mostrarMarca = true,
	hechizoRango = "",
	bloqueada = true,
	maxTokens = 40,
	modoCast = "spell",
}

local BINDS_DEF = {
	["1"] = { tipo = "target" },
	["2"] = { tipo = "focus" },
}

local function copiarDefaults(dest, def)
	for k, v in pairs(def) do
		if dest[k] == nil then
			if type(v) == "table" then
				dest[k] = {}
				copiarDefaults(dest[k], v)
			else
				dest[k] = v
			end
		end
	end
	return dest
end

function GP:Msg(texto)
	DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99GrillaPlacas|r " .. tostring(texto))
end

------------------------------------------------------------------
-- Deteccion del parche
------------------------------------------------------------------
function GP:TieneAPI()
	if type(C_NamePlate) ~= "table" then return false end
	if type(C_NamePlate.GetNamePlates) ~= "function" and type(C_NamePlate.GetNamePlateForUnit) ~= "function" then
		return false
	end
	return true
end

GP.LINK_PARCHE = "github.com/noname08662/awesome_wotlk/releases/tag/v39"

-- Avisa si falta el parche o si es el equivocado. El original de FrostAtom
-- (2022) se llama igual y tambien trae C_NamePlate, pero con ese las celdas
-- aparecen y el hechizo no sale. Se lo reconoce porque no tiene
-- UnitTokenFromGUID. Devuelve true si hubo algo para avisar.
function GP:AvisarParche()
	if not self:TieneAPI() then
		self:Msg("|cffff5555No encuentro el parche del cliente.|r Sin el, la grilla no funciona.")
	elseif type(UnitTokenFromGUID) ~= "function" then
		self:Msg("|cffff5555Tenes otra version del parche,|r seguramente la de FrostAtom. Con esa las celdas aparecen, pero al clickearlas el hechizo no sale.")
	else
		return false
	end
	self:Msg("El addon esta probado con la 39 de noname08662: |cffffff00" .. self.LINK_PARCHE .. "|r")
	self:Msg("Es de otro autor. Instalarla corre por tu cuenta.")
	return true
end

------------------------------------------------------------------
-- Posiciones
------------------------------------------------------------------
function GP:PosDeIndice(i)
	local l = self.db
	local col = (i - 1) % l.columnas
	local fila = math.floor((i - 1) / l.columnas)
	local x = col * (l.ancho + l.sepH)
	local y = -fila * (l.alto + l.sepV)
	return x, y
end

------------------------------------------------------------------
-- Celdas
------------------------------------------------------------------
local BD_CELDA = {
	bgFile = "Interface\\Buttons\\WHITE8x8",
	edgeFile = "Interface\\Buttons\\WHITE8x8",
	edgeSize = 1,
	insets = { left = 1, right = 1, top = 1, bottom = 1 },
}
local BD_ICONO = {
	bgFile = "Interface\\Buttons\\WHITE8x8",
	edgeFile = "Interface\\Buttons\\WHITE8x8",
	edgeSize = 1,
}

local function fuenteUI()
	return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
end

-- Tamanos y ubicacion de todo lo que depende del ancho/alto/cantidad de iconos.
-- Se llama al crear la celda y cada vez que se mueve un slider del panel.
-- Las 8 marcas de banda viven en una sola textura de 4x2.
-- 1 estrella, 2 circulo, 3 rombo, 4 triangulo, 5 luna, 6 cuadrado, 7 cruz, 8 calavera.
GP.TEX_MARCA = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
function GP:CoordsMarca(i)
	local col = (i - 1) % 4
	local fila = math.floor((i - 1) / 4)
	return col * 0.25, (col + 1) * 0.25, fila * 0.25, (fila + 1) * 0.25
end

-- El nombre se corre a la derecha cuando la celda muestra marca de banda.
-- Se llama al armar la celda y cada vez que la marca aparece o desaparece.
function GP:AcomodarNombre(c, conMarca)
	local l = self.db
	local corr = 0
	if conMarca then corr = (c.ladoMarca or 0) + 2 end
	local ancho = (c.anchoNombreBase or 20) - corr
	if ancho < 16 then ancho = 16 end
	c.nombre:ClearAllPoints()
	c.nombre:SetPoint(c.anclaNombre or "LEFT", c, c.anclaNombre or "LEFT",
		(c.xNombre or 5) + corr, c.yNombre or 0)
	c.nombre:SetWidth(ancho)
	c.nombre:SetHeight(l.fuenteTam + 3)
	c.maxChars = math.max(3, math.floor(ancho / (l.fuenteTam * 0.55)))
end

function GP:MedidasCelda(c)
	local l = self.db
	local n = math.min(l.maxDots or 0, GP.MAX_DOTS)
	local gap = 2
	local pos = l.iconoPos or "dentro"
	local fnt = fuenteUI()

	c:SetWidth(l.ancho)
	c:SetHeight(l.alto)

	-- Lo que le comen a la celda los agregados: la franja de amenaza y el
	-- retrato por la izquierda, la barra de casteo por abajo. Todo lo demas
	-- se reparte lo que queda, asi el nombre y los iconos nunca se salen.
	local wAgro = 0
	if l.mostrarAgro then wAgro = math.max(3, l.anchoAgro or 5) end

	local hCast = 0
	if l.mostrarCasteo then
		hCast = l.altoCasteo or 0
		if hCast <= 0 then hCast = math.floor(l.alto * 0.30) end
		if hCast < 7 then hCast = 7 end
		if hCast > l.alto - 12 then hCast = math.max(6, l.alto - 12) end
	end

	-- el retrato toma el alto entero de la celda, la barra de casteo arranca
	-- a su derecha y no le pasa por debajo
	local ladoRet = 0
	if l.mostrarRetrato then
		ladoRet = l.alto - 6
		if ladoRet < 8 then ladoRet = 0 end
	end

	local xIzq = wAgro
	if ladoRet > 0 then xIzq = xIzq + ladoRet + 2 end
	local dy = math.floor(hCast / 2)
	c.hCast, c.xIzq, c.altoAgro, c.ladoRet = hCast, xIzq, l.alto - 4, ladoRet

	c.vida:ClearAllPoints()
	c.vida:SetPoint("TOPLEFT", c, "TOPLEFT", 2 + xIzq, -2)
	c.vida:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -2, 2 + hCast)

	c.agro:ClearAllPoints()
	if wAgro > 0 then
		c.agro:SetWidth(wAgro)
		c.agro:SetHeight(c.altoAgro)
		c.agro:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 2, 2)
	else
		c.agro:Hide()
		c.agroTxt:Hide()
		c.vent = nil
	end

	if ladoRet > 0 then
		c.marcoRet:ClearAllPoints()
		c.marcoRet:SetWidth(ladoRet + 2)
		c.marcoRet:SetHeight(ladoRet + 2)
		c.marcoRet:SetPoint("TOPLEFT", c, "TOPLEFT", 2 + wAgro, -2)
		c.ret:ClearAllPoints()
		c.ret:SetWidth(ladoRet)
		c.ret:SetHeight(ladoRet)
		c.ret:SetPoint("TOPLEFT", c.marcoRet, "TOPLEFT", 1, -1)
	else
		c.marcoRet:Hide()
		c.ret:Hide()
		c.retGuid = nil
	end

	if hCast > 0 then
		local tamCast = math.max(7, math.min(l.fuenteTam - 1, hCast - 2))
		c.cast:ClearAllPoints()
		c.cast:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 2 + xIzq, 2)
		c.cast:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -2, 2)
		c.cast:SetHeight(hCast - 1)
		c.castTxt:SetFont(fnt, tamCast, "OUTLINE")
		c.castIco:ClearAllPoints()
		c.castIco:SetWidth(hCast - 2)
		c.castIco:SetHeight(hCast - 2)
		c.castIco:SetPoint("RIGHT", c.cast, "RIGHT", -1, 0)
		c.agroTxt:SetFont(fnt, tamCast, "OUTLINE")
		c.agroTxt:ClearAllPoints()
		c.agroTxt:SetPoint("RIGHT", c.cast, "RIGHT", -(hCast + 2), 0)
		c.maxCharsCast = math.max(4, math.floor((l.ancho - xIzq - hCast - 34) / (tamCast * 0.55)))
	else
		c.cast:Hide()
		c.agroTxt:SetFont(fnt, math.max(8, l.fuenteTam - 2), "OUTLINE")
		c.agroTxt:ClearAllPoints()
		c.agroTxt:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -4, 3)
	end
	c.nombre:SetFont(fnt, l.fuenteTam, "OUTLINE")
	c.pct:SetFont(fnt, l.fuenteTam, "OUTLINE")

	-- Reparto del ancho. Primero se reserva lugar para el nombre y el %,
	-- recien despues se decide cuanto puede medir cada icono. Asi nunca
	-- quedan el texto o el numero empujados fuera de la celda.
	local anchoPct = 0
	if l.mostrarVidaTexto then anchoPct = math.floor(l.fuenteTam * 2.4) end
	local minNombre = math.floor(l.fuenteTam * 4)

	local lado
	if pos == "abajo" then
		-- Los iconos van abajo y envuelven en varias filas si no entran.
		-- Se elige el lado mas grande cuyas filas quepan sin tapar el nombre.
		local altoTexto = l.fuenteTam + 7
		local hDisp = l.alto - altoTexto - 3 - hCast
		local maxCand = math.min(30, math.max(10, math.floor(l.alto * 0.55)))
		lado = 10
		if n > 0 then
			for cand = maxCand, 10, -1 do
				local porFila = math.max(1, math.floor((l.ancho - 4 + gap) / (cand + gap)))
				local filas = math.ceil(n / porFila)
				if filas * cand + (filas - 1) * gap <= hDisp then
					lado = cand
					break
				end
			end
		end
	elseif pos == "fuera" then
		lado = l.alto
	else
		local libre = l.ancho - 12 - anchoPct - minNombre - xIzq
		if libre < 0 then libre = 0 end
		lado = math.floor((libre - (n - 1) * gap) / math.max(n, 1))
		if lado > l.alto - 6 - hCast then lado = l.alto - 6 - hCast end
		if lado < 10 then lado = 10 end
	end

	-- tamano fijado a mano desde el panel
	if l.iconoTam and l.iconoTam > 0 then lado = l.iconoTam end

	local porFila = math.max(n, 1)
	if pos == "abajo" then
		porFila = math.max(1, math.floor((l.ancho - 4 + gap) / (lado + gap)))
	end
	GP.ladoIcono = lado
	GP.filasIcono = 0
	if n > 0 then GP.filasIcono = math.ceil(n / porFila) end

	local bloque = 0
	if n > 0 then bloque = n * lado + (n - 1) * gap end

	for i = 1, GP.MAX_DOTS do
		local d = c.dots[i]
		d:ClearAllPoints()
		d.stacks:SetFont(fnt, l.fuenteTam, "OUTLINE")
		if i > n then
			d:Hide()
		else
			d:SetWidth(lado)
			d:SetHeight(lado)
			if pos == "abajo" then
				local fila = math.floor((i - 1) / porFila)
				local col = (i - 1) % porFila
				d:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT",
					2 + xIzq + col * (lado + gap), 2 + hCast + fila * (lado + gap))
			elseif i == 1 then
				if pos == "fuera" then
					d:SetPoint("LEFT", c, "RIGHT", 3, dy)
				else
					d:SetPoint("LEFT", c, "LEFT", l.ancho - 3 - bloque, dy)
				end
			else
				d:SetPoint("LEFT", c.dots[i - 1], "RIGHT", gap, 0)
			end
		end
	end

	-- marca de banda: cuadrada, pegada al borde izquierdo, nunca mas alta
	-- que el renglon del nombre
	local ladoMarca = math.max(10, math.min(l.alto - 6 - hCast, l.fuenteTam + 6))
	c.ladoMarca = ladoMarca
	c.marca:SetWidth(ladoMarca)
	c.marca:SetHeight(ladoMarca)
	c.marca:ClearAllPoints()

	c.pct:ClearAllPoints()
	local anchoNombre
	if pos == "abajo" then
		-- nombre arriba izquierda, vida arriba derecha, iconos pisando abajo
		c.anclaNombre, c.xNombre, c.yNombre = "TOPLEFT", 5, -3
		c.marca:SetPoint("TOPLEFT", c, "TOPLEFT", 3 + xIzq, -2)
		c.pct:SetPoint("TOPRIGHT", c, "TOPRIGHT", -5, -3)
		anchoNombre = l.ancho - 48 - xIzq
	elseif pos == "fuera" then
		c.anclaNombre, c.xNombre, c.yNombre = "LEFT", 5 + xIzq, dy
		c.marca:SetPoint("LEFT", c, "LEFT", 3 + xIzq, dy)
		c.pct:SetPoint("RIGHT", c, "RIGHT", -5, dy)
		anchoNombre = l.ancho - 36 - xIzq
	else
		-- el % se recuesta contra el bloque de iconos, nunca fuera de la celda
		local xPct = l.ancho - 3 - bloque - 4
		if xPct < xIzq + anchoPct + 8 then xPct = xIzq + anchoPct + 8 end
		c.anclaNombre, c.xNombre, c.yNombre = "LEFT", 5 + xIzq, dy
		c.marca:SetPoint("LEFT", c, "LEFT", 3 + xIzq, dy)
		c.pct:SetPoint("RIGHT", c, "LEFT", xPct, dy)
		anchoNombre = xPct - anchoPct - 7 - xIzq
	end
	if anchoNombre < 20 then anchoNombre = 20 end
	c.anchoNombreBase = anchoNombre
	GP:AcomodarNombre(c, c.marcaActual ~= nil)
end

-- Presets de aspecto. 1 = barra con gradiente e iconos a la derecha.
-- 2 = parecido a iTargetingFrames: dos columnas, barra roja, iconos pisando abajo.
function GP:Estilo(n)
	local l = GP.db
	if n == 2 then
		l.ancho, l.alto = 150, 46
		l.columnas, l.maxDots = 2, 3
		l.iconoPos, l.barraRoja = "abajo", true
		l.fuenteTam, l.sepH, l.sepV = 13, 2, 2
	elseif n == 3 then
		-- compacto: celdas casi cuadradas, bloque chico en pantalla
		l.ancho, l.alto = 110, 42
		l.columnas, l.maxDots = 3, 3
		l.iconoPos, l.barraRoja = "abajo", true
		l.fuenteTam, l.sepH, l.sepV = 11, 2, 2
	else
		l.ancho, l.alto = 180, 30
		l.columnas, l.maxDots = 1, 3
		l.iconoPos, l.barraRoja = "dentro", false
		l.fuenteTam, l.sepH, l.sepV = 12, 2, 3
	end
	GP:RearmarTodo()
end

-- Vuelve todo a como viene, menos el lugar de la grilla y los clicks
function GP:DeFabrica()
	for k, v in pairs(LAYOUT_DEF) do
		if k ~= "maxTokens" and k ~= "bloqueada" then GP.db[k] = v end
	end
	GP:AplicarBinds()
	GP:RearmarTodo()
end

local function crearCelda(token, indice)
	local l = GP.db
	local fnt, tam = fuenteUI(), l.fuenteTam
	local c = CreateFrame("Button", "GrillaPlacasCelda" .. indice, GP.main, "SecureActionButtonTemplate")
	c:SetWidth(l.ancho)
	c:SetHeight(l.alto)
	c:Hide()
	c:SetAttribute("unit", token)
	c:RegisterForClicks("AnyDown")
	c.token = token
	c.indice = indice

	c:SetBackdrop(BD_CELDA)
	c:SetBackdropColor(0, 0, 0, 1)
	c:SetBackdropBorderColor(0, 0, 0, 1)

	local vida = CreateFrame("StatusBar", nil, c)
	vida:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
	vida:SetMinMaxValues(0, 100)
	vida:SetValue(100)
	vida:SetPoint("TOPLEFT", c, "TOPLEFT", 2, -2)
	vida:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -2, 2)
	vida:SetStatusBarColor(0.15, 0.7, 0.2)
	c.vida = vida

	local fondo = vida:CreateTexture(nil, "BACKGROUND")
	fondo:SetAllPoints(vida)
	fondo:SetTexture("Interface\\Buttons\\WHITE8x8")
	fondo:SetVertexColor(0.09, 0.09, 0.09, 1)

	-- brillo arriba, para que la barra no quede plana (estetica Blizzard)
	local brillo = vida:CreateTexture(nil, "OVERLAY")
	brillo:SetTexture("Interface\\Buttons\\WHITE8x8")
	brillo:SetPoint("TOPLEFT", vida, "TOPLEFT", 0, 0)
	brillo:SetPoint("TOPRIGHT", vida, "TOPRIGHT", 0, 0)
	brillo:SetHeight(math.max(2, math.floor((l.alto - 4) / 3)))
	brillo:SetVertexColor(1, 1, 1, 0.10)

	local pct = vida:CreateFontString(nil, "OVERLAY")
	pct:SetFont(fnt, tam, "OUTLINE")
	pct:SetPoint("RIGHT", vida, "RIGHT", -4, 0)
	pct:SetTextColor(1, 1, 1)
	c.pct = pct

	local nombre = vida:CreateFontString(nil, "OVERLAY")
	nombre:SetFont(fnt, tam, "OUTLINE")
	nombre:SetPoint("LEFT", vida, "LEFT", 5, 0)
	nombre:SetJustifyH("LEFT")
	nombre:SetTextColor(1, 1, 1)
	c.nombre = nombre

	-- marca de banda (calavera, cuadrado, luna...). Se ubica en MedidasCelda
	-- y se prende o apaga en el refresco.
	local marca = vida:CreateTexture(nil, "OVERLAY")
	marca:SetTexture(GP.TEX_MARCA)
	marca:Hide()
	c.marca = marca
	c.marcaActual = nil

	-- franja de amenaza, pegada al borde izquierdo. La altura cuenta cuanta
	-- ventaja le sacas al que te sigue, el color dice si lo tenes o no.
	local agro = c:CreateTexture(nil, "ARTWORK")
	agro:SetTexture("Interface\\Buttons\\WHITE8x8")
	agro:Hide()
	c.agro = agro

	-- retrato del add. Se pinta solo cuando la celda cambia de unidad.
	local marcoRet = c:CreateTexture(nil, "BACKGROUND")
	marcoRet:SetTexture("Interface\\Buttons\\WHITE8x8")
	marcoRet:SetVertexColor(0, 0, 0, 1)
	marcoRet:Hide()
	c.marcoRet = marcoRet

	local ret = c:CreateTexture(nil, "ARTWORK")
	-- recorte del borde del retrato: la cara llena el cuadrado y se ve mas nitida
	ret:SetTexCoord(0.15, 0.85, 0.15, 0.85)
	ret:Hide()
	c.ret = ret
	c.retGuid = nil

	-- barra de casteo, abajo de la vida
	local cast = CreateFrame("StatusBar", nil, c)
	cast:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
	cast:SetMinMaxValues(0, 1)
	cast:SetValue(0)
	cast:SetStatusBarColor(0.79, 0.64, 0.15)
	cast:Hide()
	c.cast = cast

	local castBg = cast:CreateTexture(nil, "BACKGROUND")
	castBg:SetAllPoints(cast)
	castBg:SetTexture("Interface\\Buttons\\WHITE8x8")
	castBg:SetVertexColor(0.12, 0.12, 0.12, 1)

	local castTxt = cast:CreateFontString(nil, "OVERLAY")
	castTxt:SetFont(fnt, math.max(8, tam - 2), "OUTLINE")
	castTxt:SetPoint("LEFT", cast, "LEFT", 3, 0)
	castTxt:SetJustifyH("LEFT")
	castTxt:SetTextColor(1, 1, 1)
	c.castTxt = castTxt

	local castIco = cast:CreateTexture(nil, "OVERLAY")
	castIco:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	castIco:Hide()
	c.castIco = castIco

	local agroTxt = c:CreateFontString(nil, "OVERLAY")
	agroTxt:SetFont(fnt, math.max(8, tam - 2), "OUTLINE")
	agroTxt:Hide()
	c.agroTxt = agroTxt

	-- resaltado al pasar el mouse
	local hl = vida:CreateTexture(nil, "ARTWORK")
	hl:SetAllPoints(vida)
	hl:SetTexture("Interface\\Buttons\\WHITE8x8")
	hl:SetVertexColor(1, 1, 1, 0.22)
	hl:Hide()
	c.hl = hl

	-- iconos de los DoTs propios (pool fijo, se ubican en MedidasCelda)
	c.dots = {}
	for i = 1, GP.MAX_DOTS do
		local d = CreateFrame("Frame", nil, c)
		d:SetFrameLevel(vida:GetFrameLevel() + 2)
		d:Hide()

		d:SetBackdrop(BD_ICONO)
		d:SetBackdropColor(0, 0, 0, 1)
		d:SetBackdropBorderColor(0, 0, 0, 1)

		local ico = d:CreateTexture(nil, "ARTWORK")
		ico:SetPoint("TOPLEFT", d, "TOPLEFT", 1, -1)
		ico:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -1, 1)
		ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		d.ico = ico

		local cd = CreateFrame("Cooldown", nil, d, "CooldownFrameTemplate")
		cd:SetPoint("TOPLEFT", d, "TOPLEFT", 1, -1)
		cd:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -1, 1)
		cd:SetReverse(true)
		d.cd = cd

		local topo = CreateFrame("Frame", nil, d)
		topo:SetAllPoints(d)
		topo:SetFrameLevel(cd:GetFrameLevel() + 1)
		local stacks = topo:CreateFontString(nil, "OVERLAY")
		stacks:SetFont(fnt, tam, "OUTLINE")
		stacks:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -1, 2)
		stacks:SetTextColor(1, 0.9, 0.4)
		d.stacks = stacks

		c.dots[i] = d
	end

	GP:MedidasCelda(c)

	c:SetScript("OnEnter", function(self)
		self.hl:Show()
		if UnitExists(self.token) then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetUnit(self.token)
			GameTooltip:Show()
		end
	end)
	c:SetScript("OnLeave", function(self)
		self.hl:Hide()
		GameTooltip:Hide()
	end)

	return c
end

function GP:SoltarGrilla()
	local m = GP.main
	if not m or InCombatLockdown() then return end
	m:StopMovingOrSizing()
	local x, y = m:GetLeft(), m:GetTop()
	if x and y then
		GP.db.x, GP.db.y = x, y
		m:ClearAllPoints()
		m:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
	end
end

function GP:CrearMain()
	local l = self.db
	local m = CreateFrame("Frame", "GrillaPlacasMain", UIParent, "SecureHandlerStateTemplate")
	local ancho = (l.ancho + l.sepH) * l.columnas
	local filas = math.ceil(l.posiciones / l.columnas)
	m:SetWidth(ancho)
	m:SetHeight((l.alto + l.sepV) * filas)
	if l.x and l.y then
		m:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l.x, l.y)
	else
		m:SetPoint("CENTER", UIParent, "CENTER", -300, 0)
	end
	m:SetScale(l.escala)
	m:SetMovable(true)
	m:EnableMouse(false)
	m:SetClampedToScreen(true)

	m.fondo = m:CreateTexture(nil, "BACKGROUND")
	m.fondo:SetAllPoints(m)
	m.fondo:SetTexture("Interface\\Buttons\\WHITE8x8")
	m.fondo:SetVertexColor(0.4, 0.4, 0.4, 0.4)
	m.fondo:Hide()

	-- siempre arranca fija, aunque la hayas dejado suelta antes de recargar
	l.bloqueada = true
	m:SetScript("OnDragStart", function(self)
		if InCombatLockdown() then return end
		self:StartMoving()
	end)
	m:SetScript("OnDragStop", function() GP:SoltarGrilla() end)
	m:RegisterForDrag("LeftButton")

	m:Execute([[gpVivos = table.new(); gpMostrando = table.new();]])
	self.main = m
end

function GP:CargarPosicionesSeguras()
	local tabla = "gpPos = table.new();"
	for i = 1, GP.MAX_TOKENS do
		local x, y = self:PosDeIndice(i)
		tabla = tabla .. string.format("gpPos[%d] = table.new(%d, %d);", i, x, y)
	end
	self.main:Execute(tabla)

	local visibles = math.min(self.db.posiciones, GP.MAX_TOKENS)
	self.main:SetAttribute("_gpacomodar", string.format([=[
		local maxTok = %d
		for i = 1, %d do
			if gpPos[i] and not gpMostrando[i] then
				for n = 1, maxTok do
					if gpVivos[n] == 0 then
						gpVivos[n] = i
						gpMostrando[i] = n
						local f = self:GetFrameRef("slot" .. n)
						if f then
							f:ClearAllPoints()
							f:SetPoint("TOPLEFT", self, "TOPLEFT", gpPos[i][1], gpPos[i][2])
							f:Show()
						end
						break
					end
				end
			end
		end
	]=], GP.MAX_TOKENS, visibles))
end

function GP:RegistrarDrivers()
	local cond = ",nodead"
	if self.db.soloEnemigos then cond = cond .. ",harm" end
	if self.db.soloCombate then cond = cond .. ",combat" end

	for i = 1, GP.MAX_TOKENS do
		local slot = "slot" .. i
		self.main:SetFrameRef(slot, self.celdas[i])
		self.main:SetAttribute("_onstate-" .. slot, string.format([=[
			local n = %d
			local f = self:GetFrameRef("slot" .. n)
			if newstate == "true" then
				if gpVivos[n] == nil then gpVivos[n] = 0 end
			else
				local p = gpVivos[n]
				if p and p > 0 then gpMostrando[p] = nil end
				gpVivos[n] = nil
				if f then f:Hide() end
			end
			control:RunAttribute("_gpacomodar")
		]=], i))
		RegisterStateDriver(self.main, slot, "[@nameplate" .. i .. ",exists" .. cond .. "] true;")
	end
end

function GP:Reiniciar()
	if InCombatLockdown() then
		self:Msg("En combate no puedo rearmar la grilla. Sali de combate y repeti.")
		return
	end
	for i = 1, GP.MAX_TOKENS do
		UnregisterStateDriver(self.main, "slot" .. i)
	end
	self.main:Execute(string.format([[
		for i = 1, %d do
			local f = self:GetFrameRef("slot"..i)
			if f then f:Hide() end
		end
		gpVivos = table.new()
		gpMostrando = table.new()
	]], GP.MAX_TOKENS))
	self:CargarPosicionesSeguras()
	self:RegistrarDrivers()
	if GP.AplicarBinds then GP:AplicarBinds() end
end

------------------------------------------------------------------
-- Refresco visual (sin eventos de vida para placas, va por OnUpdate)
------------------------------------------------------------------
-- verde -> amarillo -> rojo segun la vida que le queda
local function colorVida(p)
	if p >= 50 then
		local t = (p - 50) / 50
		return 0.90 + (0.15 - 0.90) * t, 0.80 + (0.70 - 0.80) * t, 0.10 + (0.20 - 0.10) * t
	else
		local t = p / 50
		return 0.80 + (0.90 - 0.80) * t, 0.12 + (0.80 - 0.12) * t, 0.12 + (0.10 - 0.12) * t
	end
end

-- cuenta letras y no bytes: las que llevan tilde o la enie ocupan dos, y si se
-- cortan por la mitad el nombre sale roto
local function cortar(texto, maxChars)
	local letras, i, corte = 0, 1, 0
	local largo = string.len(texto)
	while i <= largo do
		local b = string.byte(texto, i)
		local paso = (b >= 240 and 4) or (b >= 224 and 3) or (b >= 192 and 2) or 1
		letras = letras + 1
		if letras == maxChars - 2 then corte = i + paso - 1 end
		i = i + paso
	end
	if letras > maxChars then
		return string.sub(texto, 1, corte) .. ".."
	end
	return texto
end
GP.Cortar = cortar

local acum = 0
-- Cuanta ventaja de amenaza le sacas al que te sigue. Sale de comparar tu
-- amenaza con la del resto del grupo, asi que se calcula cada tanto, no en
-- cada vuelta de pantalla.
local function ventajaAgro(u)
	local _, _, _, _, mio = UnitDetailedThreatSituation("player", u)
	if not mio or mio <= 0 then return nil end
	local n, pre = GetNumRaidMembers(), "raid"
	if n == 0 then n, pre = GetNumPartyMembers(), "party" end
	local mejor = 0
	for i = 1, n do
		local m = pre .. i
		if UnitExists(m) and not UnitIsUnit(m, "player") then
			local _, _, _, _, v = UnitDetailedThreatSituation(m, u)
			if v and v > mejor then mejor = v end
		end
	end
	if mejor <= 0 then return nil end
	return mio / mejor * 100
end

local acumAgro = 0

local function refrescar()
	local l = GP.db
	local spRango = l.hechizoRango
	if spRango == "" then spRango = nil end
	local ahora = GetTime()
	local tocaAgro = false
	if ahora - acumAgro >= 0.4 then
		acumAgro = ahora
		tocaAgro = true
	end

	for i = 1, GP.MAX_TOKENS do
		local c = GP.celdas[i]
		if c and c:IsShown() then
			local u = c.token
			if UnitExists(u) then
				local hp, hpMax = UnitHealth(u), UnitHealthMax(u)
				local p = 100
				if hpMax and hpMax > 0 then
					p = hp / hpMax * 100
					c.vida:SetValue(p)
					if l.mostrarVidaTexto then
						c.pct:SetText(string.format("%d", p))
					else
						c.pct:SetText("")
					end
				end

				-- color por reaccion, como las placas del juego: rojo los hostiles,
				-- amarillo los neutrales y verde los amistosos
				local reac = UnitReaction("player", u)
				if not reac then
					-- algunos clientes no dan la reaccion para las placas: se deduce
					if not UnitCanAttack("player", u) then
						reac = 5
					elseif UnitIsEnemy("player", u) then
						reac = 2
					else
						reac = 4
					end
				end
				-- un neutral que ya esta peleando con vos va en rojo: el amarillo
				-- es para avisar cual todavia no agrediste
				if reac == 4 and UnitAffectingCombat(u) and UnitAffectingCombat("player") then
					reac = 2
				end
				if reac == 4 then
					if l.barraRoja then
						c.vida:SetStatusBarColor(0.85, 0.77, 0.12)
					else
						local f = 0.45 + 0.55 * p / 100
						c.vida:SetStatusBarColor(0.85 * f, 0.77 * f, 0.12 * f)
					end
				elseif reac >= 5 then
					if l.barraRoja then
						c.vida:SetStatusBarColor(0.15, 0.65, 0.2)
					else
						local f = 0.45 + 0.55 * p / 100
						c.vida:SetStatusBarColor(0.15 * f, 0.65 * f, 0.2 * f)
					end
				elseif l.barraRoja then
					c.vida:SetStatusBarColor(0.78, 0.15, 0.15)
				else
					c.vida:SetStatusBarColor(colorVida(p))
				end
				-- marca de banda: solo se toca el frame cuando cambia
				local mk = nil
				if l.mostrarMarca then mk = GetRaidTargetIndex(u) end
				if mk ~= c.marcaActual then
					c.marcaActual = mk
					if mk then
						c.marca:SetTexCoord(GP:CoordsMarca(mk))
						c.marca:Show()
					else
						c.marca:Hide()
					end
					GP:AcomodarNombre(c, mk ~= nil)
				end

				c.nombre:SetText(cortar(UnitName(u) or "", c.maxChars or 10))

				-- borde: objetivo (dorado), foco (azul), normal (negro)
				if UnitIsUnit(u, "target") then
					c:SetBackdropBorderColor(1, 0.82, 0.2, 1)
					c.nombre:SetTextColor(1, 0.95, 0.7)
				elseif UnitIsUnit(u, "focus") then
					c:SetBackdropBorderColor(0.3, 0.6, 1, 1)
					c.nombre:SetTextColor(0.8, 0.9, 1)
				else
					c:SetBackdropBorderColor(0, 0, 0, 1)
					c.nombre:SetTextColor(1, 1, 1)
				end

				-- fuera de rango: fila apagada y borde rojo
				if spRango and IsSpellInRange(spRango, u) == 0 then
					c:SetAlpha(0.42)
					c:SetBackdropBorderColor(0.9, 0.15, 0.15, 1)
				else
					c:SetAlpha(1)
				end

				-- retrato: se pinta una sola vez por add, no en cada vuelta
				if l.mostrarRetrato and c.ret and (c.ladoRet or 0) > 0 then
					local g = UnitGUID(u)
					if g ~= c.retGuid then
						c.retGuid = g
						c.ret:SetTexture(nil)
						if SetPortraitTexture then SetPortraitTexture(c.ret, u) end
						if c.ret:GetTexture() then
							c.ret:Show()
							c.marcoRet:Show()
						else
							c.ret:Hide()
							c.marcoRet:Hide()
							GP.sinRetrato = true
						end
					end
				end

				-- barra de casteo
				if l.mostrarCasteo and c.hCast and c.hCast > 0 then
					local nomC, _, _, texC, ini, fin = UnitCastingInfo(u)
					local canal = false
					if not nomC then
						nomC, _, _, texC, ini, fin = UnitChannelInfo(u)
						canal = (nomC ~= nil)
					end
					if nomC and ini and fin and fin > ini then
						-- los tiempos quedan guardados y el avance lo lleva el
						-- motor cuadro a cuadro, para que la barra corra lisa
						c.castIni, c.castFin, c.castCanal = ini, fin, canal
						GP.casteando[c] = true
						local pasado = GetTime() * 1000 - ini
						if pasado < 0 then pasado = 0 end
						local frac = pasado / (fin - ini)
						if frac > 1 then frac = 1 end
						if canal then frac = 1 - frac end
						c.cast:SetValue(frac)
						if canal then
							c.cast:SetStatusBarColor(0.25, 0.6, 0.85)
						else
							c.cast:SetStatusBarColor(0.79, 0.64, 0.15)
						end
						c.castTxt:SetText(cortar(nomC, c.maxCharsCast or 12))
						if texC then
							c.castIco:SetTexture(texC)
							c.castIco:Show()
						else
							c.castIco:Hide()
						end
						c.cast:Show()
					else
						c.castFin = nil
						GP.casteando[c] = nil
						c.cast:Hide()
					end
				end

				-- amenaza
				if l.mostrarAgro and c.agro then
					local tankeando, estado, escala = UnitDetailedThreatSituation("player", u)
					if estado then
						if tocaAgro then c.vent = ventajaAgro(u) end
						local p = escala or 0
						if p < 8 then p = 8 end
						if p > 100 then p = 100 end
						c.agro:SetHeight(math.max(3, (c.altoAgro or 10) * p / 100))
						-- estado: 3 lo tenes firme, 2 lo tenes pero otro te paso,
						-- 1 no lo tenes pero tenes mas amenaza que el tanque, 0 no lo tenes
						if tankeando then
							if estado == 2 or (c.vent and c.vent < 110) then
								c.agro:SetVertexColor(0.84, 0.75, 0.18)
							else
								c.agro:SetVertexColor(0.3, 0.69, 0.31)
							end
						elseif estado >= 1 then
							c.agro:SetVertexColor(0.85, 0.51, 0.14)
						else
							c.agro:SetVertexColor(0.75, 0.22, 0.17)
						end
						c.agro:Show()
						if c.vent then
							c.agroTxt:SetText(string.format("%d%%", c.vent))
							if tankeando then
								c.agroTxt:SetTextColor(0.45, 0.85, 0.45)
							else
								c.agroTxt:SetTextColor(0.95, 0.55, 0.45)
							end
							c.agroTxt:Show()
						else
							c.agroTxt:Hide()
						end
					else
						c.vent = nil
						c.agro:Hide()
						c.agroTxt:Hide()
					end
				end

				-- mis DoTs
				local puesto = 0
				local idx = 1
				while idx <= 40 and puesto < l.maxDots do
					local nom, _, ico, cuenta, _, dur, exp, quien = UnitAura(u, idx, "HARMFUL")
					if not nom then break end
					if quien == "player" then
						puesto = puesto + 1
						local d = c.dots[puesto]
						d.ico:SetTexture(ico)
						d.ico:SetVertexColor(1, 1, 1)
						if dur and dur > 0 and exp then
							d.cd:SetCooldown(exp - dur, dur)
							d.cd:Show()
							-- por vencer: borde rojo, para ver de una cual hay que refrescar
							if (exp - ahora) / dur <= (l.avisoDot or 30) / 100 then
								d:SetBackdropBorderColor(1, 0.2, 0.2, 1)
							else
								d:SetBackdropBorderColor(0, 0, 0, 1)
							end
						else
							d.cd:Hide()
							d:SetBackdropBorderColor(0, 0, 0, 1)
						end
						if cuenta and cuenta > 1 then
							d.stacks:SetText(cuenta)
						else
							d.stacks:SetText("")
						end
						d:Show()
					end
					idx = idx + 1
				end
				for k = puesto + 1, l.maxDots do
					c.dots[k]:Hide()
				end
			else
				-- el token se fue: no dejar datos viejos en pantalla
				c.nombre:SetText("")
				c.pct:SetText("")
				c.vida:SetValue(0)
				if c.marcaActual ~= nil then
					c.marcaActual = nil
					c.marca:Hide()
					GP:AcomodarNombre(c, false)
				end
				c:SetAlpha(1)
				c:SetBackdropBorderColor(0, 0, 0, 1)
				for k = 1, l.maxDots do c.dots[k]:Hide() end
				c.retGuid = nil
				c.vent = nil
				c.ret:Hide()
				c.marcoRet:Hide()
				c.castFin = nil
				GP.casteando[c] = nil
				c.cast:Hide()
				c.agro:Hide()
				c.agroTxt:Hide()
			end
		end
	end
end

local motor = CreateFrame("Frame")
-- El refresco corre 10 veces por segundo. Si algo falla adentro, sin pcall
-- serian 10 errores por segundo. Se reporta una sola vez y se apaga.
motor:SetScript("OnUpdate", function(self, elapsed)
	if not GP.listo or GP.refrescoRoto then return end

	-- las barras de casteo se mueven en cada cuadro, no diez veces por segundo,
	-- asi avanzan lisas en vez de a saltos. Solo se recorren las que castean.
	for c in pairs(GP.casteando) do
		if c.castFin and c.cast:IsShown() then
			local frac = (GetTime() * 1000 - c.castIni) / (c.castFin - c.castIni)
			if frac < 0 then frac = 0 end
			if frac > 1 then frac = 1 end
			if c.castCanal then frac = 1 - frac end
			c.cast:SetValue(frac)
		end
	end

	acum = acum + elapsed
	if acum < 0.1 then return end
	acum = 0
	local ok, err = pcall(refrescar)
	if not ok then
		GP.refrescoRoto = true
		GP:Msg("|cffff5555Se rompio el refresco de la grilla:|r " .. tostring(err))
		GP:Msg("Lo apague para no llenarte el chat. Hace /reload para reactivarlo.")
	end
end)

------------------------------------------------------------------
-- Arranque
------------------------------------------------------------------
local arranque = CreateFrame("Frame")
arranque:RegisterEvent("ADDON_LOADED")
arranque:RegisterEvent("PLAYER_LOGIN")
arranque:SetScript("OnEvent", function(self, evento, arg1)
	if evento == "ADDON_LOADED" and arg1 == "GrillaPlacas" then
		GrillaPlacasDB = GrillaPlacasDB or {}
		GrillaPlacasPJ = GrillaPlacasPJ or {}
		-- 0.5: medidas nuevas con los iconos adentro, una sola vez
		if GrillaPlacasDB.estilo ~= 4 then
			GrillaPlacasDB.estilo = 4
			GrillaPlacasDB.iconosDentro = nil
			GrillaPlacasDB.ancho = nil
			GrillaPlacasDB.alto = nil
			GrillaPlacasDB.sepV = nil
			GrillaPlacasDB.maxDots = nil
			GrillaPlacasDB.fuenteTam = nil
		end
		-- 1.15: se saco el mouseover automatico por teclas. Si venis de una
		-- version vieja, se limpia lo que habia guardado para no dejar basura.
		if GrillaPlacasDB.modoCast == "tcast" then GrillaPlacasDB.modoCast = "spell" end
		for _, k in ipairs({ "teclas", "teclasBoton", "teclasSlot", "teclasIgnoradas",
		                     "teclasOn", "teclasModo", "volcado" }) do
			GrillaPlacasPJ[k] = nil
		end

		GP.db = copiarDefaults(GrillaPlacasDB, LAYOUT_DEF)
		GP.pj = GrillaPlacasPJ
		GP.MAX_TOKENS = tonumber(GP.db.maxTokens) or 40
		if GP.MAX_TOKENS < 10 then GP.MAX_TOKENS = 10 end
		if GP.MAX_TOKENS > 120 then GP.MAX_TOKENS = 120 end
		GP.pj.binds = GP.pj.binds or {}
		if not next(GP.pj.binds) then
			for k, v in pairs(BINDS_DEF) do
				GP.pj.binds[k] = { tipo = v.tipo, valor = v.valor }
			end
		end
	elseif evento == "PLAYER_LOGIN" then
		if not GP:TieneAPI() then
			GP:AvisarParche()
			GP.sinAPI = true
			return
		end
		GP:CrearMain()
		for i = 1, GP.MAX_TOKENS do
			GP.celdas[i] = crearCelda("nameplate" .. i, i)
		end
		GP:CargarPosicionesSeguras()
		GP:RegistrarDrivers()
		if GP.AplicarBinds then GP:AplicarBinds() end
		GP.listo = true
		GP:AvisarParche()
	end
end)
