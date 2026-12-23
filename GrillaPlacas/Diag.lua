-- GrillaPlacas 0.1 - Diagnostico
-- /grilla test corre todo solo y deja el reporte guardado para pasarlo.

local GP = GrillaPlacas
local MAX = 40          -- lo que mira la grilla
local MAX_BARRIDO = 200 -- lo que mira el diagnostico (la dll puede dar indices altos)

local function linea(t)
	DEFAULT_CHAT_FRAME:AddMessage("   " .. t)
end

local function si(v) if v then return "|cff55ff55si|r" else return "|cffff5555no|r" end end

function GP:Diagnostico()
	local rep = {}
	-- despues de /grilla reset lo guardado no existe hasta recargar
	if GrillaPlacasDB then GrillaPlacasDB.reporte = rep end
	rep.fecha = date("%Y-%m-%d %H:%M")
	rep.cliente = (GetBuildInfo and select(2, GetBuildInfo())) or "?"

	rep.version = (GetAddOnMetadata and GetAddOnMetadata("GrillaPlacas", "Version")) or "?"
	GP:Msg("--- diagnostico --- |cffffff00GrillaPlacas " .. tostring(rep.version) .. "|r")

	-- 1. API del parche
	local tieneTabla = (type(C_NamePlate) == "table")
	rep.C_NamePlate = tieneTabla
	linea("Tabla C_NamePlate: " .. si(tieneTabla))
	if tieneTabla then
		local fns = {}
		for _, n in ipairs({ "GetNamePlates", "GetNamePlateForUnit", "GetNamePlateByGUID",
			"GetNamePlateForGUID", "GetNamePlateTokenByGUID", "GetGUIDForNamePlate",
			"GetNamePlatesDistance", "GetDistanceForUnit" }) do
			if type(C_NamePlate[n]) == "function" then table.insert(fns, n) end
		end
		rep.funciones = table.concat(fns, ", ")
		linea("Funciones: " .. (rep.funciones ~= "" and rep.funciones or "ninguna"))
	end
	rep.UnitTokenFromGUID = (type(UnitTokenFromGUID) == "function")
	linea("UnitTokenFromGUID: " .. si(rep.UnitTokenFromGUID))
	GP:AvisarParche()

	-- 2. CVars
	local cvars = {}
	for _, n in ipairs({ "nameplateDistance", "nameplateShowEnemies", "nameplateStacking", "nameplateMouseMode" }) do
		local ok, v = pcall(GetCVar, n)
		if ok and v ~= nil then table.insert(cvars, n .. "=" .. tostring(v)) end
	end
	rep.cvars = table.concat(cvars, "  ")
	linea("CVars: " .. (rep.cvars ~= "" and rep.cvars or "no hay CVars del parche"))

	-- 3. Tokens vivos
	local vivos, guids, repetidos = 0, {}, 0
	local detalle = {}
	for i = 1, MAX do
		local u = "nameplate" .. i
		if UnitExists(u) then
			vivos = vivos + 1
			local g = UnitGUID(u)
			local n = UnitName(u) or "?"
			local enemigo = UnitCanAttack("player", u) and "enemigo" or "amigo"
			if g then
				if guids[g] then
					repetidos = repetidos + 1
				else
					guids[g] = true
				end
			end
			if vivos <= 8 then
				table.insert(detalle, u .. " " .. n .. " (" .. enemigo .. ")")
			end
		end
	end
	-- barrido largo: si hay unidades mas alla de la grilla, hay que subir maxTokens
	local masAlto, fueraDeRango = 0, 0
	for i = 1, MAX_BARRIDO do
		if UnitExists("nameplate" .. i) then
			masAlto = i
			if i > GP.MAX_TOKENS then fueraDeRango = fueraDeRango + 1 end
		end
	end
	rep.indiceMasAlto = masAlto
	rep.fueraDeRango = fueraDeRango
	rep.maxTokens = GP.MAX_TOKENS

	rep.vivos = vivos
	rep.repetidos = repetidos
	rep.detalle = table.concat(detalle, " | ")
	linea("Placas con unidad: |cffffff00" .. vivos .. "|r   repetidas: " .. repetidos)
	linea("Indice mas alto con unidad: " .. masAlto .. " (la grilla mira hasta " .. GP.MAX_TOKENS .. ")")
	if fueraDeRango > 0 then
		linea("|cffff5555" .. fueraDeRango .. " unidades quedan fuera de la grilla.|r Subilo con /grilla tokens " .. (masAlto + 10))
	end
	if vivos == 0 then
		linea("|cffff5555Sin unidades.|r Activa las placas enemigas con V y parate cerca de mobs.")
	else
		for _, d in ipairs(detalle) do linea("   " .. d) end
	end

	-- 4. Objetivo
	-- No se prueba desde aca: cambiar el objetivo por codigo es algo que el juego
	-- solo le permite a su propia interfaz, y el intento hace saltar el cartel de
	-- "blocked from an action". El unico que vale es el click sobre una celda.
	if vivos > 0 then
		rep.targeteable = "se prueba clickeando"
		linea("Objetivo: probalo clickeando una celda. No se puede comprobar desde aca.")
	end

	-- 4b. Lo nuevo: retrato, casteo y amenaza sobre una placa viva
	if vivos > 0 then
		local u
		for i = 1, MAX do
			if UnitExists("nameplate" .. i) then
				u = "nameplate" .. i
				break
			end
		end

		if type(SetPortraitTexture) == "function" then
			if not GP.texPrueba then
				GP.texPrueba = UIParent:CreateTexture(nil, "ARTWORK")
				GP.texPrueba:Hide()
			end
			GP.texPrueba:SetTexture(nil)
			pcall(SetPortraitTexture, GP.texPrueba, u)
			local hay = (GP.texPrueba:GetTexture() ~= nil)
            rep.retrato = hay and "si" or "no"
			linea("Retrato de las placas: " .. si(hay))
		else
			rep.retrato = "sin funcion"
			linea("Retrato de las placas: |cffff5555el cliente no lo tiene|r")
		end

		local casteando, quienCastea = 0, nil
		for i = 1, MAX do
			local p = "nameplate" .. i
			if UnitExists(p) then
				local n1 = UnitCastingInfo(p)
				local n2 = UnitChannelInfo(p)
				if n1 or n2 then
					casteando = casteando + 1
					quienCastea = quienCastea or ((UnitName(p) or p) .. ": " .. tostring(n1 or n2))
				end
			end
		end
		rep.casteando = casteando
		if casteando > 0 then
			linea("Casteos leidos: |cff55ff55" .. casteando .. "|r  (" .. tostring(quienCastea) .. ")")
		else
			linea("Casteos leidos: 0. |cffaaaaaaNinguna placa esta casteando justo ahora, probalo frente a un add que castee.|r")
		end

		if type(UnitDetailedThreatSituation) == "function" then
			local tank, estado, escala = UnitDetailedThreatSituation("player", u)
			if estado then
				rep.amenaza = "si"
				linea("Amenaza: " .. si(true) .. "  (tankeando: " .. tostring(tank and "si" or "no") ..
					", nivel " .. tostring(estado) .. ", " .. tostring(math.floor(escala or 0)) .. "%)")
			else
				rep.amenaza = "sin pelea"
				linea("Amenaza: el juego no da datos. |cffaaaaaaEs normal fuera de combate, repetilo peleando.|r")
			end
		else
			rep.amenaza = "sin funcion"
			linea("Amenaza: |cffff5555el cliente no la tiene|r")
		end
	end

	-- 4c. Reaccion: con que dato se decide el color de la barra
	if vivos > 0 then
		local muestra = {}
		for i = 1, MAX do
			local p = "nameplate" .. i
			if UnitExists(p) and #muestra < 3 then
				local r = UnitReaction("player", p)
				table.insert(muestra, string.format("%s: reaccion=%s enemigo=%s atacable=%s",
					(UnitName(p) or p), tostring(r),
					tostring(UnitIsEnemy("player", p) and "si" or "no"),
					tostring(UnitCanAttack("player", p) and "si" or "no")))
			end
		end
		rep.reaccion = table.concat(muestra, " | ")
		linea("Color de la barra:")
		for _, m in ipairs(muestra) do linea("   " .. m) end
		linea("   |cffaaaaaareaccion 4 es neutral (amarillo), menos de 4 hostil (rojo), 5 o mas aliado|r")
	end

	-- 4d. Quien maneja las placas: si otro addon las reemplaza, el parche puede
	-- quedarse sin unidades y la grilla aparece vacia
	local placas = {}
	for _, n in ipairs({ "ElvUI", "TidyPlates", "Aloft", "Plater", "CaelNamePlates",
		"Kui_Nameplates", "dNameplates", "NeatPlates" }) do
		if IsAddOnLoaded and IsAddOnLoaded(n) then table.insert(placas, n) end
	end
	rep.placas = table.concat(placas, ", ")
	if #placas > 0 then
		linea("Addons de placas cargados: |cffffff00" .. rep.placas .. "|r")
		if vivos == 0 then
			linea("   |cffff5555Con 0 placas y uno de estos cargado, probablemente te esten tapando las del juego.|r")
			linea("   |cffaaaaaaEn ElvUI: Nameplates, y que esten activadas las de enemigos. Despues /reload.|r")
		end
	else
		linea("Addons de placas cargados: ninguno")
	end

	-- 5. Estado del addon
	linea("Grilla armada: " .. si(GP.listo) .. "   celdas creadas: " .. (GP.celdas[1] and GP.MAX_TOKENS or 0))
	if GP.listo then
		local mostrando = 0
		for i = 1, GP.MAX_TOKENS do
			if GP.celdas[i] and GP.celdas[i]:IsShown() then mostrando = mostrando + 1 end
		end
		rep.mostrando = mostrando
		linea("Celdas visibles ahora: |cffffff00" .. mostrando .. "|r")
	end
	rep.modoCast = GP.db and GP.db.modoCast or "?"
	linea("Modo de casteo: " .. rep.modoCast)

	GP:Msg("Falta la prueba de casteo, que necesita un click tuyo: |cffffff00/grilla test casteo <hechizo>|r")
	GP:Msg("El reporte queda guardado. Pasame una captura del chat.")
end

------------------------------------------------------------------
-- Boton de prueba de casteo (necesita click de verdad)
------------------------------------------------------------------
function GP:BotonPrueba(hechizo)
	if InCombatLockdown() then
		GP:Msg("Sali de combate para armar el boton de prueba.")
		return
	end
	local token
	for i = 1, MAX do
		if UnitExists("nameplate" .. i) and UnitCanAttack("player", "nameplate" .. i) then
			token = "nameplate" .. i
			break
		end
	end
	if not token then
		GP:Msg("No hay ninguna placa enemiga viva para probar. Parate frente a un mob.")
		return
	end

	if not GP.pruebaBtn then
		local b = CreateFrame("Button", "GrillaPlacasPrueba", UIParent, "SecureActionButtonTemplate")
		b:SetWidth(260)
		b:SetHeight(44)
		b:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
		b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		b:SetBackdropColor(0, 0, 0, 0.85)
		b:RegisterForClicks("AnyDown")
		b.texto = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		b.texto:SetPoint("CENTER")
		b.ico = b:CreateTexture(nil, "ARTWORK")
		b.ico:SetWidth(32)
		b.ico:SetHeight(32)
		b.ico:SetPoint("LEFT", b, "LEFT", 6, 0)
		b.ico:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		GP.pruebaBtn = b
	end

	local b = GP.pruebaBtn
	b:SetAttribute("unit", token)
	b:SetAttribute("type1", "spell")
	b:SetAttribute("spell1", hechizo)
	b:SetAttribute("type2", "macro")
	b:SetAttribute("macrotext2", "/cast [@" .. token .. "] " .. hechizo)
	b.ico:SetTexture(GetSpellTexture and GetSpellTexture(hechizo) or nil)
	b.texto:SetText("izq: spell  /  der: macro")
	b:Show()
	GP:Msg("Boton armado sobre " .. token .. " (" .. (UnitName(token) or "?") .. ") con " .. hechizo .. ".")
	GP:Msg("Clic izquierdo prueba el modo spell y el derecho el modo macro. Decime cual de los dos sale.")
	GP:Msg("Para sacarlo: /grilla test cerrar")
end
