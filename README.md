# trigdct-bench

Trabalho final de Análise de Desempenho (INF01146/CMP223, UFRGS, 2026/2): como cinco implementações de seno e
cosseno (libm, Taylor, LUT, Bhaskara e minimax; o CORDIC só nos pilotos) afetam o tempo e o erro numérico de uma DCT-II
ortonormal por somatório direto, em uma máquina x86-64 com Linux e uma ARM64 com macOS.

As regras do projeto estão em `CLAUDE.md`; o caderno de laboratório, em `notebook/labbook.qmd`.

## Ambiente

Tudo roda dentro do ambiente fixado pelo Nix (`flake.nix` e `flake.lock`): clang 21.1.8, GNU Make, R 4.5.3 com
tidyverse, DoE.base, Rmpfr, patchwork e ggrepel, Quarto e TeX Live 2025. É preciso ter o Nix com flakes
habilitados.

```bash
nix develop
```

## Reprodução

```bash
make kodak                         # fotos Kodak em data/inputs/photos/originals (uma vez; já versionadas)
make inputs reference              # sinais, imagens, fotos em PPM e referência em 256 bits (versionados, exceto os PPM)
make build && make check           # compila e valida as implementações contra a referência
make calibrate                     # inner por modo e N (data/designs/inner.csv)
make design TYPE=timing R=50       # design de uma campanha (timing, accuracy, counters ou memory) em data/designs/
make run CAMPAIGN=<campanha>       # executa o design nesta máquina (data/raw/)
make analyze                       # análises em build/analysis, tabelas em data/derived, figuras em results/figures
make report                        # relatório em build/report/main.pdf
make slides STAGE=e3               # slides/e3.pdf
make dist                          # pacote de entrega build/trigdct-bench-e3.tgz (tag e3, sem .git)
```

O pacote de entrega (`make dist`) cabe nos 16 MB do Moodle porque deixa de fora o que o `make` refaz ou baixa de
novo: as cópias PNG das figuras e as figuras só dos slides (`make analyze`), o PDF dos slides, que vai na raiz do
pacote, e as fotos Kodak.
Num diretório vindo do pacote, rode `make kodak` antes de `make inputs`; o md5 de cada foto convertida está em
`data/inputs/photos/photos.csv`.

`make` sozinho (alvo `all`) vai das entradas ao relatório sobre os dados brutos já versionados; as campanhas
medem a máquina e rodam à parte, com `make run`.

## Estrutura

| Diretório | Conteúdo |
|---|---|
| `src/c/` | implementações, DCT, driver `bench` e testes `check` |
| `src/r/` | entradas, referência, coeficientes, designs, calibração e funções da análise |
| `src/sh/` | runner das campanhas e captura de metadados |
| `data/` | entradas, referência, designs, dados brutos (imutáveis) e tabelas derivadas |
| `analysis/` | um documento Quarto por campanha |
| `notebook/` | caderno de laboratório, registro de uso de IA e ideias de campanhas |
| `results/figures/` | figuras geradas |
| `slides/` | slides das etapas |

## Uso de IA

O projeto foi desenvolvido com apoio do Claude Code (Anthropic). O registro por sessão, com tarefas, arquivos e
validação humana, está em `notebook/ai-log.md`.

## Licença

MIT (`LICENSE`).
