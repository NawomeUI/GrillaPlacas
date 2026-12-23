-- GrillaPlacas - Panel de control
-- Todo lo configurable en un solo lugar, en pestanas, para no tener que
-- acordarse de ningun comando.

local GP = GrillaPlacas

local ANCHO_P, ALTO_P = 470, 548

local BD_PANEL = {
	bgFile = "Interface\\Buttons\\WHITE8x8",
	edgeFile = "Interface\\Buttons\\WHITE8x8",
	edgeSize = 1,
	insets = { left = 1, right = 1, top = 1, bottom = 1 },
}
local BD_PLANO = {
	bgFile = "Interface\\Buttons\\WHITE8x8",
	edgeFile = "Interface\\Buttons\\WHITE8x8",
	edgeSize = 1,
	insets = { left = 1, right = 1, top = 1, bottom = 1 },
}

local COL = {
	fondo    = { 0.07, 0.07, 0.08, 0.96 },
	borde    = { 0.26, 0.26, 0.30, 1 },
	barra    = { 0.12, 0.12, 0.14, 1 },
	boton    = { 0.15, 0.15, 0.17, 1 },
	botonLuz = { 0.23, 0.23, 0.26, 1 },
	activo   = { 0.20, 0.34, 0.52, 1 },
	linea    = { 1, 1, 1, 0.07 },
}

local function pintar(f, c) f:SetBackdropColor(c[1], c[2], c[3], c[4]) end

-- boton plano, sin la textura gris de Blizzard
local function botonPlano(padre, texto, x, y, ancho, alto, alClick)
	local b = CreateFrame("Button", nil, padre)
	b:SetWidth(ancho)
	b:SetHeight(alto or 23)
	b:SetPoint("TOPLEFT", padre, "TOPLEFT", x, y)
	b:SetBackdrop(BD_PLANO)
	pintar(b, COL.boton)
	b:SetBackdropBorderColor(unpack(COL.borde))
	b.etq = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.etq:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.etq:SetText(texto)
	b.SetTexto = function(self, t) self.etq:SetText(t) end
	b.Marcar = function(self, on)
		self.activo = on
		if on then
			pintar(self, COL.activo)
			self.etq:SetTextColor(1, 1, 1)
		else
			pintar(self, COL.boton)
			self.etq:SetTextColor(0.78, 0.78, 0.80)
		end
	end
	b:SetScript("OnEnter", function(self)
		if not self.activo then pintar(self, COL.botonLuz) end
	end)
	b:SetScript("OnLeave", function(self)
		if not self.activo then pintar(self, COL.boton) end
	end)
	b:SetScript("OnClick", alClick)
	b:Marcar(false)
	return b
end

local function divisor(padre, x, y, ancho)
	local t = padre:CreateTexture(nil, "ARTWORK")
	t:SetTexture("Interface\\Buttons\\WHITE8x8")
	t:SetVertexColor(unpack(COL.linea))
	t:SetWidth(ancho)
	t:SetHeight(1)
	t:SetPoint("TOPLEFT", padre, "TOPLEFT", x, y)
	return t
end

local function etiqueta(padre, texto, x, y, fuente)
	local f = padre:CreateFontString(nil, "OVERLAY", fuente or "GameFontNormalSmall")
	f:SetPoint("TOPLEFT", padre, "TOPLEFT", x, y)
	f:SetText(texto)
	return f
end

local nSlider = 0
local function slider(padre, texto, x, y, min, max, paso, campo, ancho)
	nSlider = nSlider + 1
	local s = CreateFrame("Slider", "GPPanelSlider" .. nSlider, padre, "OptionsSliderTemplate")
	s:SetPoint("TOPLEFT", padre, "TOPLEFT", x, y)
	s:SetWidth(ancho or 190)
	s:SetMinMaxValues(min, max)
	s:SetValueStep(paso)
	_G[s:GetName() .. "Low"]:SetText(min)
	_G[s:GetName() .. "High"]:SetText(max)
	s.titulo = _G[s:GetName() .. "Text"]
	s.campo, s.texto = campo, texto
	s:SetScript("OnValueChanged", function(self, v)
		v = math.floor(v * 100 + 0.5) / 100
		GP.db[self.campo] = v
		self.titulo:SetText(self.texto .. ": " .. v)
	end)
	s:SetScript("OnMouseUp", function() GP:PedirRearmado() end)
	s:SetBackdrop(BD_PLANO)
	s:SetBackdropColor(0.04, 0.04, 0.05, 1)
	s:SetBackdropBorderColor(0.22, 0.22, 0.25, 1)
	s.titulo:SetTextColor(0.92, 0.92, 0.94)
	return s
end

local nCheck = 0
local function check(padre, texto, x, y, campo, alCambiar)
	nCheck = nCheck + 1
	local c = CreateFrame("CheckButton", "GPPanelCheck" .. nCheck, padre, "OptionsCheckButtonTemplate")
	c:SetPoint("TOPLEFT", padre, "TOPLEFT", x, y)
	_G[c:GetName() .. "Text"]:SetText(texto)
	c.campo = campo
	c:SetScript("OnClick", function(self)
		local v = self:GetChecked() and true or false
		if alCambiar then
			alCambiar(v)
		else
			GP.db[self.campo] = v
			GP:PedirRearmado()
		end
	end)
	return c
end

local function boton(padre, texto, x, y, ancho, alClick)
	return botonPlano(padre, texto, x, y, ancho, 23, alClick)
end

local nEB = 0
local function caja(padre, x, y, ancho, alAceptar)
	nEB = nEB + 1
	local e = CreateFrame("EditBox", "GPPanelEB" .. nEB, padre, "InputBoxTemplate")
	e:SetPoint("TOPLEFT", padre, "TOPLEFT", x, y)
	e:SetWidth(ancho)
	e:SetHeight(18)
	e:SetAutoFocus(false)
	e:SetScript("OnEnterPressed", function(self)
		alAceptar(self)
		self:ClearFocus()
	end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	return e
end

------------------------------------------------------------------
-- cartel de confirmacion propio, para no usar el gris de Blizzard
function GP:Confirmar(texto, alAceptar, alCancelar)
	local d = GP.cartel
	if not d then
		d = CreateFrame("Frame", "GrillaPlacasCartel", UIParent)
		d:SetWidth(360)
		d:SetHeight(150)
		d:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
		d:SetFrameStrata("FULLSCREEN_DIALOG")
		d:SetBackdrop(BD_PANEL)
		pintar(d, COL.fondo)
		d:SetBackdropBorderColor(unpack(COL.borde))
		d:EnableMouse(true)

		local barra = CreateFrame("Frame", nil, d)
		barra:SetPoint("TOPLEFT", d, "TOPLEFT", 1, -1)
		barra:SetPoint("TOPRIGHT", d, "TOPRIGHT", -1, -1)
		barra:SetHeight(26)
		barra:SetBackdrop(BD_PLANO)
		pintar(barra, COL.barra)
		barra:SetBackdropBorderColor(0, 0, 0, 0)
		local tit = barra:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		tit:SetPoint("LEFT", barra, "LEFT", 10, 0)
		tit:SetText("GrillaPlacas")

		d.txt = d:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		d.txt:SetPoint("TOPLEFT", d, "TOPLEFT", 16, -40)
		d.txt:SetWidth(328)
		d.txt:SetJustifyH("LEFT")
		d.txt:SetJustifyV("TOP")

		d.si = botonPlano(d, "Si, apagarlo", 16, -106, 160, 26, function()
			d.acepto = true
			d:Hide()
			if d.alAceptar then d.alAceptar() end
		end)
		d.no = botonPlano(d, "Cancelar", 184, -106, 160, 26, function() d:Hide() end)
		-- cerrarlo con Escape vale como cancelar
		d:SetScript("OnHide", function(self)
			if not self.acepto and self.alCancelar then self.alCancelar() end
		end)
		tinsert(UISpecialFrames, "GrillaPlacasCartel")
		GP.cartel = d
	end
	d.txt:SetText(texto)
	d.alAceptar, d.alCancelar = alAceptar, alCancelar
	d.acepto = false
	d:Show()
	d:Raise()
end

function GP:CrearPanel()
	local p = CreateFrame("Frame", "GrillaPlacasPanel", UIParent)
	p:SetWidth(ANCHO_P)
	p:SetHeight(ALTO_P)
	p:SetPoint("CENTER")
	p:SetBackdrop(BD_PANEL)
	pintar(p, COL.fondo)
	p:SetBackdropBorderColor(unpack(COL.borde))
	p:SetMovable(true)
	p:EnableMouse(true)
	p:RegisterForDrag("LeftButton")
	p:SetScript("OnDragStart", function(self) self:StartMoving() end)
	p:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
	p:SetFrameStrata("DIALOG")
	p:Hide()
	tinsert(UISpecialFrames, "GrillaPlacasPanel")

	local barra = p:CreateTexture(nil, "ARTWORK")
	barra:SetTexture("Interface\\Buttons\\WHITE8x8")
	barra:SetVertexColor(unpack(COL.barra))
	barra:SetPoint("TOPLEFT", p, "TOPLEFT", 1, -1)
	barra:SetPoint("TOPRIGHT", p, "TOPRIGHT", -1, -1)
	barra:SetHeight(34)

	local tit = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	tit:SetPoint("TOPLEFT", p, "TOPLEFT", 14, -11)
	tit:SetText("GrillaPlacas  |cff888888" .. ((GetAddOnMetadata and GetAddOnMetadata("GrillaPlacas", "Version")) or "") .. "|r")
	tit:SetTextColor(1, 0.82, 0.2)

	local cerrar = CreateFrame("Button", nil, p, "UIPanelCloseButton")
	cerrar:SetPoint("TOPRIGHT", p, "TOPRIGHT", -4, -3)

	------------------------------------------------------------------
	-- Pestanas
	------------------------------------------------------------------
	local NOMBRES = { "Grilla", "Aspecto", "Clicks", "Extras" }
	p.hojas, p.pestanas = {}, {}

	local function mostrarHoja(n)
		for i, h in ipairs(p.hojas) do
			if i == n then h:Show() else h:Hide() end
			p.pestanas[i]:Marcar(i == n)
		end
		p.hojaActiva = n
		GP:RefrescarPanel()
	end
	p.MostrarHoja = mostrarHoja

	local anchoPest = math.floor((ANCHO_P - 28 - (#NOMBRES - 1) * 4) / #NOMBRES)
	for i, nom in ipairs(NOMBRES) do
		local b = botonPlano(p, nom, 14 + (i - 1) * (anchoPest + 4), -42, anchoPest, 25,
			function() mostrarHoja(i) end)
		p.pestanas[i] = b

		local h = CreateFrame("Frame", nil, p)
		h:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -74)
		h:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 0, 16)
		h:Hide()
		p.hojas[i] = h
	end

	------------------------------------------------------------------
	-- Hoja 1: Grilla
	------------------------------------------------------------------
	local g = p.hojas[1]
	etiqueta(g, "Presets", 22, -6, "GameFontNormal")
	divisor(g, 20, -22, 430)
	boton(g, "Lista", 20, -24, 130, function() GP:Estilo(1) GP:RefrescarPanel() end)
	boton(g, "Dos columnas", 158, -24, 130, function() GP:Estilo(2) GP:RefrescarPanel() end)
	boton(g, "Compacto", 296, -24, 130, function() GP:Estilo(3) GP:RefrescarPanel() end)
	etiqueta(g, "Despues retocalo con los deslizadores de abajo.", 22, -52)

	p.sPos = slider(g, "Celdas visibles", 25, -82, 1, 40, 1, "posiciones")
	p.sCol = slider(g, "Columnas", 240, -82, 1, 10, 1, "columnas")
	p.sAnc = slider(g, "Ancho de celda", 25, -132, 60, 300, 5, "ancho")
	p.sAlt = slider(g, "Alto de celda", 240, -132, 14, 80, 1, "alto")
	p.sSepH = slider(g, "Separacion horizontal", 25, -182, 0, 20, 1, "sepH")
	p.sSepV = slider(g, "Separacion vertical", 240, -182, 0, 20, 1, "sepV")
	p.sEsc = slider(g, "Escala general", 25, -232, 0.5, 2, 0.05, "escala")

	p.lblTam = etiqueta(g, "", 240, -238)

	p.cCombate = check(g, "Mostrar solo en combate", 20, -270, "soloCombate")
	p.cEnemigos = check(g, "Solo enemigos", 240, -270, nil, function(v)
		if v then
			GP.db.soloEnemigos = true
			GP:PedirRearmado()
			return
		end
		GP:Confirmar(
			"Vas a apagar el filtro de enemigos.\n\nCon esto la grilla pasa a mostrar tambien a tus aliados, mezclados con los adds, y podes terminar clickeando a un companero creyendo que es un enemigo.\n\nSeguro?",
			function()
				GP.db.soloEnemigos = false
				GP:PedirRearmado()
				GP:RefrescarPanel()
			end,
			function()
				GP.panel.cEnemigos:SetChecked(true)
				GP.db.soloEnemigos = true
			end)
	end)

	p.btnMover = boton(g, "Mover la grilla", 20, -310, 150, function()
		GP:AlternarMover()
		GP:RefrescarPanel()
	end)
	boton(g, "Valores de fabrica", 240, -310, 150, function()
		GP:DeFabrica()
		GP:RefrescarPanel()
	end)

	------------------------------------------------------------------
	-- Hoja 2: Aspecto
	------------------------------------------------------------------
	local a = p.hojas[2]
	p.sFuente = slider(a, "Tamano de letra", 25, -10, 8, 20, 1, "fuenteTam")
	p.sDot = slider(a, "DoTs por celda", 240, -10, 0, 6, 1, "maxDots")

	etiqueta(a, "Donde van los iconos de DoT", 22, -106, "GameFontNormal")
	divisor(a, 20, -120, 430)
	local function botIcono(texto, x, valor)
		return boton(a, texto, x, -124, 130, function()
			GP.db.iconoPos = valor
			GP:PedirRearmado()
			GP:RefrescarPanel()
		end)
	end
	p.bIcoDentro = botIcono("Dentro", 20, "dentro")
	p.bIcoFuera = botIcono("Afuera", 158, "fuera")
	p.bIcoAbajo = botIcono("Abajo", 296, "abajo")

	p.sIcoTam = slider(a, "Tamano de icono (0 = auto)", 25, -58, 0, 40, 1, "iconoTam")
	p.lblIco = etiqueta(a, "", 240, -64)
	p.sAviso = slider(a, "Avisar DoT por vencer (%)", 25, -164, 0, 60, 5, "avisoDot")

	p.cRoja = check(a, "Barra siempre roja (sin gradiente)", 20, -206, "barraRoja")
	p.cVida = check(a, "Mostrar % de vida", 20, -236, "mostrarVidaTexto")
	p.cMarca = check(a, "Marca de banda (calavera, etc.)", 236, -236, nil, function(v)
		GP.db.mostrarMarca = v
		for i = 1, GP.MAX_TOKENS do
			local c = GP.celdas[i]
			if c and not v and c.marcaActual ~= nil then
				c.marcaActual = nil
				c.marca:Hide()
				GP:AcomodarNombre(c, false)
			end
		end
	end)

	etiqueta(a, "Hechizo para el aviso de fuera de rango", 22, -272, "GameFontNormal")
	divisor(a, 20, -286, 430)
	p.ebRango = caja(a, 24, -296, 200, function(self)
		GP.db.hechizoRango = strtrim(self:GetText() or "")
		GP:Msg("Rango medido con: " .. (GP.db.hechizoRango ~= "" and GP.db.hechizoRango or "nada"))
	end)
	etiqueta(a, "Vacio = no mide rango.", 24, -318)

	------------------------------------------------------------------
	-- Hoja 3: Clicks
	------------------------------------------------------------------
	local k = p.hojas[3]
	etiqueta(k, "Que hace cada click sobre una celda", 22, -6, "GameFontNormal")
	etiqueta(k, "1 izq, 2 der, 3 rueda. Vacio = no hace nada. Enter para guardar.", 22, -24)

	p.filas = {}
	for i, clave in ipairs(GP.CLAVES) do
		local col = (i - 1) % 2
		local ren = math.floor((i - 1) / 2)
		local f = CreateFrame("Frame", nil, k)
		f:SetWidth(200)
		f:SetHeight(18)
		f:SetPoint("TOPLEFT", k, "TOPLEFT", 22 + col * 212, -48 - ren * 24)

		f.ico = f:CreateTexture(nil, "ARTWORK")
		f.ico:SetWidth(16)
		f.ico:SetHeight(16)
		f.ico:SetPoint("LEFT", f, "LEFT", 0, 0)
		f.ico:SetTexCoord(0.07, 0.93, 0.07, 0.93)

		f.lbl = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		f.lbl:SetPoint("LEFT", f, "LEFT", 20, 0)
		f.lbl:SetWidth(48)
		f.lbl:SetJustifyH("LEFT")
		f.lbl:SetText(clave)

		local eb = caja(f, 0, 0, 108, function(self)
			local txt = strtrim(self:GetText() or "")
			local b = strlower(txt)
			if txt == "" then
				GP:SetBind(self.clave, "borrar")
			elseif b == "target" or b == "objetivo" then
				GP:SetBind(self.clave, "target")
			elseif b == "focus" or b == "foco" then
				GP:SetBind(self.clave, "focus")
			elseif strsub(txt, 1, 1) == "/" then
				GP:SetBind(self.clave, "macro", txt)
			else
				GP:SetBind(self.clave, "spell", txt)
			end
			GP:RefrescarPanel()
		end)
		eb:ClearAllPoints()
		eb:SetPoint("LEFT", f, "LEFT", 72, 0)
		eb.clave = clave
		f.eb = eb
		p.filas[clave] = f
	end

	etiqueta(k, "Modo de casteo del click", 22, -186, "GameFontNormal")
	etiqueta(k, "spell = directo sobre la celda. macro = /cast [@placa].", 22, -204)
	p.btnModo = boton(k, "", 22, -224, 170, function()
		local m = GP.db.modoCast
		GP.db.modoCast = (m == "spell" and "macro") or "spell"
		GP:AplicarBinds()
		GP:RefrescarPanel()
	end)
	boton(k, "Diagnostico", 240, -224, 150, function() GP:Diagnostico() end)

	------------------------------------------------------------------
	-- Hoja 4: Extras
	------------------------------------------------------------------
	local x = p.hojas[4]

	etiqueta(x, "Retrato del add", 22, -6, "GameFontNormal")
	divisor(x, 20, -20, 430)
	p.cRetrato = check(x, "Mostrarlo a la izquierda de la celda", 20, -24, "mostrarRetrato")
	p.lblRetrato = etiqueta(x, "", 24, -54)

	etiqueta(x, "Barra de casteo", 22, -84, "GameFontNormal")
	divisor(x, 20, -98, 430)
	p.cCasteo = check(x, "Mostrarla abajo de la vida", 20, -102, "mostrarCasteo")
	p.sAltoCast = slider(x, "Alto de la barra (0 = auto)", 25, -140, 0, 20, 1, "altoCasteo")
	etiqueta(x, "Amarilla cuando castea, azul cuando canaliza.", 240, -146)

	etiqueta(x, "Amenaza", 22, -196, "GameFontNormal")
	divisor(x, 20, -210, 430)
	p.cAgro = check(x, "Franja de color en el borde izquierdo", 20, -214, "mostrarAgro")
	p.sAnchoAgro = slider(x, "Ancho de la franja", 25, -252, 3, 14, 1, "anchoAgro")
	etiqueta(x, "Verde lo tenes, amarillo te lo estan por sacar,", 240, -252)
	etiqueta(x, "naranja lo perdiste, rojo le pega a otro.", 240, -268)
	etiqueta(x, "El numero es cuanta ventaja le sacas al que te sigue.", 24, -300)
	etiqueta(x, "Abajo de 100 ya no lo tenes. Solo aparece en pelea.", 24, -316)

	GP.panel = p
	mostrarHoja(1)
	p:Hide()
end

------------------------------------------------------------------
function GP:RefrescarPanel()
	local p = GP.panel
	if not p then return end
	local l = GP.db

	p.sPos:SetMinMaxValues(1, GP.MAX_TOKENS)
	_G[p.sPos:GetName() .. "High"]:SetText(GP.MAX_TOKENS)
	if l.posiciones > GP.MAX_TOKENS then l.posiciones = GP.MAX_TOKENS end
	p.sPos:SetValue(l.posiciones)
	p.sCol:SetValue(l.columnas)
	p.sAnc:SetValue(l.ancho)
	p.sAlt:SetValue(l.alto)
	p.sSepH:SetValue(l.sepH)
	p.sSepV:SetValue(l.sepV)
	p.sEsc:SetValue(l.escala)
	p.sFuente:SetValue(l.fuenteTam)
	p.sDot:SetValue(l.maxDots)
	p.sAviso:SetValue(l.avisoDot or 30)
	p.sIcoTam:SetValue(l.iconoTam or 0)
	local lado, filas = GP.ladoIcono or 0, GP.filasIcono or 0
	local aviso = string.format("Iconos de %dpx en %d fila(s)", lado, filas)
	if lado > 0 and lado < 18 then
		aviso = aviso .. "\n|cffff6666Quedan chicos. Subi el alto de celda.|r"
	end
	p.lblIco:SetText(aviso)

	p.cRetrato:SetChecked(l.mostrarRetrato)
	p.cCasteo:SetChecked(l.mostrarCasteo)
	p.cAgro:SetChecked(l.mostrarAgro)
	p.sAltoCast:SetValue(l.altoCasteo or 0)
	p.sAnchoAgro:SetValue(l.anchoAgro or 5)
	local c1 = GP.celdas[1]
	if l.mostrarRetrato and c1 and c1.xIzq and (c1.ladoRet or 0) > 0 then
		local lado = c1.ladoRet
		local txt = string.format("Queda de %dpx y le saca %dpx al nombre.", lado, c1.xIzq)
		if (c1.maxChars or 99) < 10 then
			txt = txt .. "\n|cffff6666El nombre quedo en " .. (c1.maxChars or 0) ..
				" letras. Subi el ancho de celda o saca el %% de vida.|r"
		end
		p.lblRetrato:SetText(txt)
	else
		p.lblRetrato:SetText("")
	end

	local filas = math.ceil(l.posiciones / l.columnas)
	p.lblTam:SetText(string.format("Ocupa %d x %d pixeles en pantalla",
		math.floor((l.ancho + l.sepH) * l.columnas * l.escala),
		math.floor((l.alto + l.sepV) * filas * l.escala)))

	p.cCombate:SetChecked(l.soloCombate)
	p.cEnemigos:SetChecked(l.soloEnemigos)
	p.cRoja:SetChecked(l.barraRoja)
	p.cVida:SetChecked(l.mostrarVidaTexto)
	p.cMarca:SetChecked(l.mostrarMarca)
	p.btnMover:SetTexto(l.bloqueada and "Mover la grilla" or "Fijar la grilla")
	p.ebRango:SetText(l.hechizoRango or "")

	local pos = l.iconoPos or "dentro"
	p.bIcoDentro:Marcar(pos == "dentro")
	p.bIcoFuera:Marcar(pos == "fuera")
	p.bIcoAbajo:Marcar(pos == "abajo")

	-- clicks
	p.btnModo:SetTexto("Casteo: " .. l.modoCast)
	for clave, f in pairs(p.filas) do
		local b = GP.pj.binds[clave]
		if b then
			if b.tipo == "target" then
				f.eb:SetText("target")
				f.ico:SetTexture("Interface\\Icons\\Ability_Hunter_SniperShot")
			elseif b.tipo == "focus" then
				f.eb:SetText("focus")
				f.ico:SetTexture("Interface\\Icons\\Ability_Hunter_MasterMarksman")
			else
				f.eb:SetText(b.valor or "")
				local tex = (b.tipo == "spell" and GetSpellTexture and GetSpellTexture(b.valor or "")) or nil
				f.ico:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
			end
		else
			f.eb:SetText("")
			f.ico:SetTexture(nil)
		end
	end
end
