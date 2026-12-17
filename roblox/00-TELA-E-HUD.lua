--[[
	MAR SEM FIM — TELA INICIAL E HUD (parte 2 de 2: CLIENTE)
	=========================================================
	COMO USAR:
	StarterPlayer > StarterPlayerScripts > + > LocalScript.
	Apague o texto que vem dentro e cole TODO este arquivo.
	(Precisa do Script servidor 00-JOGO-INTEIRO.lua no
	ServerScriptService — é ele que cria os eventos e o mundo.)
]]

	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local UserInputService = game:GetService("UserInputService")

	local player = Players.LocalPlayer
	local eventos = ReplicatedStorage:WaitForChild("MarSemFimEventos", 30)
	if not eventos then
		return
	end
	local evClasse = eventos:WaitForChild("EscolherClasse")
	local evAtaque = eventos:WaitForChild("Ataque")
	local evEsquiva = eventos:WaitForChild("Esquiva")
	local evCorrer = eventos:WaitForChild("Correr")
	local evVisual = eventos:WaitForChild("AplicarVisual")

	local gui = Instance.new("ScreenGui")
	gui.Name = "MarSemFimGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 10
	gui.Parent = player:WaitForChild("PlayerGui")

	local DOURADO = Color3.fromRGB(255, 205, 92)
	local BRANCO = Color3.fromRGB(255, 248, 235)

	local function canto(obj, raio)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, raio or 14)
		c.Parent = obj
		return c
	end

	local function rotulo(pai, texto, pos, tam, cor, fonte)
		local l = Instance.new("TextLabel")
		l.Text = texto
		l.Position = pos
		l.Size = tam
		l.BackgroundTransparency = 1
		l.TextColor3 = cor or BRANCO
		l.Font = fonte or Enum.Font.GothamBold
		l.TextScaled = true
		l.Parent = pai
		return l
	end

	local function botao(pai, texto, pos, tam, cor)
		local b = Instance.new("TextButton")
		b.Text = texto
		b.Position = pos
		b.Size = tam
		b.BackgroundColor3 = cor
		b.TextColor3 = BRANCO
		b.Font = Enum.Font.GothamBlack
		b.TextScaled = true
		b.AutoButtonColor = true
		b.Parent = pai
		canto(b, 16)
		local borda = Instance.new("UIStroke")
		borda.Color = DOURADO
		borda.Thickness = 2
		borda.Parent = b
		return b
	end

	-- CAPA / TELA INICIAL ------------------------------------------------
	local capa = Instance.new("Frame")
	capa.Name = "Capa"
	capa.Size = UDim2.new(1, 0, 1, 0)
	capa.BackgroundColor3 = Color3.fromRGB(10, 26, 48)
	capa.BorderSizePixel = 0
	capa.Parent = gui

	local gradiente = Instance.new("UIGradient")
	gradiente.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 138, 76)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(122, 52, 92)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 24, 52)),
	})
	gradiente.Rotation = 90
	gradiente.Parent = capa

	-- Sol e mar desenhados com formas simples
	local sol = Instance.new("Frame")
	sol.Size = UDim2.new(0, 170, 0, 170)
	sol.Position = UDim2.new(0.5, -85, 0.16, 0)
	sol.BackgroundColor3 = Color3.fromRGB(255, 196, 86)
	sol.BorderSizePixel = 0
	sol.Parent = capa
	canto(sol, 200)

	local mar = Instance.new("Frame")
	mar.Size = UDim2.new(1, 0, 0.24, 0)
	mar.Position = UDim2.new(0, 0, 0.76, 0)
	mar.BackgroundColor3 = Color3.fromRGB(16, 92, 128)
	mar.BackgroundTransparency = 0.15
	mar.BorderSizePixel = 0
	mar.Parent = capa

	rotulo(capa, "⚓", UDim2.new(0.5, -60, 0.03, 0), UDim2.new(0, 120, 0, 70), DOURADO)
	rotulo(capa, "MAR SEM FIM", UDim2.new(0.08, 0, 0.13, 0), UDim2.new(0.84, 0, 0, 92), BRANCO, Enum.Font.GothamBlack)
	rotulo(capa, "🏴‍☠️ A aventura pirata começa no porto 🏴‍☠️",
		UDim2.new(0.15, 0, 0.27, 0), UDim2.new(0.7, 0, 0, 36), DOURADO)

	local btnJogar = botao(capa, "▶  JOGAR", UDim2.new(0.5, -170, 0.42, 0),
		UDim2.new(0, 340, 0, 72), Color3.fromRGB(196, 52, 44))
	local btnCriar = botao(capa, "🎨  CRIAR PERSONAGEM", UDim2.new(0.5, -170, 0.42, 88),
		UDim2.new(0, 340, 0, 60), Color3.fromRGB(28, 96, 140))
	local btnConfig = botao(capa, "⚙️  CONFIGURAÇÕES", UDim2.new(0.5, -170, 0.42, 162),
		UDim2.new(0, 340, 0, 60), Color3.fromRGB(52, 62, 84))
	rotulo(capa, "F atacar  •  Q esquiva  •  Shift correr  •  E interagir",
		UDim2.new(0.15, 0, 0.93, 0), UDim2.new(0.7, 0, 0, 30), BRANCO)
	rotulo(capa, "v3.0 — jogo inteiro", UDim2.new(0.78, 0, 0.93, 0), UDim2.new(0.2, 0, 0, 30), DOURADO)

	-- PAINÉIS -------------------------------------------------------------
	local function painel(nome, titulo)
		local p = Instance.new("Frame")
		p.Name = nome
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Size = UDim2.new(0.94, 0, 0, 560)
		p.Position = UDim2.new(0.5, 0, 0.5, 0)
		local limite = Instance.new("UISizeConstraint")
		limite.MaxSize = Vector2.new(460, 560)
		limite.Parent = p
		p.BackgroundColor3 = Color3.fromRGB(14, 26, 44)
		p.BackgroundTransparency = 0.05
		p.Visible = false
		p.Parent = gui
		canto(p, 20)
		local borda = Instance.new("UIStroke")
		borda.Color = DOURADO
		borda.Thickness = 3
		borda.Parent = p
		rotulo(p, titulo, UDim2.new(0.05, 0, 0, 14), UDim2.new(0.9, 0, 0, 52), DOURADO, Enum.Font.GothamBlack)
		local voltar = botao(p, "← VOLTAR", UDim2.new(0.5, -110, 1, -70),
			UDim2.new(0, 220, 0, 52), Color3.fromRGB(52, 62, 84))
		voltar.MouseButton1Click:Connect(function()
			p.Visible = false
			capa.Visible = true
		end)
		return p
	end

	local painelCriar = painel("CriarPersonagem", "🎨 TEU CAPITÃO")
	rotulo(painelCriar, "Escolhe a classe:", UDim2.new(0.07, 0, 0, 72), UDim2.new(0.86, 0, 0, 32), BRANCO)
	local classes = {
		{ Nome = "Espadachim", Texto = "⚔️ Espadachim — katana", Cor = Color3.fromRGB(180, 40, 40) },
		{ Nome = "Atirador", Texto = "🏹 Atirador — arco e flecha", Cor = Color3.fromRGB(40, 140, 70) },
		{ Nome = "Navegador", Texto = "🪄 Navegador — mago pirata", Cor = Color3.fromRGB(90, 60, 180) },
		{ Nome = "Medico", Texto = "💚 Médico de Bordo — cura", Cor = Color3.fromRGB(30, 150, 150) },
	}
	for i, classe in ipairs(classes) do
		local b = botao(painelCriar, classe.Texto, UDim2.new(0.07, 0, 0, 108 + (i - 1) * 58),
			UDim2.new(0.86, 0, 0, 50), classe.Cor)
		b.MouseButton1Click:Connect(function()
			evClasse:FireServer(classe.Nome)
		end)
	end
	rotulo(painelCriar, "Guarda-roupa — cor da roupa:", UDim2.new(0.07, 0, 0, 348), UDim2.new(0.86, 0, 0, 32), BRANCO)
	local coresRoupa = {
		{ Nome = "Vermelho", Cor = Color3.fromRGB(182, 46, 42) },
		{ Nome = "Azul", Cor = Color3.fromRGB(36, 84, 160) },
		{ Nome = "Verde", Cor = Color3.fromRGB(38, 128, 76) },
		{ Nome = "Preto", Cor = Color3.fromRGB(28, 28, 34) },
		{ Nome = "Dourado", Cor = Color3.fromRGB(214, 164, 60) },
		{ Nome = "Roxo", Cor = Color3.fromRGB(104, 58, 168) },
	}
	for i, item in ipairs(coresRoupa) do
		local b = botao(painelCriar, item.Nome, UDim2.new(0.04 + (i - 1) * 0.155, 0, 0, 382),
			UDim2.new(0.145, 0, 0, 44), item.Cor)
		b.MouseButton1Click:Connect(function()
			evVisual:FireServer("Roupa", item.Nome)
		end)
	end
	local acessorios = { "Chapéu", "Bandana", "Papagaio", "Nenhum" }
	for i, nome in ipairs(acessorios) do
		local b = botao(painelCriar, nome, UDim2.new(0.07 + (i - 1) * 0.225, 0, 0, 438),
			UDim2.new(0.21, 0, 0, 42), Color3.fromRGB(120, 78, 40))
		b.MouseButton1Click:Connect(function()
			evVisual:FireServer("Acessorio", nome)
		end)
	end

	local painelConfig = painel("Configuracoes", "⚙️ CONFIGURAÇÕES")
	local hudLigado = true
	local botoesLigados = true
	local btnHud = botao(painelConfig, "HUD: LIGADO", UDim2.new(0.12, 0, 0, 110),
		UDim2.new(0.76, 0, 0, 58), Color3.fromRGB(28, 96, 140))
	local btnBotoes = botao(painelConfig, "Botões na tela: LIGADOS", UDim2.new(0.12, 0, 0, 186),
		UDim2.new(0.76, 0, 0, 58), Color3.fromRGB(28, 96, 140))
	rotulo(painelConfig, "Teclas: F atacar • Q esquiva • Shift correr\nE interagir (mercado, ferreiro, caçadas, baús)\nSenta no leme do navio para velejar entre as ilhas.",
		UDim2.new(0.08, 0, 0, 280), UDim2.new(0.84, 0, 0, 120), BRANCO)

	-- ROLETA DAS RAÇAS ------------------------------------------------------
	local roleta = Instance.new("Frame")
	roleta.Size = UDim2.new(1, 0, 1, 0)
	roleta.BackgroundColor3 = Color3.fromRGB(8, 14, 30)
	roleta.BackgroundTransparency = 0.08
	roleta.Visible = false
	roleta.Parent = gui
	rotulo(roleta, "🎡 ROLETA DAS RAÇAS 🎡", UDim2.new(0.1, 0, 0.24, 0), UDim2.new(0.8, 0, 0, 70), DOURADO, Enum.Font.GothamBlack)
	local lblRoleta = rotulo(roleta, "...", UDim2.new(0.1, 0, 0.4, 0), UDim2.new(0.8, 0, 0, 90), BRANCO, Enum.Font.GothamBlack)
	local lblRacaInfo = rotulo(roleta, "", UDim2.new(0.15, 0, 0.56, 0), UDim2.new(0.7, 0, 0, 70), DOURADO)

	-- HUD -------------------------------------------------------------------
	local hud = Instance.new("Frame")
	hud.Name = "HUD"
	hud.Size = UDim2.new(0, 300, 0, 150)
	hud.Position = UDim2.new(0, 14, 0, 14)
	hud.BackgroundColor3 = Color3.fromRGB(8, 18, 32)
	hud.BackgroundTransparency = 0.35
	hud.Visible = false
	hud.Parent = gui
	canto(hud, 16)

	local lblNome = rotulo(hud, "Capitão", UDim2.new(0, 14, 0, 6), UDim2.new(1, -28, 0, 30), DOURADO)
	lblNome.TextXAlignment = Enum.TextXAlignment.Left
	local function barra(y, cor)
		local fundoBarra = Instance.new("Frame")
		fundoBarra.Size = UDim2.new(1, -28, 0, 20)
		fundoBarra.Position = UDim2.new(0, 14, 0, y)
		fundoBarra.BackgroundColor3 = Color3.fromRGB(30, 36, 48)
		fundoBarra.BorderSizePixel = 0
		fundoBarra.Parent = hud
		canto(fundoBarra, 8)
		local cheia = Instance.new("Frame")
		cheia.Size = UDim2.new(1, 0, 1, 0)
		cheia.BackgroundColor3 = cor
		cheia.BorderSizePixel = 0
		cheia.Parent = fundoBarra
		canto(cheia, 8)
		local texto = rotulo(fundoBarra, "", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), BRANCO)
		return cheia, texto
	end
	local barraVida, txtVida = barra(40, Color3.fromRGB(64, 196, 92))
	local barraXP, txtXP = barra(66, Color3.fromRGB(70, 150, 255))
	local lblInfo = rotulo(hud, "", UDim2.new(0, 14, 0, 92), UDim2.new(1, -28, 0, 52), BRANCO)
	lblInfo.TextXAlignment = Enum.TextXAlignment.Left
	lblInfo.TextYAlignment = Enum.TextYAlignment.Top

	local btnMenu = botao(gui, "☰", UDim2.new(1, -76, 0, 14), UDim2.new(0, 62, 0, 62), Color3.fromRGB(28, 62, 96))
	btnMenu.Visible = false
	local btnAtacar = botao(gui, "⚔️", UDim2.new(1, -122, 1, -232), UDim2.new(0, 104, 0, 104), Color3.fromRGB(196, 52, 44))
	local btnEsquiva = botao(gui, "💨", UDim2.new(1, -242, 1, -152), UDim2.new(0, 88, 0, 88), Color3.fromRGB(40, 110, 180))
	btnAtacar.Visible = false
	btnEsquiva.Visible = false
	btnAtacar.MouseButton1Click:Connect(function() evAtaque:FireServer() end)
	btnEsquiva.MouseButton1Click:Connect(function() evEsquiva:FireServer() end)
	btnMenu.MouseButton1Click:Connect(function()
		capa.Visible = true
	end)

	btnHud.MouseButton1Click:Connect(function()
		hudLigado = not hudLigado
		btnHud.Text = hudLigado and "HUD: LIGADO" or "HUD: DESLIGADO"
		hud.Visible = hudLigado and not capa.Visible
	end)
	btnBotoes.MouseButton1Click:Connect(function()
		botoesLigados = not botoesLigados
		btnBotoes.Text = botoesLigados and "Botões na tela: LIGADOS" or "Botões na tela: DESLIGADOS"
		btnAtacar.Visible = botoesLigados and not capa.Visible
		btnEsquiva.Visible = botoesLigados and not capa.Visible
	end)

	btnCriar.MouseButton1Click:Connect(function()
		capa.Visible = false
		painelCriar.Visible = true
	end)
	btnConfig.MouseButton1Click:Connect(function()
		capa.Visible = false
		painelConfig.Visible = true
	end)

	local roletaFeita = false
	local racasRoleta = { "🧑 Humano", "🧝 Elfo da Névoa", "🧔 Anão do Porto", "🧜 Tritão", "🔱 Guardião do Abismo" }
	btnJogar.MouseButton1Click:Connect(function()
		if roletaFeita then
			capa.Visible = false
			hud.Visible = hudLigado
			btnMenu.Visible = true
			btnAtacar.Visible = botoesLigados
			btnEsquiva.Visible = botoesLigados
			return
		end
		roletaFeita = true
		capa.Visible = false
		roleta.Visible = true
		task.spawn(function()
			local inicio = os.clock()
			while os.clock() - inicio < 2.2 do
				lblRoleta.Text = racasRoleta[math.random(1, #racasRoleta)]
				task.wait(0.09)
			end
			local raca = player:GetAttribute("Raca") or "Humano"
			lblRoleta.Text = "✨ " .. raca .. " ✨"
			lblRacaInfo.Text = player:GetAttribute("RacaInfo") or ""
			task.wait(1.8)
			roleta.Visible = false
			hud.Visible = hudLigado
			btnMenu.Visible = true
			btnAtacar.Visible = botoesLigados
			btnEsquiva.Visible = botoesLigados
		end)
	end)

	UserInputService.InputBegan:Connect(function(input, processado)
		if processado or capa.Visible then
			return
		end
		if input.KeyCode == Enum.KeyCode.F then
			evAtaque:FireServer()
		elseif input.KeyCode == Enum.KeyCode.Q then
			evEsquiva:FireServer()
		elseif input.KeyCode == Enum.KeyCode.LeftShift then
			evCorrer:FireServer(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftShift then
			evCorrer:FireServer(false)
		end
	end)

	task.spawn(function()
		while true do
			local stats = player:FindFirstChild("leaderstats")
			local level = stats and stats:FindFirstChild("Level")
			local xp = stats and stats:FindFirstChild("XP")
			local ouro = stats and stats:FindFirstChild("Ouro")
			local recompensa = stats and stats:FindFirstChild("Recompensa")
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.MaxHealth > 0 then
				barraVida.Size = UDim2.new(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 0, 1, 0)
				txtVida.Text = "❤️ " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)
			end
			if level and xp then
				local precisa = 100 * level.Value
				barraXP.Size = UDim2.new(math.clamp(xp.Value / precisa, 0, 1), 0, 1, 0)
				txtXP.Text = "⭐ LV " .. level.Value .. "  XP " .. xp.Value .. "/" .. precisa
			end
			local classe = player:GetAttribute("Classe") or "Espadachim"
			if classe == "Medico" then
				classe = "Médico de Bordo"
			end
			lblNome.Text = "👑 " .. (player:GetAttribute("Titulo") or "Capitão Fundador")
			lblInfo.Text = "🪙 " .. (ouro and ouro.Value or 0)
				.. "   🏴‍☠️ Recompensa: " .. (recompensa and recompensa.Value or 0)
				.. "\n" .. classe .. " • " .. (player:GetAttribute("Raca") or "Humano")
				.. " • ⚔️ Arma +" .. (player:GetAttribute("ArmaNivel") or 0)
				.. "\n🎒 Loot: " .. (player:GetAttribute("Loot") or 0)
				.. "   🎯 " .. (player:GetAttribute("Cacada") or "sem caçada")
			task.wait(0.25)
		end
	end)

