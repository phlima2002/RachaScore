---
marp: true
theme: gaia
_class: lead
paginate: true
backgroundColor: #0F172A
color: #F8FAFC
style: |
  section {
    font-family: 'Segoe UI', Arial, sans-serif;
    padding: 40px 60px;
  }
  h1 {
    color: #22C55E;
    font-size: 2.4em;
  }
  h2 {
    color: #22C55E;
    font-size: 1.6em;
    border-bottom: 2px solid #1E293B;
    padding-bottom: 8px;
  }
  h3 {
    color: #F97316;
    font-size: 1.2em;
    margin-bottom: 6px;
  }
  p, li {
    font-size: 0.95em;
    color: #E2E8F0;
    line-height: 1.5;
  }
  strong {
    color: #FFFFFF;
  }
  .grid-2 {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 20px;
  }
  .grid-3 {
    display: grid;
    grid-template-columns: 1fr 1fr 1fr;
    gap: 16px;
  }
  .card {
    background: #1E293B;
    padding: 16px 20px;
    border-radius: 10px;
    border-left: 4px solid #22C55E;
  }
---

# RachaScore
### Documento de Produto, UX & Arquitetura

**Estatísticas e Gestão Inteligente do Futebol Amador**

* **Identidade Visual**: Verde Gramado (`#22C55E`) & Slate Escuro (`#0F172A`)
* **Plataforma**: Foco Mobile Android

---

## 01. Perfis de Usuário (Personas)

<div class="grid-2">
  <div class="card">
    <h3>Organizador ("Dono da Bola")</h3>
    <p><strong>Rafael, 29 anos</strong></p>
    <p>• Cobra presença e pagamentos via WhatsApp.</p>
    <p>• Precisa sortear times balanceados sem "panelinha".</p>
    <p>• Registra placar e gols em até 2 minutos pós-jogo.</p>
  </div>
  <div class="card">
    <h3>Peladeiro Competitivo</h3>
    <p><strong>Gabriel, 23 anos</strong></p>
    <p>• Joga 2x por semana; focado em desempenho.</p>
    <p>• Acompanha artilharia, assistências e vitórias.</p>
    <p>• Compartilha cards de scout nas redes sociais.</p>
  </div>
</div>

---

## 02. Jornada do Usuário Ponta a Ponta

<div class="grid-3">
  <div class="card">
    <h3>1. Pré-Jogo</h3>
    <p>• Confirmação da lista de presença.</p>
    <p>• Balanceamento algorítmico por notas (1-5 estrelas).</p>
    <p>• Divisão automática dos times.</p>
  </div>
  <div class="card">
    <h3>2. Em Campo</h3>
    <p>• Súmula rápida (1 a 2 toques).</p>
    <p>• Marcação de gols e assistências.</p>
    <p>• Cronômetro e controle de cartões.</p>
  </div>
  <div class="card">
    <h3>3. Pós-Jogo</h3>
    <p>• Votação de "Craque" e "Bagre".</p>
    <p>• Atualização de tabelas e rankings.</p>
    <p>• Exportação de cards para WhatsApp.</p>
  </div>
</div>

---

## 03. Arquitetura da Informação

<div class="grid-2">
  <div class="card">
    <h3>🏠 Feed & Resenha</h3>
    <p>• Mural da pelada e avisos.</p>
    <p>• Votações ativas da última rodada.</p>
    <p>• Destaques da semana.</p>
  </div>
  <div class="card">
    <h3>⚽ Partidas & Súmula</h3>
    <p>• Criar novo racha / Sorteador.</p>
    <p>• Modo Ao Vivo (súmula simplificada).</p>
    <p>• Histórico completo de jogos.</p>
  </div>
  <div class="card">
    <h3>📊 Scout & Rankings</h3>
    <p>• Artilharia e garçons (assistências).</p>
    <p>• Taxa de vitória e aproveitamento.</p>
    <p>• Ranking de pontuação geral.</p>
  </div>
  <div class="card">
    <h3>👤 Perfil do Atleta</h3>
    <p>• Radar de habilidades (chute, passe, etc.).</p>
    <p>• Histórico individual de partidas.</p>
    <p>• Conquistas e medalhas da temporada.</p>
  </div>
</div>

---

## 04. Fluxo Operacional: Sorteio Balanceado

1. **Seleção de Presentes**: Organizador marca quem está na quadra na lista do grupo.
2. **Definição de Parâmetros**: Escolha de número de jogadores na linha (ex.: 5x5, 6x6) e goleiros fixos/rotativos.
3. **Cálculo de Habilidade**: Algoritmo equaliza a média técnica dos times para evitar disparidades.
4. **Publicação**: Times A, B e C gerados com opção de reembaralhar ou trocar peças pontuais.

---

## 05. Fluxo Operacional: Súmula em Tempo Real

1. **Abertura da Partida**: Seleção dos dois times que iniciam jogando.
2. **Registro Instantâneo**:
   * Toque no botão `+ Gol` &rarr; Seleciona autor &rarr; Seleciona assistência (opcional).
   * Toque em `Cartão` &rarr; Seleciona atleta e tipo (amarelo/azul/vermelho).
3. **Encerramento da Rodada**: Gravação com 1 clique; o app já puxa o próximo time da fila de espera.

---

## 06. Fluxo de Engajamento: Resenha e Viralização

1. **Disparo da Votação**: Ao fechar a súmula, abre votação instantânea no app para todos do grupo.
2. **Eleição**:
   * **Craque do Jogo (MVP)**: Maior pontuação técnica/votos.
   * **Bagre da Rodada**: Menção bem-humorada tradicional da pelada.
3. **Exportação Social**: Geração automática de imagem formatada (9:16 para Stories / 1:1 para WhatsApp) com os dados consolidados da partida.
