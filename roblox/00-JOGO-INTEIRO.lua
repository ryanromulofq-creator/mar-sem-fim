--[[
	MAR SEM FIM — JOGO INTEIRO (parte 1 de 2: SERVIDOR)
	====================================================
	COMO USAR (só 2 colagens):
	1. Apague os scripts antigos (01 a 05) e LocalScripts antigos.
	2. ServerScriptService > + > Script. Apague o texto e cole TODO
	   este arquivo (00-JOGO-INTEIRO.lua).
	3. StarterPlayer > StarterPlayerScripts > + > LocalScript.
	   Apague o texto e cole TODO o arquivo 00-TELA-E-HUD.lua.
	4. Aperte Play (F5). Pronto: ilha, mar, outras ilhas, navio,
	   tripulação, mobs, mercado, ferreiro, caçadas, caverna com chefe,
	   tela inicial, guarda-roupa, roleta de raças e HUD.

	Este arquivo monta o mundo e os sistemas no servidor e cria os
	RemoteEvents que a tela/HUD usa. Sem dragões, sem assets externos.
]]

-- LADO DO SERVIDOR
----------------------------------------------------------------------
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local DataStoreService = game:GetService("DataStoreService")

-- Limpa versões antigas (para rodar de novo sem duplicar)
for _, nome in ipairs({ "MarSemFimMundo", "MobsMarSemFim", "TripulacaoMarSemFim", "NavioMarSemFim" }) do
	local antigo = Workspace:FindFirstChild(nome)
	if antigo then
		antigo:Destroy()
	end
end
for _, nome in ipairs({ "MarSemFimEventos", "MarSemFimCliente" }) do
	local antigo = ReplicatedStorage:FindFirstChild(nome)
	if antigo then
		antigo:Destroy()
	end
end

-- Eventos cliente <-> servidor
local eventos = Instance.new("Folder")
eventos.Name = "MarSemFimEventos"
eventos.Parent = ReplicatedStorage

local function criarEvento(nome)
	local e = Instance.new("RemoteEvent")
	e.Name = nome
	e.Parent = eventos
	return e
end
local evClasse = criarEvento("EscolherClasse")
local evAtaque = criarEvento("Ataque")
local evEsquiva = criarEvento("Esquiva")
local evCorrer = criarEvento("Correr")
local evVisual = criarEvento("AplicarVisual")

-- Tela inicial/HUD ficam no LocalScript 00-TELA-E-HUD.lua (StarterPlayerScripts)

local mundo = Instance.new("Folder")
mundo.Name = "MarSemFimMundo"
mundo.Parent = Workspace

----------------------------------------------------------------------
-- ILHA PRINCIPAL (v2) — montada no bloco abaixo
----------------------------------------------------------------------

do
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local Terrain = Workspace.Terrain

----------------------------------------------------------------------
-- 1) LIMPEZA: apaga a ilha anterior e a base cinza padrão
----------------------------------------------------------------------
local antiga = Workspace:FindFirstChild("MarSemFimIlha")
if antiga then
	antiga:Destroy()
end

for _, nome in ipairs({ "Baseplate", "SpawnLocation", "SpawnMarSemFim" }) do
	local item = Workspace:FindFirstChild(nome)
	if item then
		item:Destroy()
	end
end

Terrain:Clear()

local ilha = Instance.new("Folder")
ilha.Name = "MarSemFimIlha"
ilha.Parent = Workspace

local function pasta(nome)
	local f = Instance.new("Folder")
	f.Name = nome
	f.Parent = ilha
	return f
end

local pastaPorto = pasta("Porto")
local pastaVila = pasta("Vila")
local pastaNatureza = pasta("Natureza")
local pastaDetalhes = pasta("Detalhes")

----------------------------------------------------------------------
-- 2) AJUDANTES
----------------------------------------------------------------------
local function peca(pai, nome, tamanho, posicao, cor, material, forma, rotacao, transparencia)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
	p.Shape = forma or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if transparencia then
		p.Transparency = transparencia
	end
	local cf = CFrame.new(posicao)
	if rotacao then
		cf = cf * rotacao
	end
	p.CFrame = cf
	p.Parent = pai
	return p
end

-- Cilindro em pé (no Roblox o cilindro nasce deitado; giramos ele)
local function cilindro(pai, nome, altura, diametro, posicao, cor, material, transparencia)
	return peca(pai, nome, Vector3.new(altura, diametro, diametro), posicao, cor, material,
		Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.rad(90)), transparencia)
end

-- Viga/corda ligando dois pontos (cordas dos navios, guindaste etc.)
local function viga(pai, nome, a, b, grossura, cor, material)
	local dist = (b - a).Magnitude
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = Vector3.new(dist, grossura, grossura)
	p.Color = cor
	p.Material = material or Enum.Material.Wood
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
	p.Parent = pai
	return p
end

local COR = {
	areia = Color3.fromRGB(238, 216, 164),
	pedra = Color3.fromRGB(132, 128, 122),
	pedraEscura = Color3.fromRGB(98, 96, 94),
	madeira = Color3.fromRGB(124, 84, 50),
	madeiraEscura = Color3.fromRGB(82, 54, 32),
	madeiraClara = Color3.fromRGB(170, 122, 76),
	branco = Color3.fromRGB(244, 242, 238),
	vermelho = Color3.fromRGB(182, 46, 42),
	dourado = Color3.fromRGB(224, 180, 86),
	vidroQuente = Color3.fromRGB(255, 198, 96),
	espuma = Color3.fromRGB(248, 252, 252),
	aguaClara = Color3.fromRGB(120, 214, 232),
	ferro = Color3.fromRGB(44, 44, 50),
	corda = Color3.fromRGB(196, 168, 120),
}

----------------------------------------------------------------------
-- 3) PÔR DO SOL BONITO (claro, nada de noite escura)
----------------------------------------------------------------------
Lighting.ClockTime = 17.25
Lighting.Brightness = 2.7
Lighting.Ambient = Color3.fromRGB(128, 108, 118)
Lighting.OutdoorAmbient = Color3.fromRGB(186, 148, 128)
Lighting.FogColor = Color3.fromRGB(250, 196, 150)
Lighting.FogStart = 650
Lighting.FogEnd = 2200
Lighting.EnvironmentDiffuseScale = 0.85
Lighting.EnvironmentSpecularScale = 0.7
Lighting.GlobalShadows = true

local atmosfera = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosfera.Density = 0.22
atmosfera.Offset = 0.3
atmosfera.Color = Color3.fromRGB(255, 222, 190)
atmosfera.Decay = Color3.fromRGB(140, 110, 120)
atmosfera.Glare = 0.45
atmosfera.Haze = 1.2
atmosfera.Parent = Lighting

local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
bloom.Intensity = 0.3
bloom.Size = 24
bloom.Threshold = 0.9
bloom.Parent = Lighting

local raios = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
raios.Intensity = 0.1
raios.Spread = 0.75
raios.Parent = Lighting

local corFoto = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	or Instance.new("ColorCorrectionEffect")
corFoto.Brightness = 0.03
corFoto.Contrast = 0.06
corFoto.Saturation = 0.14
corFoto.TintColor = Color3.fromRGB(255, 238, 222)
corFoto.Parent = Lighting

----------------------------------------------------------------------
-- 4) RELEVO DA ILHA (função de altura suave)
--    Sul (+Z) = porto e praia. Norte (-Z) = encosta, vila e montanha.
----------------------------------------------------------------------
local function limitar(v, min, max)
	if v < min then return min end
	if v > max then return max end
	return v
end

local function altura(x, z)
	-- Forma oval da ilha
	local d2 = (x / 198) ^ 2 + ((z + 5) / 218) ^ 2
	local dentro = limitar(1 - d2, 0, 1)

	-- Base arredondada da ilha
	local h = 32 * (dentro ^ 1.35)

	-- Encosta subindo para o norte (onde fica a vila)
	local norte = limitar((-z + 45) / 185, 0, 1)
	h = h + 24 * (norte ^ 1.5) * math.sqrt(dentro)

	-- Montanha alta atrás do Grande Salão
	local dxm = x / 74
	local dzm = (z + 160) / 60
	h = h + 62 * math.exp(-(dxm * dxm + dzm * dzm))

	-- Colinas laterais suaves
	local function colina(cx, cz, raio, alt)
		local dx = (x - cx) / raio
		local dz = (z - cz) / raio
		return alt * math.exp(-(dx * dx + dz * dz))
	end
	h = h + colina(-128, -38, 62, 15)
	h = h + colina(132, -26, 60, 14)
	h = h + colina(-112, 66, 54, 9)
	h = h + colina(116, 74, 54, 9)

	-- Ondulação natural bem suave (sem degraus)
	h = h + (math.sin(x * 0.045) + math.cos(z * 0.05)) * 0.9 * dentro

	-- Fundo do mar descendo para fora da ilha
	if d2 > 1 then
		h = h - limitar((math.sqrt(d2) - 1) * 46, 0, 16)
	end
	return h
end

-- Fundo de areia bem longe + água de verdade do Terrain
Terrain:FillBlock(CFrame.new(0, -15, 0), Vector3.new(2200, 6, 2200), Enum.Material.Sand)
Terrain:FillBlock(CFrame.new(0, -4.5, 0), Vector3.new(2200, 9, 2200), Enum.Material.Water)
Terrain.WaterColor = Color3.fromRGB(28, 128, 158)
Terrain.WaterTransparency = 0.28
Terrain.WaterReflectance = 0.55
Terrain.WaterWaveSize = 0.32
Terrain.WaterWaveSpeed = 14

-- Colunas do Terrain seguindo a altura suave (passo de 8 studs)
local passo = 8
for x = -216, 216, passo do
	for z = -248, 232, passo do
		local h = altura(x, z)
		if h > -13 then
			-- Inclinação do terreno neste ponto (para escolher o material)
			local inclinacao = math.abs(altura(x + passo, z) - h)
				+ math.abs(altura(x, z + passo) - h)

			local material
			if h < 3.2 then
				material = Enum.Material.Sand
			elseif h > 80 then
				material = Enum.Material.Snow
			elseif h > 52 or inclinacao > 7.5 then
				material = Enum.Material.Rock
			elseif inclinacao > 4.5 then
				material = Enum.Material.Ground
			else
				material = Enum.Material.Grass
			end

			local fundo = -14
			local altColuna = h - fundo
			Terrain:FillBlock(
				CFrame.new(x, fundo + altColuna / 2, z),
				Vector3.new(passo + 0.6, altColuna, passo + 0.6),
				material
			)
		end
	end
end

-- Espuma branca onde a água encontra a areia
for graus = 0, 355, 5 do
	local ang = math.rad(graus)
	-- Procura o raio em que a altura cruza a linha da água
	local raioAchado = nil
	for raio = 60, 300, 4 do
		local x = math.cos(ang) * raio
		local z = -5 + math.sin(ang) * raio
		if altura(x, z) < 0.8 then
			raioAchado = raio
			break
		end
	end
	if raioAchado then
		local x = math.cos(ang) * raioAchado
		local z = -5 + math.sin(ang) * raioAchado
		local espuma = cilindro(pastaNatureza, "Espuma", 0.5, 15,
			Vector3.new(x, 0.35, z), COR.espuma, Enum.Material.SmoothPlastic, 0.5)
		espuma.CanCollide = false
	end
end

-- Espigões de rocha na montanha (silhueta rochosa, não bola cinza)
local espigoes = {
	{ -26, -150, 34, 18 }, { 22, -154, 40, -14 }, { -8, -172, 48, 8 },
	{ 38, -138, 28, -24 }, { -44, -134, 26, 26 }, { 6, -142, 30, 4 },
}
for i, e in ipairs(espigoes) do
	local y = altura(e[1], e[2])
	local rocha = peca(pastaNatureza, "EspigaoRocha" .. i,
		Vector3.new(17, e[3], 15),
		Vector3.new(e[1], y + e[3] * 0.28, e[2]),
		COR.pedraEscura, Enum.Material.Rock, Enum.PartType.Wedge,
		CFrame.Angles(math.rad(e[4] * 0.4), math.rad(i * 57), math.rad(e[4])))
	rocha.CanCollide = true
	if y > 62 then
		peca(pastaNatureza, "NeveEspigao" .. i,
			Vector3.new(11, 7, 10),
			Vector3.new(e[1], y + e[3] * 0.62, e[2]),
			COR.branco, Enum.Material.Snow, Enum.PartType.Wedge,
			CFrame.Angles(0, math.rad(i * 57), math.rad(e[4] * 0.6)))
	end
end

-- Rochas no mar ao longe (cunhas de pedra, com espuma na base)
local rochasMar = {
	{ -285, -120, 52 }, { 300, -70, 42 }, { -320, 110, 38 },
	{ 335, 170, 56 }, { 140, -330, 46 }, { -180, 320, 40 },
}
for i, r in ipairs(rochasMar) do
	peca(pastaNatureza, "RochaNoMar" .. i,
		Vector3.new(r[3], r[3] * 0.85, r[3] * 0.8),
		Vector3.new(r[1], 4, r[2]),
		COR.pedraEscura, Enum.Material.Rock, Enum.PartType.Wedge,
		CFrame.Angles(math.rad(6), math.rad(i * 63), math.rad(-8)))
	local espuma = cilindro(pastaNatureza, "EspumaRocha" .. i, 0.5, r[3] * 1.5,
		Vector3.new(r[1], 0.35, r[2]), COR.espuma, Enum.Material.SmoothPlastic, 0.55)
	espuma.CanCollide = false
end

----------------------------------------------------------------------
-- 5) CASAS VIKING/PIRATA DETALHADAS
--    Fundação de pedra, enxaimel (vigas), telhado com pontas viradas
--    para cima, porta com arco, janelas com moldura e chaminé.
----------------------------------------------------------------------
local function casa(nome, x, z, giroGraus, corParede, corTelhado, escala)
	local s = escala or 1
	local yChao = altura(x, z)
	local modelo = Instance.new("Model")
	modelo.Name = nome
	modelo.Parent = pastaVila
	local base = CFrame.new(x, yChao, z) * CFrame.Angles(0, math.rad(giroGraus), 0)

	local function parte(n, tamanho, desloc, cor, material, forma, rotacao, transp)
		local p = Instance.new("Part")
		p.Name = n
		p.Size = tamanho
		p.Color = cor
		p.Material = material or Enum.Material.WoodPlanks
		p.Shape = forma or Enum.PartType.Block
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if transp then
			p.Transparency = transp
		end
		local cf = base * CFrame.new(desloc)
		if rotacao then
			cf = cf * rotacao
		end
		p.CFrame = cf
		p.Parent = modelo
		return p
	end

	local larg, alt, prof = 17 * s, 11.5 * s, 15 * s

	-- Fundação alta de pedra (abraça a encosta, sem flutuar)
	parte("Fundacao", Vector3.new(larg + 2.4, 14, prof + 2.4),
		Vector3.new(0, -5.4, 0), COR.pedra, Enum.Material.Rock)
	parte("PisoPedra", Vector3.new(larg + 3.4, 1.1, prof + 3.4),
		Vector3.new(0, 1.9, 0), COR.pedra, Enum.Material.Cobblestone)

	-- Paredes de tábuas
	parte("Paredes", Vector3.new(larg, alt, prof),
		Vector3.new(0, 2.4 + alt / 2, 0), corParede, Enum.Material.WoodPlanks)

	-- Enxaimel: vigas verticais, horizontais e diagonais na frente e atrás
	for _, lado in ipairs({ -1, 1 }) do
		local zf = lado * (prof / 2 + 0.18)
		for _, fx in ipairs({ -0.5, -0.25, 0.25, 0.5 }) do
			parte("VigaVertical", Vector3.new(0.95, alt, 0.5),
				Vector3.new(fx * larg, 2.4 + alt / 2, zf),
				COR.madeiraEscura, Enum.Material.Wood)
		end
		for _, fy in ipairs({ 0.06, 0.52, 0.96 }) do
			parte("VigaHorizontal", Vector3.new(larg, 0.95, 0.5),
				Vector3.new(0, 2.4 + alt * fy, zf),
				COR.madeiraEscura, Enum.Material.Wood)
		end
		for _, sx in ipairs({ -1, 1 }) do
			parte("VigaDiagonal", Vector3.new(0.8, alt * 0.52, 0.45),
				Vector3.new(sx * larg * 0.375, 2.4 + alt * 0.74, zf),
				COR.madeiraEscura, Enum.Material.Wood, Enum.PartType.Block,
				CFrame.Angles(0, 0, math.rad(sx * 38)))
		end
	end
	-- Vigas nos cantos
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			parte("VigaCanto", Vector3.new(1.25, alt + 0.6, 1.25),
				Vector3.new(sx * (larg / 2 - 0.3), 2.4 + alt / 2, sz * (prof / 2 - 0.3)),
				COR.madeiraEscura, Enum.Material.Wood)
		end
	end

	-- Telhado: duas águas bem inclinadas, beiral e cumeeira de tronco
	local altTelhado = 8 * s
	local incl = math.rad(44)
	local topoParede = 2.4 + alt
	for _, sx in ipairs({ -1, 1 }) do
		parte("Telhado", Vector3.new(larg * 0.78, 0.9, prof + 4.2 * s),
			Vector3.new(sx * larg * 0.285, topoParede + altTelhado * 0.44, 0),
			corTelhado, Enum.Material.WoodPlanks, Enum.PartType.Block,
			CFrame.Angles(0, 0, -sx * incl))
		-- Pontas do beiral viradas para cima (estilo viking)
		for _, sz in ipairs({ -1, 1 }) do
			parte("PontaTelhado", Vector3.new(1.1, 4.6 * s, 1.1),
				Vector3.new(sx * larg * 0.62, topoParede + 1.6 * s, sz * (prof / 2 + 1.9 * s)),
				COR.madeiraEscura, Enum.Material.Wood, Enum.PartType.Block,
				CFrame.Angles(math.rad(sz * 22), 0, math.rad(-sx * 30)))
		end
	end
	-- Empenas (triângulos das pontas do telhado)
	for _, sz in ipairs({ -1, 1 }) do
		parte("Empena", Vector3.new(larg * 0.92, altTelhado * 0.92, 0.8),
			Vector3.new(0, topoParede + altTelhado * 0.4, sz * (prof / 2 - 0.2)),
			corParede, Enum.Material.WoodPlanks, Enum.PartType.Wedge,
			CFrame.Angles(0, math.rad(sz > 0 and 90 or -90), 0))
	end
	-- Cumeeira com pontas levantadas nas extremidades
	parte("Cumeeira", Vector3.new(prof + 5 * s, 1.7 * s, 1.7 * s),
		Vector3.new(0, topoParede + altTelhado * 0.92, 0),
		COR.madeiraEscura, Enum.Material.Wood, Enum.PartType.Cylinder,
		CFrame.Angles(0, math.rad(90), 0))
	for _, sz in ipairs({ -1, 1 }) do
		parte("PontaCumeeira", Vector3.new(1.1, 4.2 * s, 1.1),
			Vector3.new(0, topoParede + altTelhado * 0.92 + 1.6 * s, sz * (prof / 2 + 2.4 * s)),
			COR.madeiraEscura, Enum.Material.Wood, Enum.PartType.Block,
			CFrame.Angles(math.rad(sz * 34), 0, 0))
	end

	-- Porta com arco, maçaneta dourada, degraus e lanterninha
	parte("Porta", Vector3.new(3.6 * s, 6.8 * s, 0.55),
		Vector3.new(0, 2.4 + 3.4 * s, prof / 2 + 0.28), COR.madeiraEscura, Enum.Material.Wood)
	parte("ArcoPorta", Vector3.new(4.4 * s, 2.2 * s, 0.6),
		Vector3.new(0, 2.4 + 6.8 * s, prof / 2 + 0.28),
		COR.madeiraEscura, Enum.Material.Wood, Enum.PartType.Cylinder,
		CFrame.Angles(0, 0, math.rad(90)))
	parte("MolduraPorta", Vector3.new(4.6 * s, 0.8, 0.7),
		Vector3.new(0, 2.4 + 7.6 * s, prof / 2 + 0.3), COR.madeira, Enum.Material.Wood)
	parte("Macaneta", Vector3.new(0.55, 0.55, 0.55),
		Vector3.new(1.25 * s, 2.4 + 3.4 * s, prof / 2 + 0.75),
		COR.dourado, Enum.Material.Metal, Enum.PartType.Ball)
	for i = 1, 3 do
		parte("Degrau", Vector3.new(5.6 * s - i * 0.7, 0.75, 1.7),
			Vector3.new(0, 2.05 - i * 0.62, prof / 2 + 1.1 + i * 1.25),
			COR.pedra, Enum.Material.Rock)
	end
	local lanterna = parte("Lanterna", Vector3.new(0.95, 1.25, 0.95),
		Vector3.new(2.9 * s, 2.4 + 6.1 * s, prof / 2 + 0.95),
		COR.vidroQuente, Enum.Material.Neon)
	lanterna.CanCollide = false
	local luzLanterna = Instance.new("PointLight")
	luzLanterna.Color = Color3.fromRGB(255, 182, 102)
	luzLanterna.Brightness = 0.85
	luzLanterna.Range = 22
	luzLanterna.Parent = lanterna

	-- Janelas com moldura, cruz de madeira e floreira
	local function janela(desloc, girada)
		local grupo = {}
		local function jp(n, tam, d, cor, mat)
			local p = parte(n, tam, desloc + d, cor, mat)
			table.insert(grupo, p)
			return p
		end
		if girada then
			jp("JanelaMoldura", Vector3.new(0.55, 3.5 * s, 3.1 * s), Vector3.new(0, 0, 0), COR.madeiraEscura, Enum.Material.Wood)
			jp("JanelaVidro", Vector3.new(0.65, 2.9 * s, 2.5 * s), Vector3.new(0, 0, 0), COR.vidroQuente, Enum.Material.Neon)
			jp("JanelaCruzV", Vector3.new(0.75, 2.9 * s, 0.42), Vector3.new(0, 0, 0), COR.madeiraEscura, Enum.Material.Wood)
			jp("JanelaCruzH", Vector3.new(0.75, 0.42, 2.5 * s), Vector3.new(0, 0, 0), COR.madeiraEscura, Enum.Material.Wood)
		else
			jp("JanelaMoldura", Vector3.new(3.1 * s, 3.5 * s, 0.55), Vector3.new(0, 0, 0), COR.madeiraEscura, Enum.Material.Wood)
			jp("JanelaVidro", Vector3.new(2.5 * s, 2.9 * s, 0.65), Vector3.new(0, 0, 0), COR.vidroQuente, Enum.Material.Neon)
			jp("JanelaCruzV", Vector3.new(0.42, 2.9 * s, 0.75), Vector3.new(0, 0, 0), COR.madeiraEscura, Enum.Material.Wood)
			jp("JanelaCruzH", Vector3.new(2.5 * s, 0.42, 0.75), Vector3.new(0, 0, 0), COR.madeiraEscura, Enum.Material.Wood)
			jp("Floreira", Vector3.new(3.3 * s, 0.8, 1.1), Vector3.new(0, -2.05 * s, 0.55), COR.madeira, Enum.Material.Wood)
			jp("Flores", Vector3.new(3.0 * s, 0.65, 0.85), Vector3.new(0, -1.55 * s, 0.55),
				Color3.fromRGB(214, 92, 110), Enum.Material.Grass)
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		janela(Vector3.new(sx * larg * 0.31, 2.4 + alt * 0.58, prof / 2 + 0.22), false)
		janela(Vector3.new(sx * (larg / 2 + 0.22), 2.4 + alt * 0.58, 0), true)
	end
	janela(Vector3.new(0, topoParede + altTelhado * 0.34, prof / 2 + 0.35), false)

	-- Chaminé de pedra com fumaça subindo
	local chamine = parte("Chamine", Vector3.new(2.4 * s, 7.5 * s, 2.4 * s),
		Vector3.new(larg * 0.3, topoParede + altTelhado * 0.52, -prof * 0.22),
		COR.pedra, Enum.Material.Rock)
	parte("ChamineTopo", Vector3.new(3.1 * s, 0.8, 3.1 * s),
		Vector3.new(larg * 0.3, topoParede + altTelhado * 0.52 + 3.9 * s, -prof * 0.22),
		COR.pedraEscura, Enum.Material.Rock)
	local fumaca = Instance.new("Smoke")
	fumaca.Color = Color3.fromRGB(232, 228, 226)
	fumaca.Opacity = 0.32
	fumaca.RiseVelocity = 3.2
	fumaca.Size = 2.4 * s
	fumaca.Parent = chamine

	-- Barril e caixote ao lado da porta
	parte("BarrilCasa", Vector3.new(3.6 * s, 3.1 * s, 3.1 * s),
		Vector3.new(-larg * 0.42, 2.4 + 1.8 * s, prof / 2 + 2.2),
		COR.madeira, Enum.Material.Wood, Enum.PartType.Cylinder,
		CFrame.Angles(0, 0, math.rad(90)))
	parte("CaixoteCasa", Vector3.new(3 * s, 3 * s, 3 * s),
		Vector3.new(larg * 0.42, 2.4 + 1.5 * s, prof / 2 + 2.2),
		COR.madeiraClara, Enum.Material.WoodPlanks, Enum.PartType.Block,
		CFrame.Angles(0, math.rad(18), 0))

	return modelo, yChao
end

-- Vila na encosta: nome, x, z, giro, cor da parede, cor do telhado, tamanho
local casas = {
	{ "Taverna", 34, 62, -10, Color3.fromRGB(224, 206, 174), Color3.fromRGB(142, 56, 46), 1.3 },
	{ "Mercado", -36, 68, 12, Color3.fromRGB(242, 234, 216), Color3.fromRGB(62, 112, 122), 1.25 },
	{ "CasaDoFerreiro", -58, 34, 22, Color3.fromRGB(198, 86, 62), Color3.fromRGB(92, 58, 42), 1.05 },
	{ "CasaAzul", 60, 30, -24, Color3.fromRGB(86, 130, 178), Color3.fromRGB(70, 54, 46), 1.05 },
	{ "CasaAmarela", -84, 2, 58, Color3.fromRGB(234, 192, 94), Color3.fromRGB(152, 64, 50), 1 },
	{ "CasaVerde", 86, -4, -58, Color3.fromRGB(106, 162, 110), Color3.fromRGB(84, 62, 44), 1 },
	{ "CasaRoxa", -54, -30, 32, Color3.fromRGB(152, 114, 178), Color3.fromRGB(78, 56, 68), 1.05 },
	{ "CasaLaranja", 56, -26, -34, Color3.fromRGB(228, 140, 74), Color3.fromRGB(94, 60, 42), 1.05 },
	{ "CasaDoChefe", -40, -62, 16, Color3.fromRGB(180, 66, 58), Color3.fromRGB(62, 46, 40), 1.4 },
	{ "CasaDoPescador", 44, -58, -16, Color3.fromRGB(122, 178, 192), Color3.fromRGB(122, 78, 50), 1.15 },
	{ "CasaDaPraia", -74, 102, 26, Color3.fromRGB(246, 228, 198), Color3.fromRGB(180, 86, 62), 0.95 },
	{ "ArmazemDoPorto", 72, 104, -26, Color3.fromRGB(170, 134, 98), Color3.fromRGB(84, 62, 44), 1.2 },
	{ "CasaDoAlto", -78, -52, 48, Color3.fromRGB(206, 164, 116), Color3.fromRGB(104, 70, 48), 1 },
	{ "CasaDoMirante", 82, -48, -48, Color3.fromRGB(196, 120, 96), Color3.fromRGB(76, 58, 50), 1 },
}
for _, c in ipairs(casas) do
	casa(c[1], c[2], c[3], c[4], c[5], c[6], c[7])
end

----------------------------------------------------------------------
-- 6) GRANDE SALÃO imponente no topo da vila
----------------------------------------------------------------------
local salao, ySalao = casa("GrandeSalao", 0, -86, 0,
	Color3.fromRGB(148, 98, 64), Color3.fromRGB(90, 50, 44), 2.15)

-- Terraço de pedra na frente do salão
peca(pastaVila, "TerracoSalao", Vector3.new(58, 2, 26),
	Vector3.new(0, ySalao + 0.6, -58), COR.pedra, Enum.Material.Cobblestone)

-- Pilares altos de troncos com anéis dourados
for _, sx in ipairs({ -1, 1 }) do
	cilindro(pastaVila, "PilarSalao", 27, 3.2,
		Vector3.new(sx * 15, ySalao + 14.5, -63), COR.madeiraEscura, Enum.Material.Wood)
	cilindro(pastaVila, "AnelPilar", 1.1, 3.9,
		Vector3.new(sx * 15, ySalao + 24, -63), COR.dourado, Enum.Material.Metal)
	peca(pastaVila, "BasePilar", Vector3.new(5.4, 2.4, 5.4),
		Vector3.new(sx * 15, ySalao + 1.8, -63), COR.pedra, Enum.Material.Rock)
end
peca(pastaVila, "VigaSalao", Vector3.new(36, 2.6, 2.6),
	Vector3.new(0, ySalao + 28.6, -63), COR.madeiraEscura, Enum.Material.Wood)
peca(pastaVila, "PlacaSalao", Vector3.new(13, 4.2, 0.7),
	Vector3.new(0, ySalao + 24.6, -62.4), COR.dourado, Enum.Material.Metal)
peca(pastaVila, "AncoraPlaca", Vector3.new(1.1, 3.4, 0.5),
	Vector3.new(0, ySalao + 24.6, -61.9), COR.ferro, Enum.Material.Metal)

-- Braseiros acesos dos dois lados da entrada
for _, sx in ipairs({ -1, 1 }) do
	cilindro(pastaVila, "Braseiro", 3.4, 4.6,
		Vector3.new(sx * 9, ySalao + 3.2, -56), COR.ferro, Enum.Material.Metal)
	local fogo = peca(pastaVila, "FogoBraseiro", Vector3.new(3.6, 2.2, 3.6),
		Vector3.new(sx * 9, ySalao + 5.6, -56),
		Color3.fromRGB(255, 150, 60), Enum.Material.Neon, Enum.PartType.Ball)
	fogo.CanCollide = false
	local chama = Instance.new("Fire")
	chama.Color = Color3.fromRGB(255, 140, 50)
	chama.SecondaryColor = Color3.fromRGB(255, 210, 110)
	chama.Size = 6
	chama.Heat = 8
	chama.Parent = fogo
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 176, 96)
	luz.Brightness = 1.5
	luz.Range = 42
	luz.Parent = fogo
end

local luzSalao = Instance.new("PointLight")
luzSalao.Color = Color3.fromRGB(255, 184, 104)
luzSalao.Brightness = 1.7
luzSalao.Range = 70
luzSalao.Parent = salao:FindFirstChild("Paredes")

----------------------------------------------------------------------
-- 7) ESTRADA DE PEDRA COM CURVAS + ESCADAS, do porto ao salão
----------------------------------------------------------------------
local caminho = {
	Vector2.new(0, 196), Vector2.new(6, 158), Vector2.new(-6, 122),
	Vector2.new(4, 88), Vector2.new(-5, 54), Vector2.new(6, 20),
	Vector2.new(-5, -14), Vector2.new(4, -42), Vector2.new(0, -56),
}

local function pontoEstrada(t)
	-- Interpola entre os pontos do caminho (t de 0 a 1)
	local total = #caminho - 1
	local pos = limitar(t, 0, 1) * total
	local i = math.min(math.floor(pos) + 1, total)
	local f = pos - (i - 1)
	local a, b = caminho[i], caminho[i + 1]
	return Vector2.new(a.X + (b.X - a.X) * f, a.Y + (b.Y - a.Y) * f)
end

local passosEstrada = 90
for i = 0, passosEstrada - 1 do
	local p = pontoEstrada(i / passosEstrada)
	local q = pontoEstrada((i + 1) / passosEstrada)
	local yP = altura(p.X, p.Y)
	local yQ = altura(q.X, q.Y)
	-- Perto do porto a estrada vira cais plano
	if p.Y > 168 then
		yP = math.max(yP, 5.2)
		yQ = math.max(yQ, 5.2)
	end
	local meio = Vector3.new((p.X + q.X) / 2, (yP + yQ) / 2 + 0.55, (p.Y + q.Y) / 2)
	local alvo = Vector3.new(q.X, yQ + 0.55, q.Y)
	local dist = (alvo - Vector3.new(p.X, yP + 0.55, p.Y)).Magnitude
	local laje = peca(pastaDetalhes, "Estrada",
		Vector3.new(11.5, 1.1, dist + 1.6), meio,
		COR.pedra, Enum.Material.Cobblestone)
	laje.CFrame = CFrame.lookAt(meio, alvo)
	-- Bordas de pedrinhas dos lados da estrada
	if i % 3 == 0 then
		local dir = (alvo - meio)
		local lado = Vector3.new(-dir.Z, 0, dir.X)
		if lado.Magnitude > 0 then
			lado = lado.Unit * 6.4
			for _, sgn in ipairs({ -1, 1 }) do
				local bx, bz = meio.X + lado.X * sgn, meio.Z + lado.Z * sgn
				peca(pastaDetalhes, "BordaEstrada",
					Vector3.new(2.1, 1.7, 2.1),
					Vector3.new(bx, altura(bx, bz) + 0.8, bz),
					COR.pedraEscura, Enum.Material.Rock, Enum.PartType.Wedge,
					CFrame.Angles(0, math.rad(i * 37), 0))
			end
		end
	end
end

-- Praça de pedra no meio da vila, com fonte
local yPraca = altura(0, 44)
cilindro(pastaDetalhes, "Praca", 1.4, 46,
	Vector3.new(0, yPraca + 0.5, 44), COR.pedra, Enum.Material.Cobblestone)
cilindro(pastaDetalhes, "FonteBase", 3.2, 13,
	Vector3.new(14, yPraca + 2.4, 44), COR.pedra, Enum.Material.Rock)
local aguaFonte = cilindro(pastaDetalhes, "FonteAgua", 0.7, 11,
	Vector3.new(14, yPraca + 4.1, 44), COR.aguaClara, Enum.Material.Glass, 0.25)
aguaFonte.CanCollide = false
cilindro(pastaDetalhes, "FonteColuna", 6.5, 2.2,
	Vector3.new(14, yPraca + 6.5, 44), COR.pedra, Enum.Material.Rock)
local jato = cilindro(pastaDetalhes, "FonteJato", 4.6, 1.1,
	Vector3.new(14, yPraca + 11.4, 44), COR.aguaClara, Enum.Material.Glass, 0.35)
jato.CanCollide = false

----------------------------------------------------------------------
-- 8) PORTO COMPLETO: cais de pedra, píer de tábuas, mercado,
--    guindaste, caixas, barris e navios detalhados
----------------------------------------------------------------------
-- Cais de pedra na beira do mar
peca(pastaPorto, "CaisPedra", Vector3.new(120, 7, 34),
	Vector3.new(0, 2.2, 188), COR.pedra, Enum.Material.Cobblestone)
peca(pastaPorto, "CaisBorda", Vector3.new(124, 1.6, 38),
	Vector3.new(0, 6.1, 188), COR.pedraEscura, Enum.Material.Rock)

-- Píer principal de tábuas entrando no mar, com tábuas separadas
for z = 202, 262, 4 do
	peca(pastaPorto, "TabuaPier", Vector3.new(17, 1.1, 3.7),
		Vector3.new(0, 5.9, z), COR.madeiraClara, Enum.Material.WoodPlanks)
end
-- Píer lateral
for x = -58, -10, 4 do
	peca(pastaPorto, "TabuaPierLateral", Vector3.new(3.7, 1.1, 14),
		Vector3.new(x, 5.9, 252), COR.madeiraClara, Enum.Material.WoodPlanks)
end
-- Vigas laterais e postes mergulhando na água
for _, sx in ipairs({ -1, 1 }) do
	peca(pastaPorto, "VigaPier", Vector3.new(1.6, 1.6, 66),
		Vector3.new(sx * 8.2, 5.2, 232), COR.madeiraEscura, Enum.Material.Wood)
	for z = 204, 264, 15 do
		cilindro(pastaPorto, "PostePier", 13, 2,
			Vector3.new(sx * 8, 0.5, z), COR.madeiraEscura, Enum.Material.Wood)
		cilindro(pastaPorto, "AmarraPier", 3.2, 1.1,
			Vector3.new(sx * 7.4, 7.8, z), COR.madeira, Enum.Material.Wood)
	end
end
for x = -58, -12, 15 do
	cilindro(pastaPorto, "PostePierLateral", 13, 2,
		Vector3.new(x, 0.5, 258), COR.madeiraEscura, Enum.Material.Wood)
end

-- Caixas com moldura e barris com anéis de ferro
local function caixa(x, y, z, tamanho, giro)
	local g = giro or 0
	peca(pastaPorto, "Caixa", Vector3.new(tamanho, tamanho, tamanho),
		Vector3.new(x, y, z), COR.madeiraClara, Enum.Material.WoodPlanks,
		Enum.PartType.Block, CFrame.Angles(0, math.rad(g), 0))
	peca(pastaPorto, "CaixaMoldura", Vector3.new(tamanho + 0.35, tamanho * 0.28, tamanho + 0.35),
		Vector3.new(x, y, z), COR.madeiraEscura, Enum.Material.Wood,
		Enum.PartType.Block, CFrame.Angles(0, math.rad(g), 0))
end
local function barril(x, y, z)
	cilindro(pastaPorto, "Barril", 4.8, 3.5, Vector3.new(x, y, z), COR.madeira, Enum.Material.Wood)
	for _, dy in ipairs({ -1.6, 1.6 }) do
		cilindro(pastaPorto, "AnelBarril", 0.55, 3.75,
			Vector3.new(x, y + dy, z), COR.ferro, Enum.Material.Metal)
	end
end
caixa(-24, 9.2, 182, 4.6, 12)
caixa(-24, 13.8, 182, 4.2, 38)
caixa(26, 9.2, 196, 4.6, -16)
caixa(-6, 8.7, 222, 4.4, 24)
caixa(6, 8.7, 244, 4.4, -30)
barril(-17, 9.3, 188)
barril(-13.5, 9.3, 184)
barril(33, 9.3, 188)
barril(5.5, 8.8, 214)
barril(-5.5, 8.8, 254)

-- Barracas do mercado do porto, com toldo listrado
local function barraca(x, z, giro, corA, corB)
	local modelo = Instance.new("Model")
	modelo.Name = "BarracaMercado"
	modelo.Parent = pastaPorto
	local base = CFrame.new(x, 6.9, z) * CFrame.Angles(0, math.rad(giro), 0)
	local function parte(n, tam, desloc, cor, mat, rot)
		local p = Instance.new("Part")
		p.Name = n
		p.Size = tam
		p.Color = cor
		p.Material = mat or Enum.Material.WoodPlanks
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local cf = base * CFrame.new(desloc)
		if rot then
			cf = cf * rot
		end
		p.CFrame = cf
		p.Parent = modelo
		return p
	end
	parte("Balcao", Vector3.new(11, 3.6, 5), Vector3.new(0, 1.8, 0), COR.madeira)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			parte("PosteBarraca", Vector3.new(0.8, 9.5, 0.8),
				Vector3.new(sx * 5.4, 4.75, sz * 3.2), COR.madeiraEscura, Enum.Material.Wood)
		end
	end
	-- Toldo listrado inclinado
	for i = 0, 5 do
		parte("Toldo", Vector3.new(2.15, 0.45, 9.5),
			Vector3.new(-5.4 + i * 2.16, 10.1, 0),
			i % 2 == 0 and corA or corB, Enum.Material.Fabric,
			CFrame.Angles(math.rad(13), 0, 0))
	end
	-- Mercadorias coloridas no balcão
	local cores = {
		Color3.fromRGB(224, 84, 64), Color3.fromRGB(246, 190, 72),
		Color3.fromRGB(104, 184, 96), Color3.fromRGB(150, 100, 190),
	}
	for i = 1, 4 do
		parte("Mercadoria", Vector3.new(2.2, 1.7, 2.2),
			Vector3.new(-4 + i * 2.1, 4.5, 0.6), cores[i], Enum.Material.SmoothPlastic,
			CFrame.Angles(0, math.rad(i * 23), 0))
	end
end
barraca(-38, 186, 8, COR.vermelho, COR.branco)
barraca(40, 184, -8, Color3.fromRGB(52, 110, 160), COR.branco)
barraca(-46, 200, 24, Color3.fromRGB(62, 150, 96), COR.branco)

-- Guindaste grande com cordas e caixa pendurada
cilindro(pastaPorto, "GuindastePoste", 30, 2.8, Vector3.new(16, 21.5, 206), COR.madeiraEscura, Enum.Material.Wood)
peca(pastaPorto, "GuindasteBase", Vector3.new(8, 3, 8),
	Vector3.new(16, 8.2, 206), COR.pedra, Enum.Material.Rock)
viga(pastaPorto, "GuindasteBraco",
	Vector3.new(16, 35.5, 206), Vector3.new(16, 31, 234), 1.9, COR.madeiraEscura, Enum.Material.Wood)
viga(pastaPorto, "GuindasteCordaTraseira",
	Vector3.new(16, 35.5, 206), Vector3.new(16, 8, 190), 0.4, COR.corda, Enum.Material.Fabric)
viga(pastaPorto, "GuindasteCorda",
	Vector3.new(16, 31, 234), Vector3.new(16, 18.5, 234), 0.4, COR.corda, Enum.Material.Fabric)
caixa(16, 15.8, 234, 4.6, 14)

-- Navio detalhado: casco afunilado, convés, balaustrada, dois mastros,
-- velas, cordas, canhões, cabine com janelas e bandeira
local function navio(nome, x, z, giroGraus, corCasco, corVela, escala)
	local s = escala or 1
	local modelo = Instance.new("Model")
	modelo.Name = nome
	modelo.Parent = pastaPorto
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(giroGraus), 0)

	local function parte(n, tam, desloc, cor, mat, forma, rot)
		local p = Instance.new("Part")
		p.Name = n
		p.Size = tam
		p.Color = cor
		p.Material = mat or Enum.Material.WoodPlanks
		p.Shape = forma or Enum.PartType.Block
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local cf = base * CFrame.new(desloc)
		if rot then
			cf = cf * rot
		end
		p.CFrame = cf
		p.Parent = modelo
		return p
	end
	local function pontoLocal(v)
		return (base * CFrame.new(v)).Position
	end

	-- Casco em camadas (mais estreito embaixo, faixa colorida no topo)
	parte("CascoBaixo", Vector3.new(11 * s, 4.5 * s, 36 * s), Vector3.new(0, 2.2 * s, 0), COR.madeiraEscura)
	parte("Casco", Vector3.new(14 * s, 5.5 * s, 40 * s), Vector3.new(0, 6.4 * s, 0), corCasco)
	parte("FaixaCasco", Vector3.new(14.6 * s, 1.5 * s, 40.6 * s), Vector3.new(0, 9.2 * s, 0), COR.dourado, Enum.Material.Wood)
	parte("Proa", Vector3.new(14 * s, 7 * s, 14 * s), Vector3.new(0, 6.6 * s, 26 * s), corCasco,
		Enum.Material.WoodPlanks, Enum.PartType.Wedge, CFrame.Angles(0, math.rad(180), 0))
	parte("Popa", Vector3.new(13 * s, 9 * s, 8 * s), Vector3.new(0, 8.5 * s, -21 * s), corCasco)
	-- Figura de proa dourada
	parte("FiguraProa", Vector3.new(2.6 * s, 5.5 * s, 2.6 * s), Vector3.new(0, 11.5 * s, 31 * s),
		COR.dourado, Enum.Material.Metal, Enum.PartType.Ball)
	parte("GorroProa", Vector3.new(3.4 * s, 1.6 * s, 3.4 * s), Vector3.new(0, 14.6 * s, 31 * s),
		COR.vermelho, Enum.Material.Fabric)
	-- Convés e balaustrada
	parte("Conves", Vector3.new(15 * s, 1.2 * s, 44 * s), Vector3.new(0, 10.2 * s, 1 * s), COR.madeiraClara)
	for _, sx in ipairs({ -1, 1 }) do
		parte("Corrimao", Vector3.new(0.8, 0.8, 42 * s),
			Vector3.new(sx * 7.2 * s, 13.2 * s, 1 * s), COR.madeiraEscura, Enum.Material.Wood)
		for zz = -18, 20, 6 do
			parte("Balustre", Vector3.new(0.65, 2.8 * s, 0.65),
				Vector3.new(sx * 7.2 * s, 11.9 * s, zz * s), COR.madeira, Enum.Material.Wood)
		end
	end
	-- Cabine da popa com janelas acesas
	parte("Cabine", Vector3.new(11 * s, 7 * s, 11 * s), Vector3.new(0, 14.2 * s, -16 * s), COR.madeira)
	parte("TelhadoCabine", Vector3.new(12.6 * s, 1.1 * s, 12.6 * s), Vector3.new(0, 18.1 * s, -16 * s), COR.madeiraEscura)
	for _, fx in ipairs({ -0.3, 0, 0.3 }) do
		parte("JanelaCabine", Vector3.new(2.1 * s, 2.5 * s, 0.5),
			Vector3.new(fx * 11 * s, 14.6 * s, -21.8 * s), COR.vidroQuente, Enum.Material.Neon)
	end
	-- Leme redondo
	parte("Leme", Vector3.new(0.7, 5.2 * s, 5.2 * s), Vector3.new(0, 14.5 * s, -9.5 * s),
		COR.madeiraEscura, Enum.Material.Wood, Enum.PartType.Cylinder,
		CFrame.Angles(0, 0, 0))
	-- Canhões com rodas
	for _, sx in ipairs({ -1, 1 }) do
		for _, zz in ipairs({ -6, 4, 14 }) do
			parte("Canhao", Vector3.new(5.4 * s, 1.7 * s, 1.7 * s),
				Vector3.new(sx * 8 * s, 8.6 * s, zz * s),
				COR.ferro, Enum.Material.Metal, Enum.PartType.Cylinder)
			parte("BaseCanhao", Vector3.new(3.4 * s, 1.6 * s, 3 * s),
				Vector3.new(sx * 6.2 * s, 11.4 * s, zz * s), COR.madeiraEscura, Enum.Material.Wood)
		end
	end
	-- Mastros, vergas, velas e bandeira
	local mastros = {
		{ z = 8, alt = 38, velaLarg = 19, velaAlt = 16 },
		{ z = -8, alt = 30, velaLarg = 15, velaAlt = 12 },
	}
	for _, m in ipairs(mastros) do
		parte("Mastro", Vector3.new(m.alt * s, 1.5 * s, 1.5 * s),
			Vector3.new(0, (10 + m.alt / 2) * s, m.z * s),
			COR.madeiraEscura, Enum.Material.Wood, Enum.PartType.Cylinder,
			CFrame.Angles(0, 0, math.rad(90)))
		parte("Verga", Vector3.new(m.velaLarg * s + 3, 1 * s, 1 * s),
			Vector3.new(0, (10 + m.alt - 4) * s, m.z * s), COR.madeiraEscura, Enum.Material.Wood)
		parte("VergaBaixa", Vector3.new(m.velaLarg * s + 1, 0.85 * s, 0.85 * s),
			Vector3.new(0, (10 + m.alt - 4 - m.velaAlt) * s, m.z * s), COR.madeiraEscura, Enum.Material.Wood)
		-- Vela levemente estufada (três faixas com ângulos diferentes)
		for f = -1, 1 do
			parte("Vela", Vector3.new(m.velaLarg * s / 3, m.velaAlt * s, 0.45),
				Vector3.new(f * m.velaLarg * s / 3, (10 + m.alt - 4 - m.velaAlt / 2) * s,
					(m.z + 0.8 + (1 - math.abs(f)) * 1.1) * s),
				corVela, Enum.Material.Fabric, Enum.PartType.Block,
				CFrame.Angles(0, math.rad(f * 13), 0))
		end
		-- Cesto da gávea no mastro principal
		if m.z == 8 then
			parte("CestoGavea", Vector3.new(4.6 * s, 3.2 * s, 4.6 * s),
				Vector3.new(0, (10 + m.alt - 13) * s, m.z * s),
				COR.madeira, Enum.Material.Wood, Enum.PartType.Cylinder,
				CFrame.Angles(0, 0, math.rad(90)))
		end
		-- Cordas do topo do mastro até a proa, popa e bordas
		local topo = pontoLocal(Vector3.new(0, (10 + m.alt) * s, m.z * s))
		viga(modelo, "CordaProa", topo, pontoLocal(Vector3.new(0, 12 * s, 30 * s)), 0.32, COR.corda, Enum.Material.Fabric)
		viga(modelo, "CordaPopa", topo, pontoLocal(Vector3.new(0, 15 * s, -22 * s)), 0.32, COR.corda, Enum.Material.Fabric)
		for _, sx in ipairs({ -1, 1 }) do
			viga(modelo, "CordaBorda", topo,
				pontoLocal(Vector3.new(sx * 7.2 * s, 12 * s, (m.z - 7) * s)), 0.3, COR.corda, Enum.Material.Fabric)
			viga(modelo, "CordaBorda", topo,
				pontoLocal(Vector3.new(sx * 7.2 * s, 12 * s, (m.z + 7) * s)), 0.3, COR.corda, Enum.Material.Fabric)
		end
	end
	parte("Bandeira", Vector3.new(7.5 * s, 4 * s, 0.35),
		Vector3.new(4.2 * s, 49.5 * s, 8 * s), COR.vermelho, Enum.Material.Fabric,
		Enum.PartType.Block, CFrame.Angles(0, math.rad(-14), 0))
	-- Âncora pendurada na lateral
	parte("AncoraHaste", Vector3.new(0.8, 6 * s, 0.8), Vector3.new(7.8 * s, 6.5 * s, 20 * s),
		COR.ferro, Enum.Material.Metal)
	parte("AncoraBraco", Vector3.new(0.8, 0.8, 5 * s), Vector3.new(7.8 * s, 4 * s, 20 * s),
		COR.ferro, Enum.Material.Metal)
end

navio("NavioDoCapitao", 42, 246, -16, Color3.fromRGB(112, 68, 40), Color3.fromRGB(248, 242, 228), 1.12)
navio("BarcoMercante", -52, 284, 26, Color3.fromRGB(78, 98, 112), Color3.fromRGB(234, 222, 198), 0.92)
navio("BarquinhoDePesca", 82, 214, -42, Color3.fromRGB(152, 72, 54), Color3.fromRGB(242, 234, 216), 0.6)

-- Corda amarrando o navio do capitão ao píer
viga(pastaPorto, "CordaAmarracao",
	Vector3.new(8, 7.8, 252), Vector3.new(34, 11, 262), 0.45, COR.corda, Enum.Material.Fabric)

----------------------------------------------------------------------
-- 9) FAROL alto vermelho e branco na ponta leste do porto
----------------------------------------------------------------------
local farolX, farolZ = 104, 162
local yFarol = math.max(altura(farolX, farolZ), 2)
cilindro(pastaPorto, "BaseFarol", 12, 30, Vector3.new(farolX, yFarol + 1, farolZ), COR.pedra, Enum.Material.Rock)
cilindro(pastaPorto, "PlataformaFarol", 2, 34, Vector3.new(farolX, yFarol + 7.6, farolZ), COR.pedra, Enum.Material.Cobblestone)

local altFaixa = 12
for i = 0, 5 do
	cilindro(pastaPorto, "FarolFaixa" .. (i + 1),
		altFaixa, 18.5 - i * 1.55,
		Vector3.new(farolX, yFarol + 8.6 + altFaixa / 2 + i * altFaixa, farolZ),
		i % 2 == 0 and COR.branco or COR.vermelho,
		Enum.Material.SmoothPlastic)
end
local topoFarol = yFarol + 8.6 + 6 * altFaixa

cilindro(pastaPorto, "FarolGaleria", 1.8, 18, Vector3.new(farolX, topoFarol + 0.9, farolZ), COR.ferro, Enum.Material.Metal)
for graus = 0, 315, 45 do
	local ang = math.rad(graus)
	cilindro(pastaPorto, "FarolGrade", 4.2, 0.55,
		Vector3.new(farolX + math.cos(ang) * 8.4, topoFarol + 3.6, farolZ + math.sin(ang) * 8.4),
		COR.ferro, Enum.Material.Metal)
end
local lampada = cilindro(pastaPorto, "FarolLampada", 7, 10.5,
	Vector3.new(farolX, topoFarol + 5.2, farolZ), COR.vidroQuente, Enum.Material.Neon, 0.12)
lampada.CanCollide = false
local luzFarol = Instance.new("PointLight")
luzFarol.Color = Color3.fromRGB(255, 216, 142)
luzFarol.Brightness = 2.6
luzFarol.Range = 160
luzFarol.Parent = lampada
-- Feixe de luz girando devagar (cone transparente)
local feixe = peca(pastaPorto, "FarolFeixe",
	Vector3.new(120, 13, 13),
	Vector3.new(farolX + 62, topoFarol + 5.2, farolZ),
	Color3.fromRGB(255, 226, 160), Enum.Material.Neon,
	Enum.PartType.Cylinder, nil, 0.88)
feixe.CanCollide = false
task.spawn(function()
	while feixe.Parent do
		local t = os.clock() * 0.35
		feixe.CFrame = CFrame.new(farolX, topoFarol + 5.2, farolZ)
			* CFrame.Angles(0, t, 0)
			* CFrame.new(62, 0, 0)
		task.wait()
	end
end)

-- Telhado em cone (cilindros afunilando) + ponta dourada
for i = 0, 3 do
	cilindro(pastaPorto, "FarolTelhado" .. i, 3.4, 16 - i * 3.6,
		Vector3.new(farolX, topoFarol + 10.2 + i * 3.1, farolZ),
		COR.vermelho, Enum.Material.SmoothPlastic)
end
peca(pastaPorto, "FarolPonta", Vector3.new(2.2, 2.2, 2.2),
	Vector3.new(farolX, topoFarol + 23.6, farolZ),
	COR.dourado, Enum.Material.Metal, Enum.PartType.Ball)

peca(pastaPorto, "FarolPorta", Vector3.new(4, 7.4, 0.7),
	Vector3.new(farolX, yFarol + 12.3, farolZ + 9), COR.madeiraEscura, Enum.Material.Wood)
for i = 1, 4 do
	peca(pastaPorto, "FarolJanela" .. i, Vector3.new(2.4, 3, 0.6),
		Vector3.new(farolX, yFarol + 22 + i * 13, farolZ + 8.6 - i * 0.75),
		COR.vidroQuente, Enum.Material.Neon)
end
-- Casinha do faroleiro ao lado
casa("CasaDoFaroleiro", 82, 146, -32,
	Color3.fromRGB(244, 238, 224), Color3.fromRGB(182, 46, 42), 0.9)

----------------------------------------------------------------------
-- 10) ÁRVORES MODELADAS: pinheiros em camadas e palmeiras
----------------------------------------------------------------------
local function pinheiro(x, z, escala)
	local s = escala or 1
	local y = altura(x, z)
	cilindro(pastaNatureza, "PinheiroTronco", 10 * s, 2.4 * s,
		Vector3.new(x, y + 5 * s, z), COR.madeiraEscura, Enum.Material.Wood)
	-- Camadas de folhagem afunilando (cone de verdade, sem bola)
	local camadas = 5
	for i = 0, camadas - 1 do
		local diametro = (16 - i * 2.7) * s
		cilindro(pastaNatureza, "PinheiroCopa", 5.2 * s, diametro,
			Vector3.new(x, y + (10.5 + i * 4.1) * s, z),
			i % 2 == 0 and Color3.fromRGB(50, 108, 64) or Color3.fromRGB(60, 122, 72),
			Enum.Material.Grass)
	end
	cilindro(pastaNatureza, "PinheiroPonta", 5 * s, 2.6 * s,
		Vector3.new(x, y + (10.5 + camadas * 4.1) * s, z),
		Color3.fromRGB(54, 114, 68), Enum.Material.Grass)
end

local function arvoreFolhosa(x, z, escala)
	local s = escala or 1
	local y = altura(x, z)
	-- Tronco com galhos
	cilindro(pastaNatureza, "ArvoreTronco", 11 * s, 2.8 * s,
		Vector3.new(x, y + 5.5 * s, z), COR.madeiraEscura, Enum.Material.Wood)
	for i = 1, 3 do
		local ang = math.rad(i * 120 + x)
		viga(pastaNatureza, "Galho",
			Vector3.new(x, y + 9.5 * s, z),
			Vector3.new(x + math.cos(ang) * 6 * s, y + 14.5 * s, z + math.sin(ang) * 6 * s),
			1.15 * s, COR.madeiraEscura, Enum.Material.Wood)
	end
	-- Copa em vários tufos achatados (não é uma bola só)
	local tufos = {
		{ 0, 17.5, 0, 17 }, { -6.5, 15, 3, 12 }, { 6.5, 15.5, -3, 12.5 },
		{ 2, 20.5, 4, 11 }, { -3, 19.5, -5, 10.5 },
	}
	for i, t in ipairs(tufos) do
		peca(pastaNatureza, "CopaTufo",
			Vector3.new(t[4] * s, t[4] * 0.72 * s, t[4] * s),
			Vector3.new(x + t[1] * s, y + t[2] * s, z + t[3] * s),
			i % 2 == 0 and Color3.fromRGB(84, 156, 76) or Color3.fromRGB(72, 142, 70),
			Enum.Material.Grass, Enum.PartType.Ball,
			CFrame.Angles(0, math.rad(i * 47), 0))
	end
	-- Frutinhas vermelhas
	for i = 1, 6 do
		local ang = math.rad(i * 61 + z)
		peca(pastaNatureza, "Frutinha", Vector3.new(0.9, 0.9, 0.9),
			Vector3.new(x + math.cos(ang) * 7.6 * s, y + (15 + (i % 3) * 2) * s, z + math.sin(ang) * 7.6 * s),
			Color3.fromRGB(214, 70, 64), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
end

local function palmeira(x, z, inclinacao, escala)
	local s = escala or 1
	local y = altura(x, z)
	-- Tronco curvo em segmentos
	local topo = Vector3.new(x, y, z)
	local atual = topo
	for i = 1, 4 do
		local proximo = atual + Vector3.new(inclinacao * 1.7 * s, 4.6 * s, inclinacao * 0.7 * s)
		viga(pastaNatureza, "PalmeiraTronco", atual, proximo, 1.85 * s, COR.madeira, Enum.Material.Wood)
		atual = proximo
	end
	topo = atual
	-- Folhas longas caindo para os lados
	for i = 1, 8 do
		local ang = math.rad(i * 45 + x)
		local folha = peca(pastaNatureza, "FolhaPalmeira",
			Vector3.new(15 * s, 0.45, 3.4 * s),
			topo + Vector3.new(math.cos(ang) * 6.4 * s, 1.6 * s, math.sin(ang) * 6.4 * s),
			Color3.fromRGB(66, 158, 82), Enum.Material.Grass,
			Enum.PartType.Wedge,
			CFrame.Angles(0, -ang, math.rad(-26)))
		folha.CanCollide = false
	end
	for i = 1, 3 do
		peca(pastaNatureza, "Coco", Vector3.new(1.5, 1.5, 1.5),
			topo + Vector3.new((i - 2) * 1.5, -0.9, (i % 2) * 1.4 - 0.7),
			Color3.fromRGB(112, 82, 48), Enum.Material.Wood, Enum.PartType.Ball)
	end
end

local pinheiros = {
	{ -104, 18, 1.15 }, { 108, 8, 1.1 }, { -96, -44, 1.25 }, { 100, -52, 1.2 },
	{ -72, -84, 1.05 }, { 76, -88, 1 }, { -132, -84, 1.35 }, { 136, -78, 1.3 },
	{ -58, -112, 1.1 }, { 62, -116, 1.15 }, { -118, 52, 1 }, { 122, 58, 1.05 },
	{ -40, 96, 0.85 }, { 48, 118, 0.85 }, { -142, -18, 1.3 }, { 146, -10, 1.25 },
}
for _, p in ipairs(pinheiros) do
	pinheiro(p[1], p[2], p[3])
end

local folhosas = {
	{ -92, 66, 1.05 }, { 94, 70, 1 }, { -108, -8, 1.15 }, { 112, -18, 1.1 },
	{ -64, -44, 0.95 }, { 68, -40, 0.95 }, { -126, 92, 1 }, { 130, 96, 1.05 },
	{ -30, -96, 0.9 }, { 34, -100, 0.9 },
}
for _, a in ipairs(folhosas) do
	arvoreFolhosa(a[1], a[2], a[3])
end

palmeira(-98, 142, 1, 1.05)
palmeira(100, 134, -1, 1)
palmeira(-126, 104, 1, 0.95)
palmeira(128, 110, -1, 1)
palmeira(-64, 158, 1, 0.9)
palmeira(66, 160, -1, 0.9)

-- Arbustos e flores espalhados (detalhe sem pesar)
local arbustos = {
	{ -22, 78 }, { 24, 82 }, { -70, 52 }, { 74, 48 }, { -44, 8 }, { 48, 2 },
	{ -28, -34 }, { 30, -38 }, { -92, -66 }, { 96, -62 }, { -16, 132 }, { 20, 136 },
}
for i, a in ipairs(arbustos) do
	local y = altura(a[1], a[2])
	peca(pastaNatureza, "Arbusto", Vector3.new(6.5, 4.2, 6.5),
		Vector3.new(a[1], y + 1.9, a[2]),
		Color3.fromRGB(76, 148, 74), Enum.Material.Grass, Enum.PartType.Ball,
		CFrame.Angles(0, math.rad(i * 53), 0))
	peca(pastaNatureza, "FloresArbusto", Vector3.new(4.6, 2.2, 4.6),
		Vector3.new(a[1] + 1.6, y + 3.9, a[2] + 1.2),
		i % 2 == 0 and Color3.fromRGB(238, 150, 170) or Color3.fromRGB(250, 214, 96),
		Enum.Material.Grass, Enum.PartType.Ball)
end

----------------------------------------------------------------------
-- 11) CACHOEIRA da montanha até o laguinho, com rio até a praia
----------------------------------------------------------------------
-- Véu de água em faixas descendo a encosta oeste
local queda = {
	Vector3.new(-58, 0, -118), Vector3.new(-68, 0, -102),
	Vector3.new(-76, 0, -86), Vector3.new(-82, 0, -70),
}
for i = 1, #queda - 1 do
	local a, b = queda[i], queda[i + 1]
	local yA = altura(a.X, a.Z) + 2.5
	local yB = altura(b.X, b.Z) + 1.2
	local meio = Vector3.new((a.X + b.X) / 2, (yA + yB) / 2, (a.Z + b.Z) / 2)
	local alvo = Vector3.new(b.X, yB, b.Z)
	local dist = (alvo - Vector3.new(a.X, yA, a.Z)).Magnitude
	local veu = peca(pastaNatureza, "Cachoeira",
		Vector3.new(10.5, 1.1, dist + 3), meio,
		COR.aguaClara, Enum.Material.Glass, Enum.PartType.Block, nil, 0.32)
	veu.CFrame = CFrame.lookAt(meio, alvo)
	veu.CanCollide = false
	-- Filete branco de espuma no meio da queda
	local filete = peca(pastaNatureza, "EspumaQueda",
		Vector3.new(4.2, 1.3, dist + 2), meio + Vector3.new(0, 0.35, 0),
		COR.espuma, Enum.Material.SmoothPlastic, Enum.PartType.Block, nil, 0.45)
	filete.CFrame = CFrame.lookAt(meio + Vector3.new(0, 0.35, 0), alvo + Vector3.new(0, 0.35, 0))
	filete.CanCollide = false
end

-- Laguinho na base da cachoeira
local yLago = altura(-84, -58)
cilindro(pastaNatureza, "LagoBorda", 2.6, 46,
	Vector3.new(-84, yLago - 0.4, -58), COR.pedra, Enum.Material.Rock)
local lago = cilindro(pastaNatureza, "Laguinho", 1.2, 41,
	Vector3.new(-84, yLago + 0.9, -58), COR.aguaClara, Enum.Material.Glass, 0.22)
lago.CanCollide = false
local espumaLago = cilindro(pastaNatureza, "EspumaLago", 0.6, 24,
	Vector3.new(-82, yLago + 1.6, -64), COR.espuma, Enum.Material.SmoothPlastic, 0.5)
espumaLago.CanCollide = false

-- Riozinho do lago descendo até a praia
local rio = {
	Vector2.new(-80, -40), Vector2.new(-76, -14), Vector2.new(-74, 14),
	Vector2.new(-78, 44), Vector2.new(-84, 78), Vector2.new(-90, 116),
}
for i = 1, #rio - 1 do
	local a, b = rio[i], rio[i + 1]
	local yA = altura(a.X, a.Y) + 0.65
	local yB = altura(b.X, b.Y) + 0.65
	local meio = Vector3.new((a.X + b.X) / 2, (yA + yB) / 2, (a.Y + b.Y) / 2)
	local alvo = Vector3.new(b.X, yB, b.Y)
	local dist = (alvo - Vector3.new(a.X, yA, a.Y)).Magnitude
	local trecho = peca(pastaNatureza, "Rio",
		Vector3.new(8.5, 0.8, dist + 2.5), meio,
		COR.aguaClara, Enum.Material.Glass, Enum.PartType.Block, nil, 0.28)
	trecho.CFrame = CFrame.lookAt(meio, alvo)
	trecho.CanCollide = false
end

-- Pontezinha de madeira sobre o rio, perto da vila
local yPonte = altura(-75, 28)
for i = -3, 3 do
	peca(pastaDetalhes, "TabuaPonte", Vector3.new(15, 0.8, 2.1),
		Vector3.new(-75, yPonte + 2.6 - math.abs(i) * 0.28, 28 + i * 2.25),
		COR.madeiraClara, Enum.Material.WoodPlanks)
end
for _, sx in ipairs({ -1, 1 }) do
	viga(pastaDetalhes, "CorrimaoPonte",
		Vector3.new(-75 + sx * 7.2, yPonte + 5.6, 20.5),
		Vector3.new(-75 + sx * 7.2, yPonte + 5.6, 35.5),
		0.65, COR.madeiraEscura, Enum.Material.Wood)
end

----------------------------------------------------------------------
-- 12) TOCHAS E LAMPIÕES com fogo de verdade
----------------------------------------------------------------------
local function tocha(x, z, yBase, comLuz)
	local y = yBase or altura(x, z)
	cilindro(pastaDetalhes, "TochaPoste", 7.5, 0.95,
		Vector3.new(x, y + 3.75, z), COR.madeiraEscura, Enum.Material.Wood)
	cilindro(pastaDetalhes, "TochaCopo", 1.5, 2.1,
		Vector3.new(x, y + 7.9, z), COR.ferro, Enum.Material.Metal)
	local chama = peca(pastaDetalhes, "TochaChama",
		Vector3.new(1.8, 2.5, 1.8),
		Vector3.new(x, y + 9.4, z),
		Color3.fromRGB(255, 166, 66), Enum.Material.Neon, Enum.PartType.Ball)
	chama.CanCollide = false
	local fogo = Instance.new("Fire")
	fogo.Color = Color3.fromRGB(255, 140, 50)
	fogo.SecondaryColor = Color3.fromRGB(255, 214, 116)
	fogo.Size = 4.2
	fogo.Heat = 6
	fogo.Parent = chama
	if comLuz then
		local luz = Instance.new("PointLight")
		luz.Color = Color3.fromRGB(255, 178, 98)
		luz.Brightness = 1.25
		luz.Range = 36
		luz.Parent = chama
	end
end

-- Ao longo da estrada (luz só em algumas, para não pesar)
for i = 0, 8 do
	local p = pontoEstrada(i / 9)
	local lado = i % 2 == 0 and -8.5 or 8.5
	tocha(p.X + lado, p.Y, nil, i % 2 == 0)
end
-- Praça, porto e píer
tocha(-16, 44, nil, true)
tocha(24, 34, nil, false)
tocha(-30, 196, 6.9, true)
tocha(30, 196, 6.9, false)
tocha(-7.2, 228, 6.4, true)
tocha(7.2, 258, 6.4, false)

----------------------------------------------------------------------
-- 13) SPAWN DO JOGADOR no píer, olhando para a vila
----------------------------------------------------------------------
local spawn = Instance.new("SpawnLocation")
spawn.Name = "SpawnMarSemFim"
spawn.Size = Vector3.new(10, 1, 10)
spawn.Position = Vector3.new(0, 7, 214)
spawn.Color = COR.dourado
spawn.Material = Enum.Material.WoodPlanks
spawn.Anchored = true
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = ilha

print("[MAR SEM FIM] Ilha principal v2 construída! Aperte Play e explore. 🏴‍☠️")

end


----------------------------------------------------------------------
-- AJUDANTES DO SERVIDOR
----------------------------------------------------------------------
local function peca(pai, nome, tamanho, posicao, cor, material, forma, rotacao, transparencia)
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tamanho
	p.Color = cor
	p.Material = material or Enum.Material.SmoothPlastic
	p.Shape = forma or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if transparencia then
		p.Transparency = transparencia
	end
	local cf = CFrame.new(posicao)
	if rotacao then
		cf = cf * rotacao
	end
	p.CFrame = cf
	p.Parent = pai
	return p
end

local function cilindro(pai, nome, altura, diametro, posicao, cor, material)
	return peca(pai, nome, Vector3.new(altura, diametro, diametro), posicao, cor, material,
		Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.rad(90)))
end

local function placaTexto(pai, texto, tamanho, posicao, corFundo, corTexto, rotacaoY)
	local placa = peca(pai, "Placa", tamanho, posicao, corFundo, Enum.Material.WoodPlanks,
		nil, rotacaoY and CFrame.Angles(0, rotacaoY, 0) or nil)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.Parent = placa
	local rotulo = Instance.new("TextLabel")
	rotulo.Size = UDim2.new(1, 0, 1, 0)
	rotulo.BackgroundTransparency = 1
	rotulo.Text = texto
	rotulo.TextColor3 = corTexto
	rotulo.Font = Enum.Font.GothamBlack
	rotulo.TextScaled = true
	rotulo.Parent = gui
	return placa
end

local function alturaChao(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local excluir = { mundo }
	local mobs = Workspace:FindFirstChild("MobsMarSemFim")
	if mobs then
		table.insert(excluir, mobs)
	end
	params.FilterDescendantsInstances = excluir
	local resultado = Workspace:Raycast(Vector3.new(x, 320, z), Vector3.new(0, -640, 0), params)
	if resultado then
		return resultado.Position.Y
	end
	return 8
end

local function promptEm(parte, textoAcao, textoObjeto, aoUsar)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = textoAcao
	prompt.ObjectText = textoObjeto
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = parte
	prompt.Triggered:Connect(aoUsar)
	return prompt
end

local function aviso(player, texto)
	player:SetAttribute("Aviso", texto)
	-- Balãozinho rápido em cima do personagem
	local char = player.Character
	local cabeca = char and char:FindFirstChild("Head")
	if cabeca then
		local antigo = cabeca:FindFirstChild("AvisoMarSemFim")
		if antigo then
			antigo:Destroy()
		end
		local placa = Instance.new("BillboardGui")
		placa.Name = "AvisoMarSemFim"
		placa.Size = UDim2.new(0, 260, 0, 44)
		placa.StudsOffset = Vector3.new(0, 3.4, 0)
		placa.AlwaysOnTop = true
		placa.Parent = cabeca
		local rotulo = Instance.new("TextLabel")
		rotulo.Size = UDim2.new(1, 0, 1, 0)
		rotulo.BackgroundColor3 = Color3.fromRGB(10, 22, 40)
		rotulo.BackgroundTransparency = 0.2
		rotulo.TextColor3 = Color3.fromRGB(255, 220, 130)
		rotulo.Font = Enum.Font.GothamBold
		rotulo.TextScaled = true
		rotulo.Text = texto
		rotulo.Parent = placa
		task.delay(3.2, function()
			if placa.Parent then
				placa:Destroy()
			end
		end)
	end
end

----------------------------------------------------------------------
-- MAR MAIOR (para caber as outras ilhas) + horizonte longe
----------------------------------------------------------------------
do
	local Terrain = Workspace.Terrain
	-- Anel de mar ao redor da área da ilha principal (sem apagar a ilha)
	for _, regiao in ipairs({
		{ CFrame.new(0, -4.5, -2600), Vector3.new(7000, 9, 3000) },
		{ CFrame.new(0, -4.5, 2600), Vector3.new(7000, 9, 3000) },
		{ CFrame.new(-2600, -4.5, 0), Vector3.new(3000, 9, 2200) },
		{ CFrame.new(2600, -4.5, 0), Vector3.new(3000, 9, 2200) },
	}) do
		Terrain:FillBlock(regiao[1], regiao[2], Enum.Material.Water)
	end
	Lighting.FogStart = 900
	Lighting.FogEnd = 4200
end

----------------------------------------------------------------------
-- AS OUTRAS 9 ILHAS TEMÁTICAS (10 no total com a principal)
----------------------------------------------------------------------
local ilhasDistantes = {
	{ Nome = "Lagoa Serena", X = -950, Z = 650, Tema = "pesca", Cor = Color3.fromRGB(92, 168, 92), Areia = Color3.fromRGB(238, 216, 164) },
	{ Nome = "Estreito das Correntes", X = 980, Z = 720, Tema = "forte", Cor = Color3.fromRGB(120, 118, 112), Areia = Color3.fromRGB(220, 204, 170) },
	{ Nome = "Mil Barracas", X = -1250, Z = -420, Tema = "mercado", Cor = Color3.fromRGB(196, 148, 72), Areia = Color3.fromRGB(242, 220, 170) },
	{ Nome = "Véspera Afundada", X = 1250, Z = -520, Tema = "magos", Cor = Color3.fromRGB(86, 78, 150), Areia = Color3.fromRGB(168, 162, 190) },
	{ Nome = "Torres de Gelo", X = -620, Z = -1250, Tema = "gelo", Cor = Color3.fromRGB(196, 230, 248), Areia = Color3.fromRGB(240, 248, 255) },
	{ Nome = "Penhascos do Trovão", X = 680, Z = -1280, Tema = "vulcao", Cor = Color3.fromRGB(74, 66, 66), Areia = Color3.fromRGB(120, 104, 96) },
	{ Nome = "Duna da Lamparina", X = -1550, Z = 420, Tema = "deserto", Cor = Color3.fromRGB(232, 196, 120), Areia = Color3.fromRGB(244, 218, 156) },
	{ Nome = "Fortaleza da Corrente de Ferro", X = 1580, Z = 380, Tema = "fortaleza", Cor = Color3.fromRGB(70, 74, 88), Areia = Color3.fromRGB(150, 146, 138) },
	{ Nome = "Ilha do Primeiro Capitão", X = 0, Z = -1750, Tema = "tesouro", Cor = Color3.fromRGB(84, 160, 104), Areia = Color3.fromRGB(246, 226, 168) },
}

local pontosMob = {}
local function registrarMob(x, y, z, nivelExtra)
	table.insert(pontosMob, { Pos = Vector3.new(x, y, z), NivelExtra = nivelExtra or 0 })
end
-- Mobs também na ilha principal (praia, vila e encosta)
for _, p in ipairs({ { -60, 150 }, { 70, 140 }, { -90, 60 }, { 95, 40 }, { -40, -20 }, { 55, -50 }, { 0, 95 } }) do
	registrarMob(p[1], alturaChao(p[1], p[2]) + 3, p[2], 0)
end

local function arvoreSimples(pai, x, y, z, corCopa, escala)
	escala = escala or 1
	cilindro(pai, "Tronco", 9 * escala, 1.8 * escala, Vector3.new(x, y + 4.5 * escala, z),
		Color3.fromRGB(102, 70, 42), Enum.Material.Wood)
	peca(pai, "Copa", Vector3.new(11, 9, 11) * escala, Vector3.new(x, y + 12 * escala, z),
		corCopa, Enum.Material.Grass, Enum.PartType.Ball)
	peca(pai, "Copa2", Vector3.new(8, 7, 8) * escala, Vector3.new(x + 3.5 * escala, y + 15 * escala, z + 2),
		corCopa, Enum.Material.Grass, Enum.PartType.Ball)
end

local function casaSimples(pai, x, y, z, corParede, corTelhado, rotacaoY)
	local casa = Instance.new("Model")
	casa.Name = "Casa"
	casa.Parent = pai
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, rotacaoY or 0, 0)
	local function parteLocal(nome, tamanho, desloc, cor, material, rot)
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = tamanho
		p.Color = cor
		p.Material = material or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = cf * CFrame.new(desloc) * (rot or CFrame.new())
		p.Parent = casa
		return p
	end
	parteLocal("Parede", Vector3.new(16, 11, 14), Vector3.new(0, 5.5, 0), corParede, Enum.Material.WoodPlanks)
	parteLocal("TelhadoE", Vector3.new(11, 1.2, 16), Vector3.new(-4.2, 13.4, 0), corTelhado, Enum.Material.Wood, CFrame.Angles(0, 0, math.rad(38)))
	parteLocal("TelhadoD", Vector3.new(11, 1.2, 16), Vector3.new(4.2, 13.4, 0), corTelhado, Enum.Material.Wood, CFrame.Angles(0, 0, math.rad(-38)))
	parteLocal("Porta", Vector3.new(4, 7, 0.6), Vector3.new(0, 3.5, 7.1), Color3.fromRGB(82, 54, 32), Enum.Material.Wood)
	parteLocal("Janela", Vector3.new(3.4, 3.4, 0.6), Vector3.new(-4.6, 6.4, 7.1), Color3.fromRGB(255, 198, 96), Enum.Material.Neon)
	parteLocal("Janela2", Vector3.new(3.4, 3.4, 0.6), Vector3.new(4.6, 6.4, 7.1), Color3.fromRGB(255, 198, 96), Enum.Material.Neon)
	return casa
end

local function bauTesouro(pai, x, y, z, ouroPremio)
	local bau = peca(pai, "Baú", Vector3.new(5, 3, 3.6), Vector3.new(x, y + 1.5, z),
		Color3.fromRGB(110, 72, 36), Enum.Material.WoodPlanks)
	peca(pai, "TampaBaú", Vector3.new(5.3, 1.4, 3.9), Vector3.new(x, y + 3.6, z),
		Color3.fromRGB(140, 94, 46), Enum.Material.Wood)
	peca(pai, "FechoBaú", Vector3.new(1, 1.6, 0.5), Vector3.new(x, y + 2.8, z + 2),
		Color3.fromRGB(224, 180, 86), Enum.Material.Metal)
	local abertoPor = {}
	promptEm(bau, "Abrir baú", "💰 Tesouro", function(player)
		if abertoPor[player.UserId] then
			aviso(player, "Esse baú tu já abriu, capitão!")
			return
		end
		abertoPor[player.UserId] = true
		local stats = player:FindFirstChild("leaderstats")
		local ouro = stats and stats:FindFirstChild("Ouro")
		if ouro then
			ouro.Value = ouro.Value + ouroPremio
		end
		aviso(player, "💰 +" .. ouroPremio .. " de ouro do baú!")
	end)
	return bau
end

for indice, ilha in ipairs(ilhasDistantes) do
	local pastaIlha = Instance.new("Folder")
	pastaIlha.Name = ilha.Nome
	pastaIlha.Parent = mundo
	local x, z = ilha.X, ilha.Z
	local raio = 105 + (indice % 3) * 22
	-- Base da ilha em camadas (praia, grama/tema, topo)
	cilindro(pastaIlha, "Praia", 10, raio * 2, Vector3.new(x, 1, z), ilha.Areia, Enum.Material.Sand)
	cilindro(pastaIlha, "Chão", 14, raio * 1.72, Vector3.new(x, 6, z), ilha.Cor,
		ilha.Tema == "gelo" and Enum.Material.Ice or Enum.Material.Grass)
	cilindro(pastaIlha, "Topo", 12, raio * 1.15, Vector3.new(x, 13, z), ilha.Cor,
		ilha.Tema == "vulcao" and Enum.Material.Rock or Enum.Material.Grass)
	local topoY = 19
	-- Píer simples para desembarcar
	peca(pastaIlha, "Píer", Vector3.new(10, 1.4, 70), Vector3.new(x, 4.5, z + raio + 18),
		Color3.fromRGB(140, 98, 58), Enum.Material.WoodPlanks)
	for i = -2, 2 do
		cilindro(pastaIlha, "PostePíer", 9, 1.4, Vector3.new(x + (i % 2 == 0 and -4.4 or 4.4), 1, z + raio + 18 + i * 13),
			Color3.fromRGB(96, 66, 40), Enum.Material.Wood)
	end
	placaTexto(pastaIlha, "⚓ " .. ilha.Nome, Vector3.new(46, 9, 1.4),
		Vector3.new(x, topoY + 12, z + raio * 0.52), Color3.fromRGB(82, 54, 32), Color3.fromRGB(255, 220, 130))
	-- Casas e natureza conforme o tema
	local coresCasa = {
		Color3.fromRGB(238, 220, 190), Color3.fromRGB(214, 120, 90),
		Color3.fromRGB(140, 180, 214), Color3.fromRGB(240, 236, 224),
	}
	for i = 1, 4 do
		local angulo = (i / 4) * math.pi * 2 + indice
		local hx = x + math.cos(angulo) * raio * 0.42
		local hz = z + math.sin(angulo) * raio * 0.42
		casaSimples(pastaIlha, hx, topoY, hz, coresCasa[(i + indice) % 4 + 1],
			Color3.fromRGB(150, 56, 44), -angulo)
	end
	for i = 1, 7 do
		local angulo = math.random() * math.pi * 2
		local dist = raio * (0.25 + math.random() * 0.4)
		local corCopa = ilha.Tema == "gelo" and Color3.fromRGB(220, 242, 252)
			or ilha.Tema == "deserto" and Color3.fromRGB(96, 168, 92)
			or Color3.fromRGB(56, 138, 70)
		arvoreSimples(pastaIlha, x + math.cos(angulo) * dist, topoY, z + math.sin(angulo) * dist,
			corCopa, 0.9 + math.random() * 0.5)
	end
	-- Marco especial de cada tema
	if ilha.Tema == "gelo" then
		for i = 1, 5 do
			peca(pastaIlha, "EspigãoGelo", Vector3.new(6, 34 + i * 5, 6),
				Vector3.new(x - 30 + i * 14, topoY + 16, z - 34),
				Color3.fromRGB(190, 228, 250), Enum.Material.Ice, Enum.PartType.Ball)
		end
	elseif ilha.Tema == "vulcao" then
		cilindro(pastaIlha, "Vulcão", 52, 74, Vector3.new(x, topoY + 24, z - 30),
			Color3.fromRGB(66, 60, 60), Enum.Material.Rock)
		local lava = cilindro(pastaIlha, "Lava", 3, 30, Vector3.new(x, topoY + 51, z - 30),
			Color3.fromRGB(255, 96, 32), Enum.Material.Neon)
		lava.CanCollide = false
	elseif ilha.Tema == "deserto" then
		for i = 0, 4 do
			peca(pastaIlha, "Pirâmide", Vector3.new(56 - i * 11, 8, 56 - i * 11),
				Vector3.new(x, topoY + 4 + i * 8, z - 26),
				Color3.fromRGB(226, 192, 128), Enum.Material.Sandstone)
		end
	elseif ilha.Tema == "magos" then
		for i = 1, 4 do
			local cristal = peca(pastaIlha, "Cristal", Vector3.new(4, 15, 4),
				Vector3.new(x - 30 + i * 18, topoY + 9, z - 30),
				Color3.fromRGB(150, 110, 255), Enum.Material.Neon, Enum.PartType.Ball,
				CFrame.Angles(math.rad(14), 0, math.rad(10)))
			cristal.CanCollide = false
		end
	elseif ilha.Tema == "fortaleza" or ilha.Tema == "forte" then
		for i = 0, 7 do
			local angulo = (i / 8) * math.pi * 2
			peca(pastaIlha, "Muralha", Vector3.new(30, 20, 4),
				Vector3.new(x + math.cos(angulo) * 52, topoY + 10, z + math.sin(angulo) * 52),
				Color3.fromRGB(96, 98, 108), Enum.Material.Concrete, nil,
				CFrame.Angles(0, -angulo + math.pi / 2, 0))
		end
		cilindro(pastaIlha, "Torre", 44, 18, Vector3.new(x, topoY + 22, z - 20),
			Color3.fromRGB(110, 112, 124), Enum.Material.Concrete)
	elseif ilha.Tema == "tesouro" then
		peca(pastaIlha, "CruzTesouro", Vector3.new(3, 26, 3), Vector3.new(x, topoY + 13, z - 24),
			Color3.fromRGB(224, 180, 86), Enum.Material.Metal)
		peca(pastaIlha, "CruzTesouro2", Vector3.new(17, 3, 3), Vector3.new(x, topoY + 19, z - 24),
			Color3.fromRGB(224, 180, 86), Enum.Material.Metal)
	end
	bauTesouro(pastaIlha, x + 16, topoY, z + 18, 90 + indice * 35)
	registrarMob(x - 24, topoY + 3, z + 30, indice)
	registrarMob(x + 30, topoY + 3, z - 8, indice)
end


----------------------------------------------------------------------
-- MERCADO, FERREIRO, QUADRO DE CAÇADAS E CARTAZ (ilha principal)
----------------------------------------------------------------------
local function barraca(x, z, corToldo, textoPlaca)
	local y = alturaChao(x, z)
	local pasta = Instance.new("Folder")
	pasta.Name = textoPlaca
	pasta.Parent = mundo
	peca(pasta, "Balcão", Vector3.new(14, 4.4, 5), Vector3.new(x, y + 2.2, z),
		Color3.fromRGB(140, 98, 58), Enum.Material.WoodPlanks)
	for _, dx in ipairs({ -6.4, 6.4 }) do
		for _, dz in ipairs({ -2.4, 2.4 }) do
			cilindro(pasta, "Poste", 11, 0.9, Vector3.new(x + dx, y + 5.5, z + dz),
				Color3.fromRGB(96, 66, 40), Enum.Material.Wood)
		end
	end
	for i = 0, 4 do
		peca(pasta, "Toldo", Vector3.new(3.2, 0.7, 9), Vector3.new(x - 6.4 + i * 3.2, y + 11.4, z),
			i % 2 == 0 and corToldo or Color3.fromRGB(246, 240, 226), Enum.Material.Fabric,
			nil, CFrame.Angles(math.rad(10), 0, 0))
	end
	placaTexto(pasta, textoPlaca, Vector3.new(15, 3.6, 0.8), Vector3.new(x, y + 8.6, z + 3.4),
		Color3.fromRGB(82, 54, 32), Color3.fromRGB(255, 220, 130))
	return pasta, y
end

local pastaMercado, yMercado = barraca(22, 58, Color3.fromRGB(196, 52, 44), "🪙 MERCADO")
local balcaoMercado = pastaMercado:FindFirstChild("Balcão")
promptEm(balcaoMercado, "Vender loot", "🪙 Mercado — 18 ouros por item", function(player)
	local loot = player:GetAttribute("Loot") or 0
	if loot <= 0 then
		aviso(player, "Sem loot pra vender. Derrota uns mobs!")
		return
	end
	player:SetAttribute("Loot", 0)
	local stats = player:FindFirstChild("leaderstats")
	local ouro = stats and stats:FindFirstChild("Ouro")
	if ouro then
		ouro.Value = ouro.Value + loot * 18
	end
	aviso(player, "🪙 Vendeu " .. loot .. " itens por " .. (loot * 18) .. " ouros!")
end)

local pastaFerreiro = barraca(-24, 46, Color3.fromRGB(52, 62, 84), "🔨 FERREIRO")
local balcaoFerreiro = pastaFerreiro:FindFirstChild("Balcão")
promptEm(balcaoFerreiro, "Melhorar arma", "🔨 Ferreiro — +1 de dano por nível", function(player)
	local nivel = player:GetAttribute("ArmaNivel") or 0
	local custo = 60 + nivel * 55
	local stats = player:FindFirstChild("leaderstats")
	local ouro = stats and stats:FindFirstChild("Ouro")
	if not ouro or ouro.Value < custo then
		aviso(player, "Precisa de " .. custo .. " ouros pra melhorar.")
		return
	end
	ouro.Value = ouro.Value - custo
	player:SetAttribute("ArmaNivel", nivel + 1)
	aviso(player, "🔨 Arma melhorada para +" .. (nivel + 1) .. "!")
end)

do
	local x, z = 8, 78
	local y = alturaChao(x, z)
	cilindro(mundo, "PosteQuadro", 10, 1, Vector3.new(x - 5, y + 5, z), Color3.fromRGB(96, 66, 40), Enum.Material.Wood)
	cilindro(mundo, "PosteQuadro2", 10, 1, Vector3.new(x + 5, y + 5, z), Color3.fromRGB(96, 66, 40), Enum.Material.Wood)
	local quadro = placaTexto(mundo, "🎯 QUADRO DE CAÇADAS\nAperta E e pega uma missão!",
		Vector3.new(15, 8, 1), Vector3.new(x, y + 8, z), Color3.fromRGB(70, 48, 30), Color3.fromRGB(255, 230, 170))
	promptEm(quadro, "Pegar caçada", "🎯 Quadro de Caçadas", function(player)
		if (player:GetAttribute("CacadaRestam") or 0) > 0 then
			aviso(player, "Termina a caçada atual primeiro, capitão!")
			return
		end
		local alvos = { "Caranguejo Bravo", "Esqueleto Pirata", "Caranguejo Rei" }
		local alvo = alvos[math.random(1, #alvos)]
		local quantidade = math.random(3, 5)
		player:SetAttribute("CacadaAlvo", alvo)
		player:SetAttribute("CacadaRestam", quantidade)
		player:SetAttribute("Cacada", "caçar " .. quantidade .. "x " .. alvo)
		aviso(player, "🎯 Caçada: derrota " .. quantidade .. "x " .. alvo)
	end)
	-- Cartaz de procurado
	local cx, cz = -14, 86
	local cy = alturaChao(cx, cz)
	cilindro(mundo, "PosteCartaz", 11, 1, Vector3.new(cx, cy + 5.5, cz), Color3.fromRGB(96, 66, 40), Enum.Material.Wood)
	placaTexto(mundo, "🏴‍☠️ PROCURADO 🏴‍☠️\nCapitão Fundador\nRecompensa sobe a cada vitória!",
		Vector3.new(13, 10, 0.9), Vector3.new(cx, cy + 9, cz),
		Color3.fromRGB(238, 222, 188), Color3.fromRGB(90, 40, 30))
end

----------------------------------------------------------------------
-- CAVERNA COM CHEFE (encosta oeste da ilha principal)
----------------------------------------------------------------------
local posChefe
do
	local x, z = -118, -58
	local y = alturaChao(x, z)
	local caverna = Instance.new("Folder")
	caverna.Name = "Caverna"
	caverna.Parent = mundo
	-- Boca da caverna: arco de pedras escuras
	for i = 0, 6 do
		local angulo = (i / 6) * math.pi
		peca(caverna, "PedraBoca", Vector3.new(9, 9, 9),
			Vector3.new(x + math.cos(angulo) * 15, y + math.sin(angulo) * 15, z),
			Color3.fromRGB(62, 60, 66), Enum.Material.Rock, Enum.PartType.Ball)
	end
	local fundo = peca(caverna, "FundoCaverna", Vector3.new(34, 26, 2), Vector3.new(x, y + 11, z - 26),
		Color3.fromRGB(16, 16, 22), Enum.Material.Rock)
	fundo.CanCollide = true
	peca(caverna, "ChãoCaverna", Vector3.new(36, 1.6, 30), Vector3.new(x, y + 0.8, z - 12),
		Color3.fromRGB(52, 50, 56), Enum.Material.Rock)
	for _, dx in ipairs({ -16, 16 }) do
		peca(caverna, "ParedeCaverna", Vector3.new(3, 24, 30), Vector3.new(x + dx, y + 12, z - 12),
			Color3.fromRGB(58, 56, 64), Enum.Material.Rock)
	end
	peca(caverna, "TetoCaverna", Vector3.new(36, 3, 30), Vector3.new(x, y + 25, z - 12),
		Color3.fromRGB(48, 46, 54), Enum.Material.Rock)
	for i = 1, 4 do
		local cristal = peca(caverna, "CristalCaverna", Vector3.new(2.4, 7, 2.4),
			Vector3.new(x - 12 + i * 7, y + 4.5, z - 22),
			Color3.fromRGB(120, 220, 255), Enum.Material.Neon, Enum.PartType.Ball,
			CFrame.Angles(math.rad(12), 0, math.rad(-8)))
		cristal.CanCollide = false
	end
	placaTexto(caverna, "💀 CAVERNA DO CAPITÃO ESQUELETO", Vector3.new(34, 6, 1),
		Vector3.new(x, y + 21, z + 3), Color3.fromRGB(30, 28, 36), Color3.fromRGB(255, 120, 90))
	bauTesouro(caverna, x + 11, y + 1.6, z - 20, 400)
	posChefe = Vector3.new(x, y + 5, z - 16)
end

----------------------------------------------------------------------
-- TRIPULAÇÃO NPC: Nina, Beto e Tuca andando e falando
----------------------------------------------------------------------
local pastaTripulacao = Instance.new("Folder")
pastaTripulacao.Name = "TripulacaoMarSemFim"
pastaTripulacao.Parent = Workspace

local function criarNPC(nome, corCamisa, corCalca, corCabelo, falas, pontos)
	local modelo = Instance.new("Model")
	modelo.Name = nome
	local raiz = Instance.new("Part")
	raiz.Name = "HumanoidRootPart"
	raiz.Size = Vector3.new(2, 2, 1)
	raiz.Transparency = 1
	raiz.CanCollide = false
	raiz.Position = Vector3.new(pontos[1][1], alturaChao(pontos[1][1], pontos[1][2]) + 4, pontos[1][2])
	raiz.Parent = modelo
	local function parteCorpo(nomeParte, tamanho, desloc, cor)
		local p = Instance.new("Part")
		p.Name = nomeParte
		p.Size = tamanho
		p.Color = cor
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = raiz.CFrame * CFrame.new(desloc)
		p.Parent = modelo
		local solda = Instance.new("WeldConstraint")
		solda.Part0 = raiz
		solda.Part1 = p
		solda.Parent = p
		return p
	end
	local pele = Color3.fromRGB(238, 196, 158)
	parteCorpo("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 0, 0), corCamisa)
	parteCorpo("Head", Vector3.new(1.25, 1.25, 1.25), Vector3.new(0, 1.65, 0), pele)
	parteCorpo("Cabelo", Vector3.new(1.4, 0.55, 1.4), Vector3.new(0, 2.35, 0), corCabelo)
	parteCorpo("Left Arm", Vector3.new(0.85, 2, 0.85), Vector3.new(-1.45, 0, 0), corCamisa)
	parteCorpo("Right Arm", Vector3.new(0.85, 2, 0.85), Vector3.new(1.45, 0, 0), corCamisa)
	parteCorpo("Left Leg", Vector3.new(0.9, 2, 0.9), Vector3.new(-0.5, -2, 0), corCalca)
	parteCorpo("Right Leg", Vector3.new(0.9, 2, 0.9), Vector3.new(0.5, -2, 0), corCalca)
	local hum = Instance.new("Humanoid")
	hum.WalkSpeed = 9
	hum.MaxHealth = 500
	hum.Health = 500
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = modelo
	modelo.PrimaryPart = raiz
	modelo.Parent = pastaTripulacao

	local placa = Instance.new("BillboardGui")
	placa.Size = UDim2.new(0, 220, 0, 76)
	placa.StudsOffset = Vector3.new(0, 4.4, 0)
	placa.AlwaysOnTop = true
	placa.Parent = raiz
	local rotulo = Instance.new("TextLabel")
	rotulo.Size = UDim2.new(1, 0, 1, 0)
	rotulo.BackgroundColor3 = Color3.fromRGB(10, 22, 40)
	rotulo.BackgroundTransparency = 0.25
	rotulo.TextColor3 = Color3.fromRGB(255, 240, 210)
	rotulo.Font = Enum.Font.GothamBold
	rotulo.TextScaled = true
	rotulo.Text = nome
	rotulo.Parent = placa

	task.spawn(function()
		local indice = 1
		while modelo.Parent do
			local ponto = pontos[indice]
			rotulo.Text = nome .. "\n💬 " .. falas[math.random(1, #falas)]
			hum:MoveTo(Vector3.new(ponto[1], alturaChao(ponto[1], ponto[2]) + 3, ponto[2]))
			local chegou = hum.MoveToFinished:Wait()
			if not chegou then
				task.wait(1)
			end
			task.wait(math.random(3, 7))
			indice = indice % #pontos + 1
		end
	end)
	return modelo
end

criarNPC("🧭 Nina, a Navegadora", Color3.fromRGB(36, 120, 160), Color3.fromRGB(44, 48, 72),
	Color3.fromRGB(60, 36, 24),
	{ "O vento tá bom pra velejar!", "Tem ilha nova no mapa, capitão!", "Não esquece do quadro de caçadas." },
	{ { 14, 96 }, { -10, 60 }, { 30, 30 }, { 0, 130 } })
criarNPC("🍖 Beto, o Cozinheiro", Color3.fromRGB(238, 232, 220), Color3.fromRGB(120, 84, 50),
	Color3.fromRGB(30, 30, 30),
	{ "Hoje tem peixe assado!", "Vende o loot no mercado, rende bem.", "Caranguejo Rei dá um ensopado..." },
	{ { 26, 66 }, { 6, 44 }, { -18, 80 }, { 18, 110 } })
criarNPC("🔭 Tuca, o Vigia", Color3.fromRGB(64, 140, 76), Color3.fromRGB(82, 64, 44),
	Color3.fromRGB(150, 96, 50),
	{ "Navio no horizonte!", "O ferreiro melhora tua arma.", "A caverna do oeste dá medo..." },
	{ { -8, 150 }, { 12, 120 }, { -26, 96 }, { 4, 70 } })


----------------------------------------------------------------------
-- MOBS: caranguejos, esqueletos e o chefe da caverna
----------------------------------------------------------------------
local pastaMobs = Instance.new("Folder")
pastaMobs.Name = "MobsMarSemFim"
pastaMobs.Parent = Workspace

local TIPOS_MOB = {
	{ Nome = "Caranguejo Bravo", Level = 1, Vida = 45, Dano = 6, XP = 30, Ouro = 12, Cor = Color3.fromRGB(220, 80, 50), Tamanho = Vector3.new(3.4, 1.7, 2.6) },
	{ Nome = "Esqueleto Pirata", Level = 2, Vida = 85, Dano = 10, XP = 55, Ouro = 25, Cor = Color3.fromRGB(235, 230, 215), Tamanho = Vector3.new(2, 3.6, 1.2) },
	{ Nome = "Caranguejo Rei", Level = 3, Vida = 160, Dano = 14, XP = 110, Ouro = 60, Cor = Color3.fromRGB(160, 40, 90), Tamanho = Vector3.new(4.8, 2.5, 3.6) },
}
local TIPO_CHEFE = { Nome = "💀 Capitão Esqueleto", Level = 10, Vida = 950, Dano = 26, XP = 650, Ouro = 500,
	Cor = Color3.fromRGB(240, 234, 218), Tamanho = Vector3.new(3.4, 6.2, 2), Chefe = true }

local darXP -- definido na parte dos jogadores, logo abaixo

local function jogadorMaisPerto(posicao, distanciaMax)
	local melhor, melhorDist = nil, distanciaMax or 75
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local raiz = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if raiz and hum and hum.Health > 0 then
			local dist = (raiz.Position - posicao).Magnitude
			if dist < melhorDist then
				melhor, melhorDist = player, dist
			end
		end
	end
	return melhor, melhorDist
end

local function criarMob(tipo, posicao, nivelExtra)
	nivelExtra = nivelExtra or 0
	local vida = math.floor(tipo.Vida * (1 + nivelExtra * 0.22))
	local dano = math.floor(tipo.Dano * (1 + nivelExtra * 0.15))
	local mob = Instance.new("Model")
	mob.Name = tipo.Nome
	mob:SetAttribute("NomeMob", tipo.Nome)
	local corpo = Instance.new("Part")
	corpo.Name = "HumanoidRootPart"
	corpo.Size = tipo.Tamanho
	corpo.Color = tipo.Cor
	corpo.Material = Enum.Material.SmoothPlastic
	corpo.Position = posicao
	corpo.TopSurface = Enum.SurfaceType.Smooth
	corpo.BottomSurface = Enum.SurfaceType.Smooth
	corpo.Parent = mob
	-- Detalhes: garras/olhos do caranguejo, cabeça do esqueleto, coroa do chefe
	local function detalhe(tamanho, desloc, cor, forma)
		local p = Instance.new("Part")
		p.Size = tamanho
		p.Color = cor
		p.Material = Enum.Material.SmoothPlastic
		p.Shape = forma or Enum.PartType.Block
		p.CanCollide = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = corpo.CFrame * CFrame.new(desloc)
		p.Parent = mob
		local solda = Instance.new("WeldConstraint")
		solda.Part0 = corpo
		solda.Part1 = p
		solda.Parent = p
		return p
	end
	if string.find(tipo.Nome, "Caranguejo") then
		detalhe(Vector3.new(1.4, 1.4, 1.4), Vector3.new(-tipo.Tamanho.X * 0.75, 0.5, -1), tipo.Cor, Enum.PartType.Ball)
		detalhe(Vector3.new(1.4, 1.4, 1.4), Vector3.new(tipo.Tamanho.X * 0.75, 0.5, -1), tipo.Cor, Enum.PartType.Ball)
		detalhe(Vector3.new(0.45, 0.45, 0.45), Vector3.new(-0.7, tipo.Tamanho.Y * 0.75, -1.1), Color3.fromRGB(20, 20, 20), Enum.PartType.Ball)
		detalhe(Vector3.new(0.45, 0.45, 0.45), Vector3.new(0.7, tipo.Tamanho.Y * 0.75, -1.1), Color3.fromRGB(20, 20, 20), Enum.PartType.Ball)
	else
		detalhe(Vector3.new(1.5, 1.5, 1.5), Vector3.new(0, tipo.Tamanho.Y * 0.72, 0), tipo.Cor, Enum.PartType.Ball)
		detalhe(Vector3.new(0.4, 0.4, 0.3), Vector3.new(-0.36, tipo.Tamanho.Y * 0.76, -0.72), Color3.fromRGB(255, 60, 40), Enum.PartType.Ball)
		detalhe(Vector3.new(0.4, 0.4, 0.3), Vector3.new(0.36, tipo.Tamanho.Y * 0.76, -0.72), Color3.fromRGB(255, 60, 40), Enum.PartType.Ball)
		if tipo.Chefe then
			detalhe(Vector3.new(2, 0.9, 2), Vector3.new(0, tipo.Tamanho.Y * 0.72 + 1.1, 0),
				Color3.fromRGB(224, 180, 86), Enum.PartType.Cylinder)
		end
	end
	local hum = Instance.new("Humanoid")
	hum.MaxHealth = vida
	hum.Health = vida
	hum.WalkSpeed = tipo.Chefe and 13 or 10.5
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = mob
	mob.PrimaryPart = corpo
	mob.Parent = pastaMobs

	local placa = Instance.new("BillboardGui")
	placa.Size = UDim2.new(0, 200, 0, 52)
	placa.StudsOffset = Vector3.new(0, tipo.Tamanho.Y / 2 + 1.8, 0)
	placa.AlwaysOnTop = true
	placa.Parent = corpo
	local rotulo = Instance.new("TextLabel")
	rotulo.Size = UDim2.new(1, 0, 1, 0)
	rotulo.BackgroundTransparency = 1
	rotulo.TextColor3 = tipo.Chefe and Color3.fromRGB(255, 120, 90) or Color3.fromRGB(255, 255, 255)
	rotulo.TextStrokeTransparency = 0.35
	rotulo.Font = Enum.Font.GothamBold
	rotulo.TextScaled = true
	rotulo.Text = tipo.Nome .. "  LV " .. (tipo.Level + nivelExtra) .. "  ⚡" .. (vida + dano * 5)
	rotulo.Parent = placa

	local ultimoToque = 0
	corpo.Touched:Connect(function(parte)
		local char = parte.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player then
			return
		end
		local humJogador = char:FindFirstChildOfClass("Humanoid")
		if not humJogador or humJogador.Health <= 0 then
			return
		end
		local agora = os.clock()
		if agora - ultimoToque < 1 then
			return
		end
		ultimoToque = agora
		humJogador:TakeDamage(dano)
	end)

	hum.Died:Connect(function()
		-- Loot do ÚLTIMO golpe: XP, ouro, item de loot e recompensa
		local userId = mob:GetAttribute("UltimoAtacante")
		if userId then
			local player = Players:GetPlayerByUserId(userId)
			if player then
				if darXP then
					darXP(player, math.floor(tipo.XP * (1 + nivelExtra * 0.2)))
				end
				local stats = player:FindFirstChild("leaderstats")
				local ouro = stats and stats:FindFirstChild("Ouro")
				local recompensa = stats and stats:FindFirstChild("Recompensa")
				if ouro then
					ouro.Value = ouro.Value + math.floor(tipo.Ouro * (1 + nivelExtra * 0.2))
				end
				if recompensa then
					recompensa.Value = recompensa.Value + (tipo.Chefe and 5000 or 60 + nivelExtra * 25)
				end
				player:SetAttribute("Loot", (player:GetAttribute("Loot") or 0) + (tipo.Chefe and 10 or 1))
				-- Progresso da caçada
				if player:GetAttribute("CacadaAlvo") == tipo.Nome then
					local restam = (player:GetAttribute("CacadaRestam") or 1) - 1
					player:SetAttribute("CacadaRestam", restam)
					if restam <= 0 then
						player:SetAttribute("CacadaAlvo", "")
						player:SetAttribute("Cacada", "sem caçada")
						if ouro then
							ouro.Value = ouro.Value + 180
						end
						if darXP then
							darXP(player, 120)
						end
						aviso(player, "🎯 Caçada completa! +180 ouros e +120 XP")
					else
						player:SetAttribute("Cacada", "caçar " .. restam .. "x " .. tipo.Nome)
						aviso(player, "🎯 Faltam " .. restam .. "x " .. tipo.Nome)
					end
				elseif tipo.Chefe then
					aviso(player, "💀 CHEFE DERROTADO! Tesouro é teu, capitão!")
				end
			end
		end
		task.wait(1.2)
		mob:Destroy()
	end)

	task.spawn(function()
		local casa = posicao
		while mob.Parent and hum.Health > 0 do
			local player = jogadorMaisPerto(corpo.Position, tipo.Chefe and 90 or 70)
			if player and player.Character then
				local raiz = player.Character:FindFirstChild("HumanoidRootPart")
				if raiz then
					hum:MoveTo(raiz.Position)
				end
			elseif (corpo.Position - casa).Magnitude > 26 then
				hum:MoveTo(casa)
			end
			task.wait(0.6)
		end
	end)
	return mob
end

-- Mantém mobs vivos nos pontos (ilha principal + ilhas distantes) e o chefe
task.spawn(function()
	while true do
		for _, ponto in ipairs(pontosMob) do
			local perto = 0
			for _, mob in ipairs(pastaMobs:GetChildren()) do
				local raiz = mob:FindFirstChild("HumanoidRootPart")
				if raiz and (raiz.Position - ponto.Pos).Magnitude < 60 then
					perto = perto + 1
				end
			end
			if perto < 2 then
				local tipo = TIPOS_MOB[math.random(1, #TIPOS_MOB)]
				local pos = ponto.Pos + Vector3.new(math.random(-14, 14), 2, math.random(-14, 14))
				criarMob(tipo, pos, ponto.NivelExtra)
			end
		end
		local chefeVivo = false
		for _, mob in ipairs(pastaMobs:GetChildren()) do
			if mob.Name == TIPO_CHEFE.Nome then
				chefeVivo = true
			end
		end
		if not chefeVivo then
			criarMob(TIPO_CHEFE, posChefe, 0)
		end
		task.wait(6)
	end
end)

----------------------------------------------------------------------
-- NAVIO FUNCIONAL: senta no leme e veleja entre as ilhas
----------------------------------------------------------------------
local navio = Instance.new("Model")
navio.Name = "NavioMarSemFim"
navio.Parent = Workspace
do
	local origem = CFrame.new(0, 3.2, 292) -- ancorado depois do píer
	local raiz = Instance.new("Part")
	raiz.Name = "Casco"
	raiz.Size = Vector3.new(13, 4.5, 34)
	raiz.Color = Color3.fromRGB(110, 72, 40)
	raiz.Material = Enum.Material.WoodPlanks
	raiz.CFrame = origem
	raiz.TopSurface = Enum.SurfaceType.Smooth
	raiz.BottomSurface = Enum.SurfaceType.Smooth
	raiz.Parent = navio
	navio.PrimaryPart = raiz
	local function parteNavio(nome, tamanho, desloc, cor, material, forma, rot)
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = tamanho
		p.Color = cor
		p.Material = material or Enum.Material.Wood
		p.Shape = forma or Enum.PartType.Block
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = origem * CFrame.new(desloc) * (rot or CFrame.new())
		p.Parent = navio
		local solda = Instance.new("WeldConstraint")
		solda.Part0 = raiz
		solda.Part1 = p
		solda.Parent = p
		return p
	end
	parteNavio("Convés", Vector3.new(12, 1, 32), Vector3.new(0, 2.7, 0), Color3.fromRGB(170, 122, 76), Enum.Material.WoodPlanks)
	parteNavio("Proa", Vector3.new(9, 4, 9), Vector3.new(0, 1.4, -19), Color3.fromRGB(110, 72, 40), Enum.Material.WoodPlanks, nil, CFrame.Angles(0, math.rad(45), 0))
	parteNavio("FiguraProa", Vector3.new(2.4, 2.4, 2.4), Vector3.new(0, 4.6, -22), Color3.fromRGB(220, 80, 50), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	parteNavio("Cabine", Vector3.new(10, 6, 9), Vector3.new(0, 6, 11), Color3.fromRGB(124, 84, 50), Enum.Material.WoodPlanks)
	parteNavio("TelhadoCabine", Vector3.new(11, 1, 10), Vector3.new(0, 9.4, 11), Color3.fromRGB(82, 54, 32), Enum.Material.Wood)
	for _, lado in ipairs({ -1, 1 }) do
		parteNavio("Borda", Vector3.new(0.8, 2.4, 32), Vector3.new(lado * 6.1, 4.2, 0), Color3.fromRGB(82, 54, 32), Enum.Material.Wood)
		for i = 1, 3 do
			parteNavio("Canhão", Vector3.new(3.6, 1.1, 1.1), Vector3.new(lado * 6.8, 3.6, -8 + i * 7),
				Color3.fromRGB(44, 44, 50), Enum.Material.Metal, Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.rad(90)))
		end
	end
	for _, mastroZ in ipairs({ -8, 4 }) do
		parteNavio("Mastro", Vector3.new(1.1, 30, 1.1), Vector3.new(0, 17, mastroZ), Color3.fromRGB(96, 66, 40), Enum.Material.Wood)
		parteNavio("Vela", Vector3.new(15, 11, 0.5), Vector3.new(0, 21, mastroZ + 0.8),
			Color3.fromRGB(246, 240, 226), Enum.Material.Fabric)
		parteNavio("VelaListra", Vector3.new(15, 2.4, 0.55), Vector3.new(0, 17.4, mastroZ + 0.8),
			Color3.fromRGB(196, 52, 44), Enum.Material.Fabric)
	end
	parteNavio("Bandeira", Vector3.new(6, 3.4, 0.4), Vector3.new(3.2, 31, 4), Color3.fromRGB(24, 24, 30), Enum.Material.Fabric)
	for i = 1, 3 do
		parteNavio("DegrauEscada", Vector3.new(4, 0.8, 2), Vector3.new(0, 0.6 + i * 1.7, 18.5 - i * 0.6),
			Color3.fromRGB(170, 122, 76), Enum.Material.WoodPlanks)
	end
	local leme = Instance.new("VehicleSeat")
	leme.Name = "Leme"
	leme.Size = Vector3.new(3, 1, 3)
	leme.Color = Color3.fromRGB(224, 180, 86)
	leme.Material = Enum.Material.Wood
	leme.MaxSpeed = 42
	leme.Torque = 10
	leme.TurnSpeed = 1
	leme.CFrame = origem * CFrame.new(0, 4.2, 5.5)
	leme.Parent = navio
	local soldaLeme = Instance.new("WeldConstraint")
	soldaLeme.Part0 = raiz
	soldaLeme.Part1 = leme
	soldaLeme.Parent = leme
	placaTexto(navio, "🦀 CARANGUEJO-LEÃO\nSenta no leme dourado pra velejar!",
		Vector3.new(18, 6, 0.8), (origem * CFrame.new(0, 8, 15.8)).Position,
		Color3.fromRGB(82, 54, 32), Color3.fromRGB(255, 220, 130))
	-- A placa nasce ancorada; solda ela no casco para viajar junto
	local placaNavio = navio:FindFirstChild("Placa")
	if placaNavio then
		placaNavio.Anchored = false
		local soldaPlaca = Instance.new("WeldConstraint")
		soldaPlaca.Part0 = raiz
		soldaPlaca.Part1 = placaNavio
		soldaPlaca.Parent = placaNavio
	end

	local RunServiceLocal = game:GetService("RunService")
	RunServiceLocal.Heartbeat:Connect(function()
		if not raiz.Parent then
			return
		end
		local frente = leme.ThrottleFloat or 0
		local virar = leme.SteerFloat or 0
		local olhar = raiz.CFrame.LookVector
		local plano = Vector3.new(olhar.X, 0, olhar.Z)
		if plano.Magnitude < 0.01 then
			plano = Vector3.new(0, 0, -1)
		end
		plano = plano.Unit
		local velocidadeAlvo = plano * (frente * 42)
		local erroAltura = 3.2 - raiz.Position.Y
		raiz.AssemblyLinearVelocity = Vector3.new(velocidadeAlvo.X, erroAltura * 2.2, velocidadeAlvo.Z)
		raiz.AssemblyAngularVelocity = Vector3.new(0, -virar * 0.55, 0)
	end)
end


----------------------------------------------------------------------
-- JOGADORES: classes, raças, aura/título, arma, guarda-roupa
----------------------------------------------------------------------
local CLASSES = {
	Espadachim = { Dano = 24, Alcance = 10, Recarga = 0.42, Velocidade = 17, Vida = 135, Arma = "⚔️ Katana" },
	Atirador = { Dano = 19, Alcance = 65, Recarga = 0.8, Velocidade = 18, Vida = 112, Arma = "🏹 Arco" },
	Navegador = { Dano = 17, Alcance = 38, Recarga = 1.0, Velocidade = 16, Vida = 108, Arma = "🪄 Cajado" },
	Medico = { Dano = 9, Alcance = 26, Recarga = 0.9, Velocidade = 17, Vida = 118, Arma = "💚 Frasco" },
}

local RACAS = {
	{ Nome = "🧑 Humano", Peso = 40, Info = "Equilibrado: +10% de XP", Dano = 1, Vida = 1, Velocidade = 0, Critico = 0.15, XP = 1.1 },
	{ Nome = "🧝 Elfo da Névoa", Peso = 20, Info = "+25% crítico e +2 velocidade, -15% vida", Dano = 1, Vida = 0.85, Velocidade = 2, Critico = 0.4, XP = 1 },
	{ Nome = "🧔 Anão do Porto", Peso = 18, Info = "+35% vida, -2 velocidade", Dano = 1.05, Vida = 1.35, Velocidade = -2, Critico = 0.15, XP = 1 },
	{ Nome = "🧜 Tritão", Peso = 14, Info = "+20% ouro do loot e +1 velocidade", Dano = 1, Vida = 1, Velocidade = 1, Critico = 0.15, XP = 1, OuroExtra = 1.2 },
	{ Nome = "🔱 Guardião do Abismo", Peso = 8, Info = "Raro! +30% dano e +15% vida", Dano = 1.3, Vida = 1.15, Velocidade = 0, Critico = 0.22, XP = 1 },
}

local function sortearRaca()
	local total = 0
	for _, raca in ipairs(RACAS) do
		total = total + raca.Peso
	end
	local sorteio = math.random(1, total)
	for _, raca in ipairs(RACAS) do
		sorteio = sorteio - raca.Peso
		if sorteio <= 0 then
			return raca
		end
	end
	return RACAS[1]
end

local function dadosRaca(player)
	local nome = player:GetAttribute("Raca")
	for _, raca in ipairs(RACAS) do
		if raca.Nome == nome then
			return raca
		end
	end
	return RACAS[1]
end

darXP = function(player, quantidade)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	local level = stats:FindFirstChild("Level")
	local xp = stats:FindFirstChild("XP")
	if not level or not xp then
		return
	end
	xp.Value = xp.Value + math.floor(quantidade * (dadosRaca(player).XP or 1))
	while xp.Value >= 100 * level.Value do
		xp.Value = xp.Value - 100 * level.Value
		level.Value = level.Value + 1
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.MaxHealth = hum.MaxHealth + 10
			hum.Health = hum.MaxHealth
		end
		aviso(player, "⭐ LEVEL UP! Agora LV " .. level.Value)
	end
end

local CORES_ROUPA = {
	Vermelho = Color3.fromRGB(182, 46, 42),
	Azul = Color3.fromRGB(36, 84, 160),
	Verde = Color3.fromRGB(38, 128, 76),
	Preto = Color3.fromRGB(28, 28, 34),
	Dourado = Color3.fromRGB(214, 164, 60),
	Roxo = Color3.fromRGB(104, 58, 168),
}

local function aplicarVisual(player)
	local char = player.Character
	if not char then
		return
	end
	local cor = CORES_ROUPA[player:GetAttribute("CorRoupa") or "Vermelho"]
	if cor then
		local coresCorpo = char:FindFirstChildOfClass("BodyColors")
		if not coresCorpo then
			coresCorpo = Instance.new("BodyColors")
			coresCorpo.Parent = char
		end
		coresCorpo.TorsoColor3 = cor
		coresCorpo.LeftArmColor3 = cor
		coresCorpo.RightArmColor3 = cor
		coresCorpo.LeftLegColor3 = Color3.fromRGB(70, 52, 40)
		coresCorpo.RightLegColor3 = Color3.fromRGB(70, 52, 40)
	end
	local cabeca = char:FindFirstChild("Head")
	local antigo = char:FindFirstChild("AcessorioMarSemFim")
	if antigo then
		antigo:Destroy()
	end
	if not cabeca then
		return
	end
	local acessorio = player:GetAttribute("Acessorio") or "Chapéu"
	if acessorio == "Nenhum" then
		return
	end
	local modelo = Instance.new("Model")
	modelo.Name = "AcessorioMarSemFim"
	local function pecaAcessorio(tamanho, desloc, corPeca, forma)
		local p = Instance.new("Part")
		p.Size = tamanho
		p.Color = corPeca
		p.Material = Enum.Material.SmoothPlastic
		p.Shape = forma or Enum.PartType.Block
		p.CanCollide = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = cabeca.CFrame * CFrame.new(desloc)
		p.Parent = modelo
		local solda = Instance.new("WeldConstraint")
		solda.Part0 = cabeca
		solda.Part1 = p
		solda.Parent = p
		return p
	end
	if acessorio == "Chapéu" then
		pecaAcessorio(Vector3.new(2.6, 0.35, 2.6), Vector3.new(0, 0.75, 0), Color3.fromRGB(40, 34, 30), Enum.PartType.Cylinder)
		pecaAcessorio(Vector3.new(1.7, 1.1, 1.7), Vector3.new(0, 1.3, 0), Color3.fromRGB(52, 44, 38))
		pecaAcessorio(Vector3.new(0.5, 1.3, 0.2), Vector3.new(0.9, 1.7, 0), Color3.fromRGB(220, 60, 60))
	elseif acessorio == "Bandana" then
		pecaAcessorio(Vector3.new(1.45, 0.7, 1.45), Vector3.new(0, 0.62, 0), Color3.fromRGB(196, 52, 44))
		pecaAcessorio(Vector3.new(0.5, 1.1, 0.2), Vector3.new(0.75, 0.1, 0.55), Color3.fromRGB(196, 52, 44))
	elseif acessorio == "Papagaio" then
		pecaAcessorio(Vector3.new(0.8, 1.1, 0.8), Vector3.new(1.35, 0.9, 0), Color3.fromRGB(52, 190, 92), Enum.PartType.Ball)
		pecaAcessorio(Vector3.new(0.55, 0.55, 0.55), Vector3.new(1.35, 1.65, -0.15), Color3.fromRGB(70, 210, 110), Enum.PartType.Ball)
		pecaAcessorio(Vector3.new(0.35, 0.3, 0.55), Vector3.new(1.35, 1.55, -0.6), Color3.fromRGB(255, 176, 48))
	end
	modelo.Parent = char
end

local atacar -- definido abaixo, usado pela ferramenta
local function darArma(player)
	local mochila = player:FindFirstChildOfClass("Backpack")
	if not mochila then
		return
	end
	for _, item in ipairs(mochila:GetChildren()) do
		if item:IsA("Tool") and item:GetAttribute("MarSemFim") then
			item:Destroy()
		end
	end
	local char = player.Character
	if char then
		for _, item in ipairs(char:GetChildren()) do
			if item:IsA("Tool") and item:GetAttribute("MarSemFim") then
				item:Destroy()
			end
		end
	end
	local classe = CLASSES[player:GetAttribute("Classe") or "Espadachim"] or CLASSES.Espadachim
	local ferramenta = Instance.new("Tool")
	ferramenta.Name = classe.Arma
	ferramenta:SetAttribute("MarSemFim", true)
	ferramenta.RequiresHandle = true
	ferramenta.CanBeDropped = false
	local cabo = Instance.new("Part")
	cabo.Name = "Handle"
	cabo.Size = Vector3.new(0.45, 3.6, 0.45)
	cabo.Color = Color3.fromRGB(210, 218, 230)
	cabo.Material = Enum.Material.Metal
	cabo.TopSurface = Enum.SurfaceType.Smooth
	cabo.BottomSurface = Enum.SurfaceType.Smooth
	cabo.Parent = ferramenta
	ferramenta.Activated:Connect(function()
		if atacar then
			atacar(player)
		end
	end)
	ferramenta.Parent = mochila
end

local function aplicarClasse(player, curar)
	local dados = CLASSES[player:GetAttribute("Classe") or "Espadachim"] or CLASSES.Espadachim
	local raca = dadosRaca(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		local stats = player:FindFirstChild("leaderstats")
		local level = stats and stats:FindFirstChild("Level")
		local bonusLevel = level and (level.Value - 1) * 10 or 0
		hum.MaxHealth = math.floor(dados.Vida * raca.Vida) + bonusLevel
		hum.WalkSpeed = dados.Velocidade + raca.Velocidade
			+ (player:GetAttribute("Correndo") and 7 or 0)
		if curar then
			hum.Health = hum.MaxHealth
		end
	end
end

local function enfeitarPersonagem(player)
	local char = player.Character
	if not char then
		return
	end
	local raiz = char:WaitForChild("HumanoidRootPart", 10)
	local cabeca = char:WaitForChild("Head", 10)
	if not raiz or not cabeca then
		return
	end
	-- Aura de brasas do Capitão Fundador
	if not raiz:FindFirstChild("AuraMarSemFim") then
		local aura = Instance.new("ParticleEmitter")
		aura.Name = "AuraMarSemFim"
		aura.Color = ColorSequence.new(Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 80, 40))
		aura.Size = NumberSequence.new(0.55)
		aura.Transparency = NumberSequence.new(0.35)
		aura.Lifetime = NumberRange.new(0.7, 1.3)
		aura.Rate = 16
		aura.Speed = NumberRange.new(2.5, 4.5)
		aura.SpreadAngle = Vector2.new(35, 35)
		aura.Parent = raiz
		local luz = Instance.new("PointLight")
		luz.Name = "LuzAura"
		luz.Color = Color3.fromRGB(255, 170, 90)
		luz.Brightness = 0.7
		luz.Range = 13
		luz.Parent = raiz
	end
	-- Título em cima da cabeça
	if not cabeca:FindFirstChild("TituloMarSemFim") then
		local placa = Instance.new("BillboardGui")
		placa.Name = "TituloMarSemFim"
		placa.Size = UDim2.new(0, 230, 0, 34)
		placa.StudsOffset = Vector3.new(0, 2.9, 0)
		placa.AlwaysOnTop = true
		placa.Parent = cabeca
		local rotulo = Instance.new("TextLabel")
		rotulo.Size = UDim2.new(1, 0, 1, 0)
		rotulo.BackgroundTransparency = 1
		rotulo.TextColor3 = Color3.fromRGB(255, 205, 92)
		rotulo.TextStrokeTransparency = 0.3
		rotulo.Font = Enum.Font.GothamBlack
		rotulo.TextScaled = true
		rotulo.Text = "👑 Capitão Fundador"
		rotulo.Parent = placa
	end
end

local lojaDados = nil
pcall(function()
	lojaDados = DataStoreService:GetDataStore("MarSemFimV3")
end)

local function salvarJogador(player)
	if not lojaDados then
		return
	end
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	local dados = {
		Level = stats.Level.Value,
		XP = stats.XP.Value,
		Ouro = stats.Ouro.Value,
		Recompensa = stats.Recompensa.Value,
		Classe = player:GetAttribute("Classe"),
		Raca = player:GetAttribute("Raca"),
		ArmaNivel = player:GetAttribute("ArmaNivel"),
		Loot = player:GetAttribute("Loot"),
		CorRoupa = player:GetAttribute("CorRoupa"),
		Acessorio = player:GetAttribute("Acessorio"),
	}
	pcall(function()
		lojaDados:SetAsync("jogador_" .. player.UserId, dados)
	end)
end

Players.PlayerAdded:Connect(function(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = player
	for _, nome in ipairs({ "Level", "XP", "Ouro", "Recompensa" }) do
		local valor = Instance.new("IntValue")
		valor.Name = nome
		valor.Value = nome == "Level" and 1 or 0
		valor.Parent = stats
	end
	local raca = sortearRaca()
	player:SetAttribute("Classe", "Espadachim")
	player:SetAttribute("Raca", raca.Nome)
	player:SetAttribute("RacaInfo", raca.Info)
	player:SetAttribute("Titulo", "Capitão Fundador")
	player:SetAttribute("ArmaNivel", 0)
	player:SetAttribute("Loot", 0)
	player:SetAttribute("Cacada", "sem caçada")
	player:SetAttribute("CacadaAlvo", "")
	player:SetAttribute("CacadaRestam", 0)
	player:SetAttribute("CorRoupa", "Vermelho")
	player:SetAttribute("Acessorio", "Chapéu")
	player:SetAttribute("Correndo", false)
	player:SetAttribute("UltimoAtaque", 0)
	player:SetAttribute("UltimaEsquiva", 0)
	-- Progresso salvo (se o DataStore estiver ligado; senão, ignora)
	if lojaDados then
		local ok, dados = pcall(function()
			return lojaDados:GetAsync("jogador_" .. player.UserId)
		end)
		if ok and type(dados) == "table" then
			stats.Level.Value = dados.Level or 1
			stats.XP.Value = dados.XP or 0
			stats.Ouro.Value = dados.Ouro or 0
			stats.Recompensa.Value = dados.Recompensa or 0
			if dados.Classe and CLASSES[dados.Classe] then
				player:SetAttribute("Classe", dados.Classe)
			end
			if dados.Raca then
				player:SetAttribute("Raca", dados.Raca)
				player:SetAttribute("RacaInfo", dadosRaca(player).Info)
			end
			player:SetAttribute("ArmaNivel", dados.ArmaNivel or 0)
			player:SetAttribute("Loot", dados.Loot or 0)
			player:SetAttribute("CorRoupa", dados.CorRoupa or "Vermelho")
			player:SetAttribute("Acessorio", dados.Acessorio or "Chapéu")
		end
	end
	local function aoNascer()
		task.wait(0.4)
		aplicarClasse(player, true)
		aplicarVisual(player)
		enfeitarPersonagem(player)
		darArma(player)
	end
	player.CharacterAdded:Connect(aoNascer)
	if player.Character then
		task.spawn(aoNascer)
	end
end)

Players.PlayerRemoving:Connect(salvarJogador)
game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		salvarJogador(player)
	end
end)

----------------------------------------------------------------------
-- COMBATE
----------------------------------------------------------------------
local function mobsPerto(posicao, alcance)
	local achados = {}
	for _, mob in ipairs(pastaMobs:GetChildren()) do
		local raiz = mob:FindFirstChild("HumanoidRootPart")
		local hum = mob:FindFirstChildOfClass("Humanoid")
		if raiz and hum and hum.Health > 0 then
			local dist = (raiz.Position - posicao).Magnitude
			if dist <= alcance then
				table.insert(achados, { Mob = mob, Hum = hum, Raiz = raiz, Dist = dist })
			end
		end
	end
	table.sort(achados, function(a, b) return a.Dist < b.Dist end)
	return achados
end

local function efeitoGolpe(origem, destino, cor)
	local feixe = Instance.new("Part")
	feixe.Size = Vector3.new(0.35, 0.35, (destino - origem).Magnitude)
	feixe.Color = cor
	feixe.Material = Enum.Material.Neon
	feixe.Anchored = true
	feixe.CanCollide = false
	feixe.CFrame = CFrame.lookAt((origem + destino) / 2, destino)
	feixe.Parent = Workspace
	task.delay(0.16, function()
		feixe:Destroy()
	end)
end

atacar = function(player)
	local char = player.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum or hum.Health <= 0 then
		return
	end
	local nomeClasse = player:GetAttribute("Classe") or "Espadachim"
	local dados = CLASSES[nomeClasse] or CLASSES.Espadachim
	local raca = dadosRaca(player)
	local agora = os.clock()
	if agora - (player:GetAttribute("UltimoAtaque") or 0) < dados.Recarga then
		return
	end
	player:SetAttribute("UltimoAtaque", agora)
	-- Médico de Bordo cura a tripulação perto
	if nomeClasse == "Medico" then
		hum.Health = math.min(hum.MaxHealth, hum.Health + 20)
		for _, outro in ipairs(Players:GetPlayers()) do
			if outro ~= player and outro.Character then
				local outraRaiz = outro.Character:FindFirstChild("HumanoidRootPart")
				local outroHum = outro.Character:FindFirstChildOfClass("Humanoid")
				if outraRaiz and outroHum and outroHum.Health > 0
					and (outraRaiz.Position - raiz.Position).Magnitude <= 28 then
					outroHum.Health = math.min(outroHum.MaxHealth, outroHum.Health + 20)
				end
			end
		end
		efeitoGolpe(raiz.Position + Vector3.new(0, 2, 0), raiz.Position + Vector3.new(0, 7, 0),
			Color3.fromRGB(90, 255, 150))
	end
	local alvos = mobsPerto(raiz.Position, dados.Alcance)
	if #alvos == 0 then
		return
	end
	local lista = alvos
	if nomeClasse ~= "Navegador" then
		lista = { alvos[1] }
	end
	local corEfeito = nomeClasse == "Navegador" and Color3.fromRGB(170, 120, 255)
		or nomeClasse == "Atirador" and Color3.fromRGB(255, 220, 130)
		or Color3.fromRGB(190, 225, 255)
	for _, alvo in ipairs(lista) do
		local dano = (dados.Dano + (player:GetAttribute("ArmaNivel") or 0) * 3) * raca.Dano
		if math.random() < raca.Critico then
			dano = dano * 1.8 -- CRÍTICO
		end
		alvo.Mob:SetAttribute("UltimoAtacante", player.UserId)
		efeitoGolpe(raiz.Position + Vector3.new(0, 2, 0), alvo.Raiz.Position, corEfeito)
		alvo.Hum:TakeDamage(math.floor(dano))
	end
end

evAtaque.OnServerEvent:Connect(atacar)

evEsquiva.OnServerEvent:Connect(function(player)
	local char = player.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if not raiz then
		return
	end
	local agora = os.clock()
	if agora - (player:GetAttribute("UltimaEsquiva") or 0) < 1.6 then
		return
	end
	player:SetAttribute("UltimaEsquiva", agora)
	raiz.AssemblyLinearVelocity = raiz.CFrame.LookVector * 58 + Vector3.new(0, 7, 0)
end)

evCorrer.OnServerEvent:Connect(function(player, correndo)
	player:SetAttribute("Correndo", correndo == true)
	aplicarClasse(player, false)
end)

evClasse.OnServerEvent:Connect(function(player, nomeClasse)
	if not CLASSES[nomeClasse] then
		return
	end
	player:SetAttribute("Classe", nomeClasse)
	aplicarClasse(player, true)
	darArma(player)
	aviso(player, "Classe: " .. (nomeClasse == "Medico" and "Médico de Bordo" or nomeClasse))
end)

evVisual.OnServerEvent:Connect(function(player, tipo, valor)
	if tipo == "Roupa" and CORES_ROUPA[valor] then
		player:SetAttribute("CorRoupa", valor)
	elseif tipo == "Acessorio" and (valor == "Chapéu" or valor == "Bandana"
		or valor == "Papagaio" or valor == "Nenhum") then
		player:SetAttribute("Acessorio", valor)
	else
		return
	end
	aplicarVisual(player)
end)

----------------------------------------------------------------------
-- DIA E NOITE (ciclo de 10 minutos, começa no pôr do sol)
----------------------------------------------------------------------
task.spawn(function()
	while true do
		Lighting.ClockTime = (Lighting.ClockTime + 0.02) % 24
		task.wait(0.5)
	end
end)

print("[MAR SEM FIM] Jogo inteiro ligado! Ilha, 10 ilhas, navio, tripulação, mobs e sistemas. 🏴‍☠️")
