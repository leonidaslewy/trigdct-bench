# trigdct-bench

Trabalho final (TF) de Análise de Desempenho (INF01146/CMP223, UFRGS, 2026/2, Prof. Lucas Mello Schnorr).
O projeto mede como cinco implementações de seno e cosseno (seis nos pilotos, com o CORDIC) afetam o tempo e o erro numérico de uma DCT-II
ortonormal por somatório direto, em uma máquina x86-64 com Linux e uma ARM64 com macOS.

## Prazos e avaliação
- E2 parcial (peso 20): apresentação em 09/11 ou 11/11/2026.
- E3 final com relatório (peso 70): apresentação em 14/12 ou 16/12/2026.
- Na E3, 30 dos 70 pontos medem a aplicação dos conceitos da disciplina: REPRO, DOE, LIT, BOAS, DSBOX,
  ARTE e STAT (4 cada) e MODEL (2). Cada conceito tem de estar visível no código, no caderno e no relatório.
- Critérios e checklist de cada etapa: skill `stage-delivery`.

## Fontes
- A especificação do TF (`notas/Projeto.pdf`, texto em `notas/Projeto.txt`) vence qualquer conflito.
- Aulas: `notas/SMPE/lectures/` e o Moodle em
  `~/Documents/moodle/AGL10900 - Comp. Sys. Perf. Analysis - Turma U (2026_2)/`, de leitura sempre liberada.
  Resumo por aula: `notas/regras_extraidas_aulas.md`.
- Aula nova no Moodle: extrair as regras e atualizar este arquivo ou a skill do tema.
- `plano_analise_desempenho.md` é o rascunho da proposta (E1); este arquivo e as skills prevalecem sobre ele.

## Padrão técnico

### Ferramentas
- Nix com flakes fornece e fixa todas as ferramentas abaixo, nas mesmas versões nas duas máquinas (`flake.nix` e
  `flake.lock`), e o valgrind da campanha memory, só no Linux. Fora do Nix ficam só o próprio Nix e as
  ferramentas do sistema usadas na medição e nos metadados (`perf`, `/usr/bin/time`, `lscpu`, `sysctl` e afins).
- C11 compilado com o clang do Nix, na mesma versão nas duas máquinas, com
  `-std=c11 -D_DEFAULT_SOURCE -O2 -ffp-contract=off -Wall -Wextra -Werror` e `-lm`.
- R com tidyverse para design experimental, entradas, referência numérica e análise.
- Quarto para as análises, o caderno de laboratório e os slides.
- LaTeX com a classe acmart do ACM Primary Article Template, versionado em `report/template/`, para o relatório,
  compilado por latexmk.
- GNU Make como ponto de entrada único.

### Idiomas
- Português: conversa, CLAUDE.md, skills, caderno, README, relatório, slides e textos dentro das figuras.
- Inglês: código (identificadores, comentários, mensagens), nomes de arquivos e diretórios, colunas de dados
  e mensagens de commit.

### Estrutura
```
trigdct-bench/
├── CLAUDE.md  README.md  LICENSE (MIT)  Makefile  plano_analise_desempenho.md
├── flake.nix  flake.lock                ambiente (Nix)
├── src/c/                               implementações, DCT, driver bench, testes check
├── src/r/                               entradas, referência, designs, funções comuns da análise
├── src/sh/                              runner e captura de metadados
├── data/inputs/                         sinais, imagens e fotos de entrada (fotos originais em photos/originals/)
├── data/reference/                      verdade de referência em 256 bits
├── data/designs/                        CSVs de design
├── data/raw/<campanha>/<machine_id>/    saída bruta do runner (imutável)
├── data/derived/<campanha>/             tabelas geradas pela análise
├── analysis/                            um documento Quarto por campanha
├── notebook/                            caderno (labbook.qmd e days/<data>/, um arquivo por entrada), registro
│                                        de IA (ai-log.md) e ideias de campanhas (campaign-ideas.md)
├── results/figures/                     figuras geradas (PDF e PNG)
├── report/                              relatório LaTeX; report/generated/ é gerado pela análise
├── slides/                              slides das etapas (Quarto)
└── build/                               binários e renderizações (não versionado)
```
Todo código fica em `src/`.

### Nomes
- Campanha: `<AAAA-MM-DD>_<tipo>-r<R>`, com `<tipo>` ∈ {timing, accuracy, counters, memory} e R réplicas; micro
  e dct ficam só nos pilotos de 2026-11-08.
- Máquina: `machine_id` = `<uname -m>-<uname -s em minúsculas>`, isto é, `x86_64-linux` e `arm64-darwin`.
- Arquivos e diretórios: minúsculas, sem espaços nem acentos; `-` separa palavras e `_` separa campos; data
  ISO no início quando houver.
- Colunas de dados: snake_case em inglês, com a unidade no nome quando houver.

### Comandos
| Comando | Efeito |
|---|---|
| `make build` | compila `build/bench` e `build/check` |
| `make check` | valida as implementações contra a referência; nenhuma campanha roda se falhar |
| `make kodak` | baixa as fotos Kodak para `data/inputs/photos/originals/` (uma vez; versionadas) |
| `make inputs` | gera `data/inputs/` |
| `make reference` | gera `data/reference/` |
| `make design TYPE=<tipo> R=<R>` | gera `data/designs/<AAAA-MM-DD>_<tipo>-r<R>.csv` |
| `make run CAMPAIGN=<campanha>` | executa a campanha nesta máquina |
| `make analyze` | renderiza `analysis/` e regenera `data/derived/`, `results/figures/` e `report/generated/` |
| `make report` | compila `build/report/main.pdf` |
| `make slides STAGE=<e2\|e3>` | compila `slides/<etapa>.pdf` |
| `make dist` | monta `build/trigdct-bench-e3.tgz` (até 16 MB): a tag `e3` sem `.git`, sem os PNG das figuras, as figuras e o PDF dos slides e as fotos Kodak, em `trigdct-bench/`, com os slides e o relatório ao lado |

### Plataformas
- `x86_64-linux` (notebook com Linux) e `arm64-darwin` (MacBook com Apple Silicon): uma máquina por
  arquitetura.
- Nenhuma configuração de CPU é alterada (frequência, turbo, SMT, afinidade); o estado é só registrado.

## Dados
- `data/raw/` é imutável: nada é editado, apagado ou sobrescrito. Refazer é campanha nova.
- `data/derived/`, `results/figures/` e `report/generated/` só mudam por `make analyze`; os arquivos regerados
  são commitados junto com o código que os mudou.
- CSV com cabeçalho, UTF-8, vírgula como separador, ponto decimal e reais com `%.17g`. Imagens em PGM binário
  (P5) de 8 bits e fotos coloridas em PPM binário (P6) de 8 bits; as que o runner grava (reconstrução em tons de
  cinza, diferença nas fotos), comprimidas com gzip. Toda foto original tem fonte e licença em
  `data/inputs/photos/originals/sources.csv`.
- Em R, arquivos com reais de precisão total (entradas, referência, erros) são lidos com `utils::read.csv`, nunca
  com readr: o parser do readr erra o último bit de parte dos valores escritos com `%.17g`.
- Nenhum dado é digitado à mão. Nenhuma medição é descartada sem um `filter()` no código com o critério
  escrito e a contagem do que saiu.
- Toda aleatoriedade (design, sinais, bootstrap) usa semente fixa declarada no topo do script e gravada na
  saída.

## Reprodutibilidade
- `make` reproduz tudo, da compilação ao PDF, dentro de `nix develop`; o README lista a sequência de comandos.
- Ambiente: `nix develop` na raiz do repositório. O `flake.lock` só é atualizado (`nix flake update`) por
  decisão registrada no caderno, em commit próprio.
- No Linux, o clang do Nix liga com a glibc do Nix, então a libm também fica fixada; no macOS, a libm é a do
  sistema. Cada campanha registra a revisão do nixpkgs, o compilador, a versão e as flags.
- Versionado: tudo, inclusive `.claude/` (settings, hook e skills), exceto `build/`, `notas/`,
  `.claude/sessions/` (transcrições, que podem conter credenciais), `.claude/settings.local.json` (pessoal) e os
  PPM das fotos (`data/inputs/photos/*.ppm`, gerados por `make inputs` e conferidos pelo md5 em `photos.csv`).
- Termos: repetibilidade (mesmo time, mesma configuração), replicabilidade (outro time, mesma configuração),
  reprodutibilidade (outro time, outra configuração).

## Método científico
- Cada campanha começa com hipóteses e previsões falsificáveis registradas no caderno antes de existirem
  dados; o que for formulado depois é marcado como pós-hoc.
- Hipótese refutada fica refutada, sem ajuste ad hoc; resultado nulo é reportado.
- Toda afirmação aponta para dado, código ou fonte no repositório; nada se aceita por autoridade.
- Efeito de implementação dentro de uma máquina vem de experimento aleatorizado e pode ser afirmado como
  causal. Diferença entre máquinas é associação: a arquitetura está confundida com SO, compilador e libm, e
  o relatório declara isso.

## Integridade e uso de IA
- Proibido fabricar, falsificar ou plagiar. Proibido p-hacking, HARKing, cherry picking e depuração seletiva
  (procurar bug só quando o resultado desagrada). Tentativas que falharam são registradas.
- IA só nos termos da seção 5.3 do TF: relatório e apresentações declaram agente, modo de uso, dados
  fornecidos, fluxo de trabalho, critérios de aceitação, validação humana e o que foi feito com ajuda de IA.
- Toda sessão do Claude Code é copiada para `.claude/sessions/` pelo hook `.claude/hooks/save-session.sh`.
  Não apagar; as transcrições podem conter credenciais e são revisadas antes de qualquer compartilhamento.
- O Claude registra cada sessão em `notebook/ai-log.md` e aponta o que precisa de verificação humana; nada
  gerado com IA vai para o relatório sem validação humana registrada.

## Git
- Commits em inglês, no formato `type: description`, com type ∈ {feat, fix, docs, test, refactor, chore, data}.
- Um commit por mudança lógica; os dados brutos de cada campanha entram em commit próprio
  (`data: add <campanha>`).
- O Claude só faz commit quando o usuário pede. Antes de uma campanha, pede ao usuário o commit do código e
  do design, porque o runner recusa árvore suja.

## Como o Claude trabalha aqui
- Responde em português.
- Antes de decidir algo de método, segue este arquivo e a skill do tema; quando nenhuma regra cobre o caso,
  pergunta ao usuário.
- Toda decisão nova vira entrada no caderno e atualização deste arquivo ou da skill correspondente.
- Lê o Moodle sempre que precisar de regras ou aulas.

| Skill | Quando usar |
|---|---|
| `experiment-design` | planejar campanhas: sistema, métricas, fatores, níveis, réplicas, geração do design; ideias em `notebook/campaign-ideas.md` |
| `c-implementation` | código C: implementações, DCT, driver, flags, `make check` |
| `numerical-accuracy` | entradas, referência em 256 bits, métricas de erro, tolerâncias |
| `run-campaign` | executar campanhas: runner, metadados, viés de medição, contadores |
| `data-analysis` | análise em R/Quarto: verificação, sumários, IC, comparações, validação |
| `figures` | qualquer gráfico |
| `lab-notebook` | caderno de laboratório e registro de IA |
| `report-writing` | relatório ACM |
| `stage-delivery` | entregas e slides da E2 e da E3 |

## Decisões
Propostas do Claude ainda não confirmadas ficam aqui; o histórico de decisões fica no caderno. Nenhuma pendente.

## Em aberto
Ideias de campanhas ficam em `notebook/campaign-ideas.md`, não aqui.
- Instalar o Nix com flakes no MacBook e testar lá o `nix develop`.
- Quando ocorrerem as aulas de 16/11 a 09/12 (sumário de dados, IC, distribuições, regressão, modelos
  lineares, fatoriais, simulação), extrair as regras e atualizar as skills.
