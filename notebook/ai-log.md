# Registro de uso de IA

Uma entrada por sessão do Claude Code que alterou o projeto (seção 5.3 da especificação do TF). A validação humana
fica "pendente" até um membro do grupo preenchê-la.

## 2026-11-07 — sessão 3edce29a
- **Agente:** Claude Code, modelo claude-opus-5-5
- **Modo:** misto: modo normal (ações aprovadas pelo usuário) e modo auto do Claude Code
- **Dados fornecidos:** `plano_analise_desempenho.md`
- **Tarefas:** criar o diretório do projeto, iniciar o repositório git e commitar o plano
- **Arquivos criados ou alterados:** `plano_analise_desempenho.md` (commit 185120c)
- **Critério de aceitação:** repositório criado com o plano versionado
- **Validação humana:** Leônidas, 2026-11-08 (validação declarada na sessão 054790dd)
- **Transcrição:** `.claude/sessions/3edce29a-aae5-425c-8295-4272bb3bb187.jsonl`

## 2026-11-07 — sessão ba9b950d
- **Agente:** Claude Code, modelo claude-opus-5-5
- **Modo:** misto: modo normal (ações aprovadas pelo usuário) e modo auto do Claude Code
- **Dados fornecidos:** acesso ao Moodle da UFRGS; o login foi feito pelo próprio usuário, e token e senha não
  aparecem em texto na transcrição (verificado em 2026-11-08)
- **Tarefas:** baixar o material do curso para `~/Documents/moodle/` (script próprio `~/.local/bin/moodle-ufrgs`,
  fora do repositório); criar o `.gitignore`; clonar o repositório SMPE em `notas/SMPE`
- **Arquivos criados ou alterados:** `.gitignore` (commit c98dfc0)
- **Critério de aceitação:** material do Moodle baixado e notas fora do git
- **Validação humana:** Leônidas, 2026-11-08 (validação declarada na sessão 054790dd)
- **Transcrição:** `.claude/sessions/ba9b950d-1017-4816-b745-128d492ea779.jsonl`

## 2026-11-07 — sessão 054790dd
- **Agente:** Claude Code, modelo claude-opus-5-5
- **Modo:** misto: modo normal (ações aprovadas pelo usuário) e modo auto do Claude Code; regras revisadas pelo
  usuário tema a tema
- **Dados fornecidos:** aulas em `notas/SMPE/lectures/`, material do Moodle, especificação do TF (`Projeto.pdf`),
  plano do projeto
- **Tarefas:** extrair as regras das aulas; revisar as regras com o usuário; definir o padrão do projeto
  (`CLAUDE.md`) e as skills; configurar o hook que guarda as sessões; iniciar o caderno e este registro;
  corrigir as flags de compilação (`-D_DEFAULT_SOURCE`); registrar ideias de experimentos variando a compilação;
  trocar o renv pelo Nix no padrão. Em 2026-11-08: escrever e testar o `flake.nix` no Linux; organizar o caderno
  em uma pasta por dia, com um arquivo por entrada; registrar as decisões do grupo (Rmpfr, clang nas duas
  máquinas, relatório em português, redução de argumento, imagens, slides, licença `LICENSE`, LUT com 4096
  intervalos); mover as ideias de campanhas para `notebook/campaign-ideas.md`; definir as imagens em 720p e
  480p em blocos N × N; nomes das implementações nas figuras (`ggrepel` no `flake.nix`); `Makefile`,
  `src/r/inputs.R`, `src/r/reference.R`, `data/inputs/` e `data/reference/`; código C (`src/c/`,
  `src/r/coefficients.R`, `make build` e `make check`); versionar `.claude/` sem as transcrições; verificar as
  transcrições em busca de credenciais (nenhuma em texto); runner (`src/sh/run_campaign.sh`,
  `src/sh/capture_metadata.sh`), calibração de `inner` e geração dos designs; pilotos micro e dct e a primeira
  tentativa da accuracy (interrompida); análises dos pilotos (`src/r/common.R`, `analysis/`)
- **Arquivos criados ou alterados:** `CLAUDE.md`, `LICENSE`, `flake.nix`, `flake.lock`, `notebook/labbook.qmd`,
  `notebook/days/`, `notebook/ai-log.md`, `notebook/campaign-ideas.md`;
  `.claude/settings.json`, `.claude/hooks/save-session.sh` e `.claude/skills/*/SKILL.md` (versionados a partir
  de 2026-11-08; `.claude/sessions/` continua fora do git);
  `notas/Projeto.pdf`, `notas/Projeto.txt`, `notas/regras_extraidas_aulas.md`,
  `notas/claude-md-revisao-2026-11-07.md` (não versionados); `notas/experimentos-compilador.md`, criado e depois
  movido para `notebook/campaign-ideas.md`
- **Critério de aceitação:** regras e padrão aprovados pelo usuário
- **Validação humana:** Leônidas, 2026-11-08, depois de revisar todas as entradas do caderno de laboratório
- **Transcrição:** `.claude/sessions/054790dd-2a15-4fb2-b23f-f933bbec79cf.jsonl`

## 2026-11-08 — sessão 400dad1c
- **Agente:** Claude Code, modelo claude-opus-5-5
- **Modo:** modo normal (ações aprovadas pelo usuário)
- **Dados fornecidos:** mensagem de erro da extensão R do VS Code e o primeiro bloco de uma análise
- **Tarefas:** fazer as células R dos documentos Quarto rodarem no VS Code com o R do Nix
- **Arquivos criados ou alterados:** `src/sh/r_term.sh`; `.vscode/settings.json` (não versionado)
- **Critério de aceitação:** células das análises rodam no VS Code com os pacotes do `flake.nix`
- **Validação humana:** Leônidas, 2026-12-12, por declaração na sessão 9ae428ac: validou o `src/sh/r_term.sh`
- **Transcrição:** `.claude/sessions/400dad1c-8bca-44cd-bf53-567818706d00.jsonl`

## 2026-12-03 — sessão 9ae428ac
- **Agente:** Claude Code, modelo claude-opus-5-5
- **Modo:** modo automático, com commits pedidos pelo usuário
- **Dados fornecidos:** o repositório; nenhum dado novo
- **Tarefas:** levantar o que falta para a E3; organizar em commits o trabalho pendente da E2; juntar micro e dct
  no tipo de campanha `timing` (`src/r/design-timing.R`), gerar o design `2026-12-03_timing-r50` e escrever a
  decisão e o plano da campanha (H11 a H16) no caderno; fotos coloridas na accuracy (opção A): baixar as 24
  fotos Kodak, conversão para PPM, modo `acc-color` no C, testes no `make check`, runner, design da accuracy e
  funções de leitura na análise; tirar o CORDIC dos designs novos (o código e os pilotos ficam), gerar de novo o
  design timing e rever o plano antes dos dados; fotos sem limite de tamanho e PPM fora do git, com md5 em
  `photos.csv`; `n_pixels` no `acc-color`; campanha counters: perf no runner e nos metadados,
  `src/r/design-counters.R`, leitura dos contadores no `common.R`, design `2026-12-03_counters-r5` e plano (H17 a
  H20); com o computador livre para medir, por pedido do usuário: rodar as campanhas timing, counters e accuracy,
  plano da accuracy (H8 a H10, H21, H22), análises das três campanhas com modelo linear, figuras e macros, busca e
  conferência das referências, relatório completo (menos a interpretação, a URL e a validação), slides da E3,
  alvos `make all` e `make report`
- **Arquivos criados ou alterados:** `src/r/design-timing.R`, `data/designs/2026-12-03_timing-r50.csv`,
  `Makefile`, `CLAUDE.md`, `.claude/skills/experiment-design/SKILL.md`, `notebook/campaign-ideas.md`,
  `notebook/labbook.qmd`, `notebook/days/2026-12-03/`; `flake.nix`, `src/r/fetch-kodak.R`, `src/r/photos.R`,
  `src/r/design-accuracy.R`, `src/r/design-common.R`, `src/r/design-micro.R`, `src/r/design-dct.R`,
  `src/r/common.R`, `src/c/io.[ch]`, `src/c/accuracy.[ch]`, `src/c/bench.c`,
  `src/c/check.c`, `src/sh/run_campaign.sh`, `data/inputs/photos/`, `.gitignore`, `README.md` e as skills
  `numerical-accuracy`, `c-implementation`, `run-campaign`, `data-analysis` e `figures`
- **Critério de aceitação:** o design tem as 90 combinações com 50 réplicas cada, cada réplica com todas as
  combinações dos dois modos misturadas; hipóteses escritas antes dos dados; PPM idênticos aos PNG, `make check`
  passando com as fotos, reconstrução pela diferença conferida no R
- **Validação humana:** parcial. Leônidas, 2026-12-12: revisou as entradas do caderno (hipóteses H11 a H22 e
  interpretações das entradas 10 a 12) e o texto do relatório (`report/main.tex`); depois, por declaração na
  sessão, validou o código de `acc-color`, a conversão de cor e as 17 referências de `report/references.bib`;
  por fim, os slides
- **Transcrição:** `.claude/sessions/9ae428ac-94e3-480b-9300-7f0c0b9d5d51.jsonl`

## 2026-12-11 — sessão 9ae428ac (continuação)
- **Agente:** Claude Code, modelo claude-opus-5-5
- **Modo:** modo automático; commits e execução da campanha autorizados pelo usuário nesta tarefa
- **Dados fornecidos:** o pedido de mapear quanta memória cada algoritmo usa; nenhum dado novo
- **Tarefas:** método de medição de memória (tamanho estático e linhas de 64 B tocadas, com o callgrind e caches
  simuladas de 1 GiB), valgrind no `flake.nix` (só Linux), runner e `src/sh/capture_footprint.sh`,
  `src/r/design-memory.R`, leitores do callgrind, de tabelas de símbolos e de disassembly no `common.R`, plano
  com H23 a H27, campanha `2026-12-11_memory-r2`, análise, tabela de hipóteses movida da análise da accuracy para
  a da memory, seção de memória no relatório (com três referências conferidas na web: Denning 1968, Valgrind e
  Callgrind), slide de memória, entradas 01 a 03 de 2026-12-11 no caderno; correção de uma linha que saía da
  margem na seção de reprodutibilidade
- **Arquivos criados ou alterados:** `flake.nix`, `Makefile`, `src/r/design-memory.R`, `src/sh/run_campaign.sh`,
  `src/sh/capture_footprint.sh`, `src/r/common.R`, `data/designs/2026-12-11_memory-r2.csv`,
  `data/raw/2026-12-11_memory-r2/`, `analysis/2026-12-11_memory-r2.qmd`, `analysis/2026-12-03_accuracy-r1.qmd`,
  `data/derived/2026-12-11_memory-r2/`, `results/figures/fig-2026-12-11_memory-r2-*`, `report/generated/`,
  `report/main.tex`, `report/references.bib`, `slides/e3.qmd`, `notebook/days/2026-12-11/`,
  `notebook/labbook.qmd`, `CLAUDE.md`, `README.md` e as skills `experiment-design`, `run-campaign` e
  `data-analysis`
- **Critério de aceitação:** runner testado só com o CORDIC antes do plano; hipóteses commitadas antes dos dados;
  as duas réplicas iguais; nenhum membro chamado de fora da implementação; instruções do callgrind a menos de 1%
  das do perf (H27)
- **Validação humana:** parcial. Leônidas, 2026-12-12: revisou as entradas do caderno (o método em
  `2026-12-11/01_memory-method.qmd`, as hipóteses H23 a H27 e a interpretação de `03_memory-analysis.qmd`) e a
  seção de memória do relatório; depois, por declaração na sessão, validou a atribuição das funções a cada
  implementação, o tamanho estático lido do disassembly e as três referências novas; por fim, o slide
- **Transcrição:** `.claude/sessions/9ae428ac-94e3-480b-9300-7f0c0b9d5d51.jsonl`

## 2026-12-12 — sessão 9ae428ac (continuação)
- **Agente:** Claude Code, modelo claude-opus-5-5
- **Modo:** modo automático; commits e envio ao GitHub pedidos pelo usuário
- **Dados fornecidos:** os pedidos do usuário; nenhum dado novo
- **Tarefas:** levantar o que as aulas do repositório da disciplina (schnorr/SMPE) dizem sobre a ordem da análise
  de resultados e comparar com as análises do projeto; listar o que espera validação humana; condensar o texto
  do relatório, a pedido do usuário: menos números no texto (as figuras e as tabelas os mostram) e só as palavras
  necessárias. Na condensação, "implementações polinomiais" virou "Taylor, minimax e Bhaskara" (Bhaskara é
  racional), saíram dois números digitados à mão ("cerca de 30%" e "45 casos") e a limitação das linhas de dados
  passou a seguir `2026-12-11/01_memory-method.qmd` (constantes: limite inferior; tabelas: exatas); escrever no
  relatório a declaração de validação do autor, a pedido dele, a partir das revisões registradas neste arquivo;
  criar o repositório privado `leonidaslewy/trigdct-bench` no GitHub do autor, enviar a `main` e pôr o link no
  relatório, com a tag `e3` como versão entregue (criada no commit final); a partir de pontos ditados pelo
  autor, redigir o parágrafo "Por que a LUT não ganhou" da Discussão do relatório (no lugar da marca de
  interpretação pendente) e as interpretações das seis análises (micro-r10, dct-r10, timing-r50, counters-r5,
  accuracy-r1 e memory-r2), com os números em R inline; buscar nos dados existentes (timing, counters e o
  disassembly da memory) os motivos de a LUT perder de Bhaskara e ganhar de minimax na DCT, registrados como
  pós-hoc em `2026-12-12/01_lut-performance.qmd`. A hipótese do autor de que a vantagem da LUT sobre minimax
  na DCT viria da cache foi escrita com os dados da counters que não a sustentam (minimax quase sem faltas na
  L1 dentro da DCT; o efeito é de IPC, H20). O pedido do autor para a counters dizia "por que a LUT demora
  menos que Bhaskara"; os dados mostram o contrário, e o texto explica por que ela demora mais; registrar a
  validação declarada pelo autor (tudo, menos o texto dos slides); melhorar a posição das figuras do relatório;
  fechar no caderno e no `CLAUDE.md` os próximos passos já resolvidos; compilar o relatório com o template que o
  autor baixou da URL da especificação (acmart 2.22, não mais a 2.14), versionado em `report/template/`, e
  escrever as descrições de acessibilidade (`\Description`) das 12 figuras, que a 2.22 exige; atualizar os slides
  da E3: slide novo "Por que a LUT não ganhou", Bhaskara como troca aceitável (segundo a interpretação do
  autor, que contradiz a conclusão do relatório, levada ao autor), "polinômios" trocado por Taylor, minimax e
  Bhaskara, o link do repositório e a validação humana no slide de IA; a pedido do autor, tirar os slides de
  hipóteses e de limitações e pôr o contador de slides; juntar projeto experimental, reprodutibilidade e uso
  de IA num slide; passar as recomendações para uma tabela, com a máquina em nota de rodapé; encurtar a
  linha do macro para caber numa só; tirar a linha da campanha única de tempo; passar inteiro para o slide seguinte o texto ao lado de cada gráfico (cinco
  slides), para os gráficos ficarem grandes no projetor; um slide de conclusões sobre as fotos, escrito por
  engano, foi desfeito; depois, tirar os slides de texto de tempo por DCT, custo dentro da DCT e contadores,
  deixando só os gráficos; resumir os itens do slide da LUT e tirar dele a marca de pós-hoc (que continua no
  relatório, nas análises e no caderno); nas fotos dos slides, juntar numa coluna as implementações que não
  alteram pixels, tirar a legenda de baixo e acrescentar um slide com a foto original e a de Bhaskara com
  N = 256 (duas figuras novas na análise da accuracy e na skill `figures`); registrar a validação do autor (tudo
  o que estava pendente); trocar a conclusão sobre Bhaskara pelo texto aprovado por ele, com uma macro nova da
  accuracy; apagar o zip do template; pôr H1 a H7 na tabela de hipóteses (os pilotos passam a gravar
  `hypotheses.csv`); acrescentar conceitos CCS e palavras-chave ao relatório e a verificação das réplicas à
  análise counters; criar a tag `e3` e enviar ao GitHub; criar o `make dist`, que monta o pacote de entrega a
  partir da tag (sem `.git`), com os slides e o relatório compilado dela na raiz, ao lado da pasta do
  repositório; para caber nos 16 MB do Moodle, o pacote deixa de fora o que o `make` refaz ou baixa de novo
  (PNG das figuras, figuras e PDF dos slides, fotos Kodak) e fica com 12,9 MB; registrar a validação final do
  autor e, com a autorização dele, mover a tag `e3` para o último commit
- **Arquivos criados ou alterados:** `report/main.tex`, `notebook/ai-log.md`; depois, a pedido do usuário, o
  campo Autor e a interpretação de 25 entradas de `notebook/days/` marcados como revisados por Leônidas; por
  fim, a seção de interpretação de `analysis/2026-11-08_micro-r10.qmd`, `analysis/2026-11-08_dct-r10.qmd`,
  `analysis/2026-12-03_timing-r50.qmd`, `analysis/2026-12-03_counters-r5.qmd`,
  `analysis/2026-12-03_accuracy-r1.qmd` e `analysis/2026-12-11_memory-r2.qmd`,
  `notebook/days/2026-12-12/01_lut-performance.qmd` e `notebook/labbook.qmd`; depois, `CLAUDE.md` e os próximos
  passos de 11 entradas de `notebook/days/`; por fim, `Makefile`, `report/template/`, a skill `report-writing` e
  `notebook/days/2026-12-12/02_acm-template.qmd`; `slides/e3.qmd` e `slides/e3.pdf`; por último,
  `analysis/2026-11-08_micro-r10.qmd`, `analysis/2026-11-08_dct-r10.qmd`, `analysis/2026-12-03_counters-r5.qmd`,
  `analysis/2026-12-11_memory-r2.qmd`, `data/derived/2026-11-08_*/hypotheses.csv` e `report/generated/`;
  `Makefile`, `README.md` e `CLAUDE.md` (`make dist`)
- **Critério de aceitação:** o relatório compila sem referência indefinida; toda figura, tabela e referência
  continua citada; nenhum número digitado à mão entrou no texto; cada trecho mantém o sentido; as seis análises
  renderizam e os números das interpretações saem do código
- **Validação humana:** Leônidas, 2026-12-12: revisou o texto condensado de `report/main.tex`; depois, por
  declaração na sessão, validou o parágrafo "Por que a LUT não ganhou", as interpretações das seis análises e a
  entrada `2026-12-12/01_lut-performance.qmd`; por fim, a entrada `2026-12-12/02_acm-template.qmd`, as
  descrições das figuras, os slides e o texto novo da conclusão sobre Bhaskara; por último, as previsões
  resumidas de H1 a H7 na tabela de hipóteses, os conceitos CCS e as palavras-chave, e a verificação das
  réplicas da counters
- **Transcrição:** `.claude/sessions/9ae428ac-94e3-480b-9300-7f0c0b9d5d51.jsonl`
