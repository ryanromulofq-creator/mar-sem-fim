# MAR SEM FIM 🏴‍☠️

RPG pirata jogável no navegador, feito pelo Ryan. Você é um capitão começando do zero: explora ilhas temáticas, monta sua tripulação, luta com caranguejos e esqueletos, veleja no navio Caranguejo-Leão e sobe de nível atrás do Tesouro do Primeiro Capitão.

## Jogar agora

👉 **https://muse.ai/s/mar-sem-fim-3d-demonstracao-xip6xoxbtxndxkxhxu/FZSjDq9WMuzvE1r-G02PTebZBfMqvN9the7AqqhIfSU**

Qualquer pessoa com o link abre e joga, no celular ou no computador.

## O que tem no jogo

- **10 ilhas temáticas** — Porto da Âncora Quebrada (ilha principal, vila viking/pirata em encosta, Grande Salão, porto e farol), Lagoa Serena, Estreito das Correntes, Mil Barracas, Véspera Afundada, Torres de Gelo, Penhascos do Trovão, Duna da Lamparina, Fortaleza da Corrente de Ferro e Ilha do Primeiro Capitão. Sem dragões.
- **4 classes** — Espadachim (katana), Atirador (arco), Navegador (mago pirata) e Médico de Bordo (cura e revive).
- **Roleta das Raças** ao apertar JOGAR: cada raça tem um buff e uma desvantagem.
- **Navio Caranguejo-Leão** pra velejar entre as ilhas, mar perigoso com ondas, correntes e tempestades.
- **Combate em tempo real**, loot do último golpe, raridades, mercado pra vender, ferreiro pra melhorar a arma, quadro de caçadas, caverna com chefe, cartaz de recompensa, guarda-roupa pirata e tripulação (Nina, Beto e Tuca).
- Tela inicial com capa, criação de personagem, aura e título de Capitão Fundador, ciclo dia/noite.

## Arquivos

- `index.html` — o jogo 3D completo (Three.js), roda direto no navegador.
- `assets/three.min.js` — biblioteca 3D usada pelo jogo.
- `roblox/` — versão em construção pro Roblox Studio:
  - `00-JOGO-INTEIRO.lua` — servidor: mundo, ilhas, navio, classes, mobs e sistemas (colar em ServerScriptService > Script).
  - `00-TELA-E-HUD.lua` — cliente: tela inicial, roleta, guarda-roupa e HUD (colar em StarterPlayer > StarterPlayerScripts > LocalScript).
  - `06-Animacoes.lua` — pacote de animações procedurais.
  - `TUDO-DO-JOGO-PARA-O-CLAUDE.txt` — documento completo do jogo.

## Observação

A imagem de capa (`assets/capa-mar-sem-fim.webp`) é um arquivo binário e não foi enviada neste repositório; no link público do jogo ela aparece normalmente. Ao abrir o `index.html` direto daqui, só a arte da capa fica faltando — o jogo funciona igual.
