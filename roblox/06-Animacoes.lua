--[[
	MAR SEM FIM — 06-Animacoes.lua (ModuleScript)
	================================================
	Pacote de animações PROCEDURAIS por código (TweenService + Motor6D).
	Não depende de asset de terceiro: funciona no Studio, no teste local
	e no jogo publicado, sem precisar publicar animação nenhuma.

	COMO USAR (pro Claude):
	1. No Studio: ReplicatedStorage > + > ModuleScript, renomeie para
	   "Animacoes" e cole TODO este arquivo.
	2. Em qualquer Script/LocalScript:
	   local Animacoes = require(game.ReplicatedStorage:WaitForChild("Animacoes"))
	   Animacoes.comboEspada(personagem, 1)   -- golpe 1 do combo
	   Animacoes.sacarKatana(personagem)
	   Animacoes.aplicarLocomocaoPirata(personagem)  -- andar/correr/pular/
	                                                 -- nadar/escada pirata
	3. Funciona em R6 e R15 (procura as juntas pelos dois nomes).
	   Se uma junta não existir, ela é ignorada sem dar erro.

	IMPORTANTE sobre IDs: as animações de locomoção abaixo são os pacotes
	OFICIAIS do catálogo Roblox (Pirate, Knight, Mage, Ninja, Rthro),
	documentados pela própria Roblox para substituir as padrão no script
	"Animate" do personagem. IDs de animações de TERCEIROS (outros
	criadores) só funcionam se forem do dono do jogo ou liberadas para
	uso — por isso combate/magia/cura aqui são procedurais, sem ID.

	Regra de ouro: cada pose é C0 original guardado * rotação. Nunca
	acumula erro; resetar() volta tudo ao normal.
]]

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Animacoes = {}

----------------------------------------------------------------------
-- IDs OFICIAIS de locomoção (catálogo Roblox, doc "Use animations")
----------------------------------------------------------------------
Animacoes.PACOTES = {
	-- Pacote PIRATA: o oficial do MAR SEM FIM 🏴‍☠️
	Pirata = {
		Run = 750783738, Walk = 750785693, Jump = 750782230,
		Idle1 = 750781874, Idle2 = 750782770, Fall = 750780242,
		Swim = 750784579, SwimIdle = 750785176, Climb = 750779899,
	},
	-- Cavaleiro: bom pro Espadachim se quiser andar mais "pesado"
	Cavaleiro = {
		Run = 657564596, Walk = 657552124, Jump = 658409194,
		Idle1 = 657595757, Idle2 = 657568135, Fall = 657600338,
		Swim = 657560551, SwimIdle = 657557095, Climb = 658360781,
	},
	-- Mago: bom pro Navegador
	Mago = {
		Run = 707861613, Walk = 707897309, Jump = 707853694,
		Idle1 = 707742142, Idle2 = 707855907, Fall = 707829716,
		Swim = 707876443, SwimIdle = 707894699, Climb = 707826056,
	},
	-- Ninja: bom pra esquiva/dash e katana
	Ninja = {
		Run = 656118852, Walk = 656121766, Jump = 656117878,
		Idle1 = 656117400, Idle2 = 656118341, Fall = 656115606,
		Swim = 656119721, SwimIdle = 656121397, Climb = 656114359,
	},
	-- Rthro: andar/correr realista e suave, grátis
	Rthro = {
		Run = 2510198475, Walk = 2510202577, Jump = 2510197830,
		Idle1 = 2510197257, Idle2 = 2510196951, Fall = 2510195892,
		Swim = 2510199791, SwimIdle = 2510201162, Climb = 2510192778,
	},
}

-- Aplica um pacote oficial no script Animate do personagem.
-- Depois disso andar/correr/pular/cair/nadar/subir escada/idle já
-- funcionam sozinhos (o Animate padrão cuida dos estados).
function Animacoes.aplicarPacote(personagem, nomePacote)
	local pacote = Animacoes.PACOTES[nomePacote] or Animacoes.PACOTES.Pirata
	local animate = personagem:WaitForChild("Animate", 5)
	if not animate then return false end
	local function por(caminho, id)
		local obj = animate
		for parte in string.gmatch(caminho, "[^%.]+") do
			obj = obj and obj:FindFirstChild(parte)
		end
		if obj and id then obj.AnimationId = "rbxassetid://" .. id end
	end
	por("run.RunAnim", pacote.Run)
	por("walk.WalkAnim", pacote.Walk)
	por("jump.JumpAnim", pacote.Jump)
	por("idle.Animation1", pacote.Idle1)
	por("idle.Animation2", pacote.Idle2)
	por("fall.FallAnim", pacote.Fall)
	por("swim.Swim", pacote.Swim)
	por("swimidle.SwimIdle", pacote.SwimIdle)
	por("climb.ClimbAnim", pacote.Climb)
	return true
end

function Animacoes.aplicarLocomocaoPirata(personagem)
	return Animacoes.aplicarPacote(personagem, "Pirata")
end

-- Toca uma animação oficial solta (ex.: NPC sem script Animate).
-- estado: "Walk" | "Run" | "Jump" | "Fall" | "Swim" | "SwimIdle" |
--         "Climb" | "Idle1" | "Idle2"
function Animacoes.locomocao(personagem, estado, nomePacote)
	local pacote = Animacoes.PACOTES[nomePacote or "Pirata"] or Animacoes.PACOTES.Pirata
	local id = pacote[estado]
	local hum = personagem:FindFirstChildOfClass("Humanoid")
	if not id or not hum then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = "rbxassetid://" .. id
	local track = animator:LoadAnimation(anim)
	track.Priority = Enum.AnimationPriority.Movement
	track.Looped = estado ~= "Jump"
	track:Play(0.15)
	return track
end

----------------------------------------------------------------------
-- Base procedural: juntas (R15 e R6), C0 guardado, tween de pose
----------------------------------------------------------------------
local ALIASES = {
	Cintura = { "Waist", "RootJoint" },
	Pescoco = { "Neck" },
	OmbroDir = { "RightShoulder", "Right Shoulder" },
	CotoveloDir = { "RightElbow" },
	PulsoDir = { "RightWrist" },
	OmbroEsq = { "LeftShoulder", "Left Shoulder" },
	CotoveloEsq = { "LeftElbow" },
	PulsoEsq = { "LeftWrist" },
	QuadrilDir = { "RightHip", "Right Hip" },
	JoelhoDir = { "RightKnee" },
	TornozeloDir = { "RightAnkle" },
	QuadrilEsq = { "LeftHip", "Left Hip" },
	JoelhoEsq = { "LeftKnee" },
	TornozeloEsq = { "LeftAnkle" },
	Raiz = { "Root" }, -- junta Root do R15 (HumanoidRootPart -> LowerTorso)
}

local estadoPorPersonagem = setmetatable({}, { __mode = "k" })

local function estado(personagem)
	local e = estadoPorPersonagem[personagem]
	if e then return e end
	e = { juntas = {}, c0 = {}, tweens = {}, loops = {} }
	for nome, opcoes in pairs(ALIASES) do
		for _, opcao in ipairs(opcoes) do
			local junta = personagem:FindFirstChild(opcao, true)
			if junta and junta:IsA("Motor6D") then
				e.juntas[nome] = junta
				e.c0[nome] = junta.C0
				break
			end
		end
	end
	estadoPorPersonagem[personagem] = e
	return e
end

local function rad(graus) return math.rad(graus) end
local function ang(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end

-- Tween de uma pose: poses = { OmbroDir = ang(...), Cintura = ang(...) }
-- Juntas não citadas voltam ao normal se voltar=true.
local function pose(personagem, poses, duracao, estilo, direcao, voltar)
	local e = estado(personagem)
	for _, tween in ipairs(e.tweens) do tween:Cancel() end
	e.tweens = {}
	local info = TweenInfo.new(duracao or 0.25, estilo or Enum.EasingStyle.Quad,
		direcao or Enum.EasingDirection.Out)
	local ultimo
	for nome, junta in pairs(e.juntas) do
		local desloc = poses[nome]
		if desloc or voltar then
			local alvo = e.c0[nome] * (desloc or CFrame.new())
			local tween = TweenService:Create(junta, info, { C0 = alvo })
			tween:Play()
			table.insert(e.tweens, tween)
			ultimo = tween
		end
	end
	return ultimo
end

local function esperar(tween)
	if tween then tween.Completed:Wait() end
end

-- Sequência de poses: { {poses, duracao, estilo}, ... }
local function sequencia(personagem, passos)
	for _, passo in ipairs(passos) do
		esperar(pose(personagem, passo[1], passo[2], passo[3], passo[4], true))
	end
end

function Animacoes.resetar(personagem, duracao)
	pose(personagem, {}, duracao or 0.25, Enum.EasingStyle.Quad,
		Enum.EasingDirection.Out, true)
end

function Animacoes.pararLoops(personagem)
	local e = estado(personagem)
	for nome, loop in pairs(e.loops) do
		loop.parar = true
		if loop.conexao then loop.conexao:Disconnect() end
		e.loops[nome] = nil
	end
	Animacoes.resetar(personagem, 0.2)
end

----------------------------------------------------------------------
-- IDLE PIRATA / NPC falando / acenando (loops suaves por código)
----------------------------------------------------------------------
local function loopSuave(personagem, nome, funcaoPose)
	local e = estado(personagem)
	if e.loops[nome] then return e.loops[nome] end
	local loop = { parar = false }
	e.loops[nome] = loop
	task.spawn(function()
		local inicio = os.clock()
		while not loop.parar and personagem.Parent do
			funcaoPose(os.clock() - inicio)
			task.wait(0.05)
		end
	end)
	return loop
end

-- Parado com balanço de pirata: respira, mexe os braços, olha pros lados.
-- (Some com o idle oficial ou usa sozinho em NPC.)
function Animacoes.idlePirata(personagem)
	return loopSuave(personagem, "idle", function(t)
		local balanco = math.sin(t * 1.6) * 4
		pose(personagem, {
			OmbroDir = ang(balanco, 0, -6),
			OmbroEsq = ang(-balanco, 0, 6),
			CotoveloDir = ang(-14 + balanco, 0, 0),
			CotoveloEsq = ang(-14 - balanco, 0, 0),
			Cintura = ang(0, math.sin(t * 0.5) * 5, math.sin(t * 0.8) * 2),
			Pescoco = ang(0, math.sin(t * 0.35) * 14, 0),
		}, 0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end)
end

-- NPC falando: cabeça balança e gesticula com uma mão.
function Animacoes.npcFalar(personagem, duracao)
	local loop = loopSuave(personagem, "falar", function(t)
		pose(personagem, {
			Pescoco = ang(math.sin(t * 6) * 5, math.sin(t * 2.2) * 8, 0),
			OmbroDir = ang(-35 + math.sin(t * 4.5) * 16, 0, -10),
			CotoveloDir = ang(-40 + math.sin(t * 5.2) * 22, 0, 0),
			OmbroEsq = ang(math.sin(t * 1.6) * 4, 0, 6),
			Cintura = ang(3, math.sin(t * 1.1) * 4, 0),
		}, 0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end)
	if duracao then
		task.delay(duracao, function()
			local e = estado(personagem)
			if e.loops.falar == loop then Animacoes.pararLoops(personagem) end
		end)
	end
	return loop
end

function Animacoes.npcAcenar(personagem)
	sequencia(personagem, {
		{ { OmbroDir = ang(0, 0, -155), CotoveloDir = ang(0, 0, -12) }, 0.25 },
		{ { OmbroDir = ang(0, 0, -155), CotoveloDir = ang(0, 0, 28) }, 0.16 },
		{ { OmbroDir = ang(0, 0, -155), CotoveloDir = ang(0, 0, -28) }, 0.16 },
		{ { OmbroDir = ang(0, 0, -155), CotoveloDir = ang(0, 0, 28) }, 0.16 },
		{ {}, 0.3 },
	})
end

-- NPC andando: usa a locomoção oficial (Walk) — o Humanoid:MoveTo
-- cuida do caminho; aqui só garante a animação tocando.
function Animacoes.npcAndar(personagem)
	return Animacoes.locomocao(personagem, "Walk", "Pirata")
end

----------------------------------------------------------------------
-- ESQUIVA / DASH: rolamento pra frente (o deslocamento é do servidor)
----------------------------------------------------------------------
function Animacoes.esquiva(personagem)
	sequencia(personagem, {
		{ { Cintura = ang(55, 0, 0), OmbroDir = ang(-70, 0, -20),
			OmbroEsq = ang(-70, 0, 20), CotoveloDir = ang(-80, 0, 0),
			CotoveloEsq = ang(-80, 0, 0), QuadrilDir = ang(-70, 0, 0),
			QuadrilEsq = ang(-70, 0, 0), JoelhoDir = ang(90, 0, 0),
			JoelhoEsq = ang(90, 0, 0), Pescoco = ang(35, 0, 0) }, 0.14,
			Enum.EasingStyle.Quad, Enum.EasingDirection.In },
		{ { Cintura = ang(-25, 0, 0), OmbroDir = ang(35, 0, -35),
			OmbroEsq = ang(35, 0, 35), QuadrilDir = ang(25, 0, 0),
			QuadrilEsq = ang(-35, 0, 0), JoelhoEsq = ang(55, 0, 0) }, 0.2 },
		{ {}, 0.22 },
	})
end

----------------------------------------------------------------------
-- ESPADACHIM: sacar katana (iaido), guardar, combo de 4 golpes
-- Katana na cintura esquerda, fio pra CIMA (regra do Ryan).
----------------------------------------------------------------------
function Animacoes.sacarKatana(personagem)
	sequencia(personagem, {
		-- agacha, mão direita vai na bainha, esquerda segura a saya
		{ { Cintura = ang(14, -22, 0), OmbroDir = ang(28, 0, 32),
			CotoveloDir = ang(-55, 0, 0), OmbroEsq = ang(22, 0, -38),
			CotoveloEsq = ang(-70, 0, 0), QuadrilDir = ang(-24, 0, 0),
			QuadrilEsq = ang(14, 0, 0), JoelhoDir = ang(34, 0, 0),
			Pescoco = ang(0, 18, 0) }, 0.22 },
		-- saque rápido: corte em arco subindo, já na orientação certa
		{ { Cintura = ang(-6, 38, 0), OmbroDir = ang(-125, 0, -48),
			CotoveloDir = ang(-12, 0, 0), OmbroEsq = ang(18, 0, -30),
			CotoveloEsq = ang(-60, 0, 0), QuadrilDir = ang(16, 0, 0),
			QuadrilEsq = ang(-26, 0, 0), JoelhoEsq = ang(30, 0, 0),
			Pescoco = ang(-6, -20, 0) }, 0.13,
			Enum.EasingStyle.Quad, Enum.EasingDirection.Out },
		-- guarda baixa de iaido, katana apontada pra frente
		{ { Cintura = ang(8, 16, 0), OmbroDir = ang(-62, 0, -14),
			CotoveloDir = ang(-24, 0, 0), OmbroEsq = ang(-38, 0, 18),
			CotoveloEsq = ang(-52, 0, 0), QuadrilDir = ang(-14, 0, 0),
			QuadrilEsq = ang(10, 0, 0), JoelhoDir = ang(20, 0, 0) }, 0.28 },
	})
end

function Animacoes.guardarKatana(personagem)
	sequencia(personagem, {
		{ { Cintura = ang(10, -18, 0), OmbroDir = ang(24, 0, 30),
			CotoveloDir = ang(-48, 0, 0), OmbroEsq = ang(20, 0, -36),
			CotoveloEsq = ang(-66, 0, 0), Pescoco = ang(6, 14, 0) }, 0.35,
			Enum.EasingStyle.Sine, Enum.EasingDirection.InOut },
		{ {}, 0.3 },
	})
end

-- Um golpe do combo (1 a 4). Chamar a cada clique, na ordem.
function Animacoes.comboEspada(personagem, golpe)
	golpe = ((golpe or 1) - 1) % 4 + 1
	if golpe == 1 then -- corte horizontal da direita pra esquerda
		sequencia(personagem, {
			{ { Cintura = ang(0, -42, 0), OmbroDir = ang(-78, 0, -72),
				CotoveloDir = ang(-18, 0, 0), OmbroEsq = ang(24, 0, 30),
				QuadrilDir = ang(-12, 0, 0) }, 0.11 },
			{ { Cintura = ang(4, 46, 0), OmbroDir = ang(-82, 0, 58),
				CotoveloDir = ang(-8, 0, 0), OmbroEsq = ang(-30, 0, -24),
				QuadrilEsq = ang(-16, 0, 0), JoelhoEsq = ang(22, 0, 0) }, 0.12 },
			{ {}, 0.2 },
		})
	elseif golpe == 2 then -- corte de volta, esquerda pra direita
		sequencia(personagem, {
			{ { Cintura = ang(0, 42, 0), OmbroDir = ang(-80, 0, 62),
				CotoveloDir = ang(-20, 0, 0) }, 0.1 },
			{ { Cintura = ang(4, -48, 0), OmbroDir = ang(-84, 0, -66),
				CotoveloDir = ang(-6, 0, 0), OmbroEsq = ang(28, 0, 34),
				QuadrilDir = ang(-18, 0, 0), JoelhoDir = ang(24, 0, 0) }, 0.12 },
			{ {}, 0.2 },
		})
	elseif golpe == 3 then -- corte vertical de cima pra baixo, duas mãos
		sequencia(personagem, {
			{ { Cintura = ang(-16, 0, 0), OmbroDir = ang(-168, 0, -12),
				CotoveloDir = ang(-38, 0, 0), OmbroEsq = ang(-158, 0, 14),
				CotoveloEsq = ang(-44, 0, 0), Pescoco = ang(-14, 0, 0) }, 0.16 },
			{ { Cintura = ang(34, 0, 0), OmbroDir = ang(-38, 0, -8),
				CotoveloDir = ang(-10, 0, 0), OmbroEsq = ang(-34, 0, 10),
				CotoveloEsq = ang(-16, 0, 0), QuadrilDir = ang(-26, 0, 0),
				JoelhoDir = ang(36, 0, 0), Pescoco = ang(16, 0, 0) }, 0.12 },
			{ {}, 0.24 },
		})
	else -- golpe 4: giro completo com corte em arco
		sequencia(personagem, {
			{ { Cintura = ang(6, -70, 0), OmbroDir = ang(-92, 0, -80),
				CotoveloDir = ang(-14, 0, 0), OmbroEsq = ang(30, 0, 40) }, 0.14 },
			{ { Cintura = ang(6, 150, 0), OmbroDir = ang(-96, 0, 40),
				CotoveloDir = ang(-8, 0, 0), OmbroEsq = ang(-40, 0, -50),
				QuadrilDir = ang(-20, 0, 0), JoelhoDir = ang(28, 0, 0) }, 0.2,
				Enum.EasingStyle.Quad, Enum.EasingDirection.InOut },
			{ {}, 0.3 },
		})
	end
end

function Animacoes.comboCompleto(personagem)
	for golpe = 1, 4 do Animacoes.comboEspada(personagem, golpe) end
end

----------------------------------------------------------------------
-- ATIRADOR: mirar (segura), atirar, tiro carregado
----------------------------------------------------------------------
-- Pose de mira: arco na mão esquerda esticada, direita puxa até a bochecha.
-- Chamar ao começar a mirar; resetar() ao soltar/cancelar.
function Animacoes.arcoMirar(personagem)
	pose(personagem, {
		Cintura = ang(0, 34, 0), Pescoco = ang(0, -30, 0),
		OmbroEsq = ang(-88, 0, 6), CotoveloEsq = ang(-4, 0, 0),
		OmbroDir = ang(-72, 0, -52), CotoveloDir = ang(-128, 0, 0),
		QuadrilDir = ang(12, 0, 0), QuadrilEsq = ang(-16, 0, 0),
		JoelhoEsq = ang(16, 0, 0),
	}, 0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, true)
end

function Animacoes.arcoAtirar(personagem)
	sequencia(personagem, {
		{ { Cintura = ang(0, 34, 0), Pescoco = ang(0, -30, 0),
			OmbroEsq = ang(-88, 0, 6), OmbroDir = ang(-40, 0, -96),
			CotoveloDir = ang(-18, 0, 0) }, 0.09 }, -- soltou a corda
		{ {}, 0.3 },
	})
end

-- Tiro carregado: mira tremendo de força, depois solta.
function Animacoes.arcoCarregado(personagem, tempoCarga)
	Animacoes.arcoMirar(personagem)
	local fim = os.clock() + (tempoCarga or 0.9)
	while os.clock() < fim do
		local treme = math.random(-3, 3)
		pose(personagem, {
			Cintura = ang(treme, 34 + treme, 0), Pescoco = ang(0, -30, 0),
			OmbroEsq = ang(-88 + treme, 0, 6), CotoveloEsq = ang(-4, 0, 0),
			OmbroDir = ang(-72, 0, -56), CotoveloDir = ang(-136, 0, 0),
			QuadrilDir = ang(14, 0, 0), QuadrilEsq = ang(-18, 0, 0),
			JoelhoEsq = ang(20, 0, 0),
		}, 0.06)
		task.wait(0.06)
	end
	Animacoes.arcoAtirar(personagem)
end

----------------------------------------------------------------------
-- NAVEGADOR (mago): conjurar raio, vento, teleporte
----------------------------------------------------------------------
function Animacoes.magiaRaio(personagem)
	sequencia(personagem, {
		{ { Cintura = ang(-10, -20, 0), OmbroDir = ang(-160, 0, -24),
			CotoveloDir = ang(-30, 0, 0), OmbroEsq = ang(26, 0, 36),
			CotoveloEsq = ang(-50, 0, 0), Pescoco = ang(-18, 0, 0) }, 0.3 },
		{ { Cintura = ang(26, 24, 0), OmbroDir = ang(-52, 0, -18),
			CotoveloDir = ang(-6, 0, 0), OmbroEsq = ang(-70, 0, 30),
			CotoveloEsq = ang(-70, 0, 0), QuadrilDir = ang(-22, 0, 0),
			JoelhoDir = ang(30, 0, 0), Pescoco = ang(12, 0, 0) }, 0.13 },
		{ {}, 0.35 },
	})
end

function Animacoes.magiaVento(personagem)
	sequencia(personagem, {
		{ { Cintura = ang(0, -55, 0), OmbroDir = ang(-84, 0, -78),
			OmbroEsq = ang(-84, 0, 78), CotoveloDir = ang(-16, 0, 0),
			CotoveloEsq = ang(-16, 0, 0) }, 0.26 },
		{ { Cintura = ang(8, 70, 0), OmbroDir = ang(-88, 0, 52),
			OmbroEsq = ang(-60, 0, -64), CotoveloDir = ang(-30, 0, 0),
			CotoveloEsq = ang(-30, 0, 0), QuadrilDir = ang(-16, 0, 0),
			JoelhoDir = ang(22, 0, 0) }, 0.2,
			Enum.EasingStyle.Quad, Enum.EasingDirection.InOut },
		{ {}, 0.3 },
	})
end

-- Teleporte: encolhe girando (some) — chamar, mover o personagem,
-- depois magiaTeleporteChegar.
function Animacoes.magiaTeleporteSair(personagem)
	sequencia(personagem, {
		{ { Cintura = ang(30, 120, 0), OmbroDir = ang(-50, 0, -60),
			OmbroEsq = ang(-50, 0, 60), CotoveloDir = ang(-110, 0, 0),
			CotoveloEsq = ang(-110, 0, 0), QuadrilDir = ang(-60, 0, 0),
			QuadrilEsq = ang(-60, 0, 0), JoelhoDir = ang(100, 0, 0),
			JoelhoEsq = ang(100, 0, 0), Pescoco = ang(30, 0, 0) }, 0.28,
			Enum.EasingStyle.Quad, Enum.EasingDirection.In },
	})
end

function Animacoes.magiaTeleporteChegar(personagem)
	sequencia(personagem, {
		{ { Cintura = ang(-8, 0, 0), OmbroDir = ang(-130, 0, -70),
			OmbroEsq = ang(-130, 0, 70), QuadrilDir = ang(18, 0, 0),
			QuadrilEsq = ang(-18, 0, 0), Pescoco = ang(-12, 0, 0) }, 0.16 },
		{ {}, 0.3 },
	})
end

-- Conjurar genérico (névoa, escudo, buff): mãos juntas na frente.
function Animacoes.conjurar(personagem, duracao)
	local loop = loopSuave(personagem, "conjurar", function(t)
		local pulso = math.sin(t * 5) * 7
		pose(personagem, {
			Cintura = ang(8, math.sin(t * 1.4) * 8, 0),
			OmbroDir = ang(-64 + pulso, 0, -26), CotoveloDir = ang(-58, 0, 0),
			OmbroEsq = ang(-64 - pulso, 0, 26), CotoveloEsq = ang(-58, 0, 0),
			Pescoco = ang(10, 0, 0),
		}, 0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end)
	if duracao then
		task.delay(duracao, function()
			local e = estado(personagem)
			if e.loops.conjurar == loop then Animacoes.pararLoops(personagem) end
		end)
	end
	return loop
end

----------------------------------------------------------------------
-- MÉDICO DE BORDO: curar, jogar frasco, reviver
----------------------------------------------------------------------
function Animacoes.medicoCurar(personagem, duracao)
	local loop = loopSuave(personagem, "curar", function(t)
		local onda = math.sin(t * 3.2) * 10
		pose(personagem, {
			Cintura = ang(10, 0, math.sin(t * 1.6) * 4),
			OmbroDir = ang(-78 + onda, 0, -22), CotoveloDir = ang(-26, 0, 0),
			OmbroEsq = ang(-78 - onda, 0, 22), CotoveloEsq = ang(-26, 0, 0),
			Pescoco = ang(14, 0, 0),
			QuadrilDir = ang(-10, 0, 0), JoelhoDir = ang(14, 0, 0),
		}, 0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end)
	if duracao then
		task.delay(duracao, function()
			local e = estado(personagem)
			if e.loops.curar == loop then Animacoes.pararLoops(personagem) end
		end)
	end
	return loop
end

function Animacoes.medicoFrasco(personagem)
	sequencia(personagem, {
		{ { Cintura = ang(-8, -30, 0), OmbroDir = ang(-150, 0, -30),
			CotoveloDir = ang(-72, 0, 0), OmbroEsq = ang(20, 0, 28),
			Pescoco = ang(-10, 16, 0) }, 0.22 },
		{ { Cintura = ang(20, 30, 0), OmbroDir = ang(-58, 0, -16),
			CotoveloDir = ang(-8, 0, 0), OmbroEsq = ang(-36, 0, 30),
			QuadrilDir = ang(-24, 0, 0), JoelhoDir = ang(32, 0, 0),
			Pescoco = ang(8, -14, 0) }, 0.13 },
		{ {}, 0.3 },
	})
end

-- Reviver: ajoelha do lado do aliado e levanta as mãos sobre ele.
function Animacoes.medicoReviver(personagem, duracao)
	local loop = loopSuave(personagem, "reviver", function(t)
		local pulso = math.sin(t * 2.6) * 8
		pose(personagem, {
			Cintura = ang(24, 0, 0), Pescoco = ang(20, 0, 0),
			OmbroDir = ang(-66 + pulso, 0, -18), CotoveloDir = ang(-20, 0, 0),
			OmbroEsq = ang(-66 - pulso, 0, 18), CotoveloEsq = ang(-20, 0, 0),
			QuadrilDir = ang(-86, 0, 0), JoelhoDir = ang(104, 0, 0),
			QuadrilEsq = ang(28, 0, 0), JoelhoEsq = ang(96, 0, 0),
		}, 0.14, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end)
	if duracao then
		task.delay(duracao, function()
			local e = estado(personagem)
			if e.loops.reviver == loop then Animacoes.pararLoops(personagem) end
		end)
	end
	return loop
end

----------------------------------------------------------------------
-- DANO, MORTE, COMEMORAR, LEVEL UP
----------------------------------------------------------------------
function Animacoes.dano(personagem)
	sequencia(personagem, {
		{ { Cintura = ang(-20, -16, 8), Pescoco = ang(-22, 0, 10),
			OmbroDir = ang(38, 0, -44), OmbroEsq = ang(38, 0, 44),
			CotoveloDir = ang(-36, 0, 0), CotoveloEsq = ang(-36, 0, 0),
			QuadrilDir = ang(14, 0, 0) }, 0.09 },
		{ {}, 0.26, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut },
	})
end

-- Morte: cai de costas e fica (resetar() no respawn).
function Animacoes.morte(personagem)
	Animacoes.pararLoops(personagem)
	pose(personagem, {
		Cintura = ang(-86, 0, 0), Pescoco = ang(-30, 18, 0),
		OmbroDir = ang(24, 0, -96), OmbroEsq = ang(-18, 0, 108),
		CotoveloDir = ang(-24, 0, 0), CotoveloEsq = ang(-40, 0, 0),
		QuadrilDir = ang(-8, 0, -10), QuadrilEsq = ang(6, 0, 12),
		JoelhoDir = ang(18, 0, 0), JoelhoEsq = ang(8, 0, 0),
	}, 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In, true)
end

function Animacoes.comemorar(personagem)
	for _ = 1, 3 do
		sequencia(personagem, {
			{ { Cintura = ang(-8, 0, 0), OmbroDir = ang(-172, 0, -26),
				OmbroEsq = ang(-172, 0, 26), CotoveloDir = ang(-16, 0, 0),
				CotoveloEsq = ang(-16, 0, 0), QuadrilDir = ang(-24, 0, 0),
				QuadrilEsq = ang(20, 0, 0), JoelhoDir = ang(30, 0, 0),
				Pescoco = ang(-16, 0, 0) }, 0.2 },
			{ { Cintura = ang(10, 0, 0), OmbroDir = ang(-40, 0, -60),
				OmbroEsq = ang(-40, 0, 60), QuadrilDir = ang(16, 0, 0),
				QuadrilEsq = ang(-20, 0, 0), JoelhoEsq = ang(28, 0, 0) }, 0.2 },
		})
	end
	Animacoes.resetar(personagem, 0.3)
end

-- LEVEL UP: pula de braços abertos girando (o pulo é do Humanoid).
function Animacoes.levelUp(personagem)
	local hum = personagem:FindFirstChildOfClass("Humanoid")
	if hum then hum.Jump = true end
	sequencia(personagem, {
		{ { Cintura = ang(-12, 90, 0), OmbroDir = ang(-168, 0, -64),
			OmbroEsq = ang(-168, 0, 64), QuadrilDir = ang(-34, 0, -14),
			QuadrilEsq = ang(26, 0, 14), JoelhoDir = ang(44, 0, 0),
			Pescoco = ang(-20, 0, 0) }, 0.32,
			Enum.EasingStyle.Quad, Enum.EasingDirection.Out },
		{ { Cintura = ang(6, 180, 0), OmbroDir = ang(-120, 0, -80),
			OmbroEsq = ang(-120, 0, 80), QuadrilDir = ang(20, 0, 0),
			QuadrilEsq = ang(-28, 0, 0), JoelhoEsq = ang(38, 0, 0) }, 0.32 },
		{ {}, 0.35 },
	})
end

----------------------------------------------------------------------
-- MOBS: caranguejo e esqueleto
-- Os mobs do jogo são modelos simples (corpo + detalhes soldados,
-- Humanoid pra andar). Aqui animamos o corpo inteiro por balanço e,
-- se houver juntas/braços, mexemos neles também.
----------------------------------------------------------------------
local loopsMob = setmetatable({}, { __mode = "k" })

local function pararMob(modelo)
	local loop = loopsMob[modelo]
	if loop then
		loop.parar = true
		loopsMob[modelo] = nil
	end
end
Animacoes.pararMob = pararMob

-- Caranguejo: anda de lado balançando, garras abrem/fecham, olhos mexem.
-- acao: "andar" | "atacar" | "dano" | "morte"
function Animacoes.mobCaranguejo(modelo, acao)
	local raiz = modelo:FindFirstChild("HumanoidRootPart") or modelo.PrimaryPart
	if not raiz then return end
	if acao == "dano" then
		local hum = modelo:FindFirstChildOfClass("Humanoid")
		if hum then
			local base = hum.HipHeight
			TweenService:Create(hum, TweenInfo.new(0.08), { HipHeight = base + 0.7 }):Play()
			task.delay(0.1, function()
				TweenService:Create(hum, TweenInfo.new(0.18), { HipHeight = base }):Play()
			end)
		end
		return
	end
	if acao == "morte" then
		pararMob(modelo)
		-- vira de barriga pra cima e encolhe
		local alvo = raiz.CFrame * CFrame.Angles(math.pi, 0, 0)
		TweenService:Create(raiz, TweenInfo.new(0.5, Enum.EasingStyle.Bounce,
			Enum.EasingDirection.Out), { CFrame = alvo }):Play()
		return
	end
	pararMob(modelo)
	local loop = { parar = false }
	loopsMob[modelo] = loop
	local hum = modelo:FindFirstChildOfClass("Humanoid")
	local hipBase = hum and hum.HipHeight or 0
	local garras = {}
	for _, filho in ipairs(modelo:GetDescendants()) do
		if filho:IsA("BasePart") and string.find(string.lower(filho.Name), "garra") then
			table.insert(garras, filho)
		end
	end
	task.spawn(function()
		local inicio = os.clock()
		while not loop.parar and modelo.Parent do
			local t = os.clock() - inicio
			local velocidade = acao == "atacar" and 14 or 8
			if hum then
				hum.HipHeight = hipBase + math.abs(math.sin(t * velocidade)) * 0.35
			end
			-- garras: abre e fecha (escala leve) — snap no ataque
			local abertura = acao == "atacar"
				and (1 + math.abs(math.sin(t * 10)) * 0.35)
				or (1 + math.sin(t * 3) * 0.08)
			for _, garra in ipairs(garras) do
				local original = garra:GetAttribute("TamanhoOriginal")
				if not original then
					original = garra.Size
					garra:SetAttribute("TamanhoOriginal", original)
				end
				garra.Size = Vector3.new(original.X * abertura, original.Y, original.Z)
			end
			task.wait(0.05)
		end
		if hum then hum.HipHeight = hipBase end
	end)
	return loop
end

-- Esqueleto: se for rig com juntas, usa pose de morto-vivo; senão balança.
-- acao: "andar" | "atacar" | "dano" | "morte"
function Animacoes.mobEsqueleto(modelo, acao)
	local temJuntas = modelo:FindFirstChild("RightShoulder", true)
		or modelo:FindFirstChild("Right Shoulder", true)
	if temJuntas then
		if acao == "atacar" then
			sequencia(modelo, {
				{ { Cintura = ang(-12, -34, 0), OmbroDir = ang(-150, 0, -40),
					CotoveloDir = ang(-40, 0, 0), OmbroEsq = ang(30, 0, 50),
					Pescoco = ang(18, 24, 14) }, 0.28 },
				{ { Cintura = ang(30, 30, 0), OmbroDir = ang(-44, 0, -20),
					CotoveloDir = ang(-8, 0, 0), OmbroEsq = ang(-50, 0, 60),
					QuadrilDir = ang(-26, 0, 0), JoelhoDir = ang(34, 0, 0),
					Pescoco = ang(24, -18, -10) }, 0.14 },
				{ {}, 0.4 },
			})
		elseif acao == "dano" then
			Animacoes.dano(modelo)
		elseif acao == "morte" then
			Animacoes.morte(modelo) -- desmonta caindo de costas
		else -- andar de zumbi: braços pra frente, cabeça torta
			loopSuave(modelo, "zumbi", function(t)
				pose(modelo, {
					Cintura = ang(14, math.sin(t * 2.4) * 9, math.sin(t * 2.4) * 6),
					Pescoco = ang(16, 0, 18),
					OmbroDir = ang(-82 + math.sin(t * 2.4) * 12, 0, -14),
					OmbroEsq = ang(-82 - math.sin(t * 2.4) * 12, 0, 14),
					CotoveloDir = ang(-18, 0, 0), CotoveloEsq = ang(-26, 0, 0),
				}, 0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			end)
		end
		return
	end
	-- Modelo simples sem juntas: balanço de corpo inteiro
	local hum = modelo:FindFirstChildOfClass("Humanoid")
	if acao == "dano" or acao == "morte" then
		Animacoes.mobCaranguejo(modelo, acao)
		return
	end
	pararMob(modelo)
	local loop = { parar = false }
	loopsMob[modelo] = loop
	local hipBase = hum and hum.HipHeight or 0
	task.spawn(function()
		local inicio = os.clock()
		while not loop.parar and modelo.Parent do
			local t = os.clock() - inicio
			if hum then
				hum.HipHeight = hipBase + math.abs(math.sin(t * 6)) * 0.45
			end
			task.wait(0.05)
		end
		if hum then hum.HipHeight = hipBase end
	end)
	return loop
end

----------------------------------------------------------------------
-- Ligação pronta com o jogo: chama no CharacterAdded de cada jogador
-- e nos NPCs da tripulação.
----------------------------------------------------------------------
function Animacoes.prepararPersonagem(personagem, nomePacote)
	Animacoes.aplicarPacote(personagem, nomePacote or "Pirata")
	estado(personagem) -- guarda os C0 originais já no nascimento
end

return Animacoes
