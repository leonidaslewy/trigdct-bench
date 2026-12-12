---
name: data-analysis
description: Padrão de análise estatística do trigdct-bench em R + tidyverse dentro de documentos Quarto — estrutura do documento de campanha, verificação das réplicas, pré-processamento, sumários com IC 95%, comparação de alternativas, speedups, validação micro→DCT, regras de interpretação e exportação de números para o relatório. Use sempre que for ler dados de `data/raw`, calcular médias, intervalos de confiança, diferenças, speedups ou réplicas necessárias, criar ou alterar arquivos em `analysis/` ou `src/r/common.R`, ou tirar conclusões dos resultados.
---

# Análise de dados

## Documento por campanha
- `analysis/<campanha>.qmd`, renderizado por `make analyze`. `analysis/_quarto.yml` define
  `output-dir: ../build/analysis`, formato HTML com `embed-resources: true` e `echo: true`.
- R com tidyverse e pipe nativo `|>`. O primeiro bloco carrega `src/r/common.R` achando a raiz do repositório (o diretório com `flake.nix`, que é
  `.` no R interativo e `..` no `quarto render`), e esse arquivo define
  `read_campaign()`, `ci_mean()` (colunas `n_runs`, `mean`, `sd`, `cv`, `ci_low`, `ci_high`, `median`),
  `r_needed()`, `welch_diff()`, `speedup_boot()`, `theme_project()`, `scale_impl()`, `save_fig()`,
  `write_derived()`, `write_values_tex()`, `read_pgm()`, `read_ppm()` e `read_color_reconstruction()` (foto
  original + diferença − 128), além das cores, formas e nomes das implementações. Para a campanha memory:
  `read_callgrind()`, `callgrind_members()`, `read_nm()`, `read_size_sections()`, `read_disasm()`,
  `data_references()` e `data_reference_bytes()`.
- Seções, nesta ordem:
  1. Objetivo e hipóteses: copiadas da entrada de plano do caderno e marcadas como a priori.
  2. Execução: os comandos exatos (`make design …`, `make run …`) e o commit, em blocos com `eval: false`.
  3. Leitura: `read_campaign("<campanha>")` junta `data/raw/<campanha>/*/runs/*.csv` com `machine_id` e
     `run_order`; execuções com falha são listadas e contadas.
  4. Verificação das réplicas.
  5. Pré-processamento.
  6. Sumário.
  7. Comparações.
  8. Validação.
  9. Interpretação: texto escrito por um membro do grupo; o que for pós-hoc é marcado.
- O documento só lê de `data/` e só escreve em `data/derived/<campanha>/`, `results/figures/` e
  `report/generated/`. Tabelas intermediárias vão para `data/derived/<campanha>/` em CSV.
- O plano de análise (estatísticas, comparações e figuras) está no caderno antes dos dados da campanha
  definitiva; mudanças depois disso são marcadas como pós-hoc.

## Verificação das réplicas
Antes de qualquer sumário, por máquina e por combinação impl × n (× func, signal ou image):
- gráfico de sequência (`ns_per_op` contra `run_order`): esperado plano, sem deriva e com dispersão constante;
- lag plot (valor i contra valor i+1): esperado sem estrutura, o que indica independência;
- histograma em densidade e QQ-plot normal: forma da distribuição. Vários modos indicam um fator oculto e
  precisam de explicação antes de seguir.

Deriva, estrutura no lag ou multimodalidade são registradas no caderno com a explicação ou a ação tomada.

Na campanha memory as respostas são contagens determinísticas do callgrind: no lugar da verificação das
réplicas, a análise confere que as duas réplicas dão as mesmas contagens, e os resultados vêm sem IC.

## Pré-processamento
Nada é removido por padrão. Qualquer exclusão é um `filter()` com o critério escrito no código ao lado e a
contagem de linhas removidas por estrato impressa no documento. O warm-up já é descartado pelo driver.

## Sumário
- Por máquina × combinação: n, média, desvio-padrão (`sd`, com n − 1), coeficiente de variação e IC 95% da
  média = média ± qt(0.975, n − 1) · sd / √n (`ci_mean()`).
- O índice central é a média, porque tem IC direto e tempos se somam; a mediana aparece só como descrição
  complementar. Nenhuma média é reportada sem o IC.
- Grava `data/derived/<campanha>/summary.csv`.
- Em piloto, calcula r_nec por estrato (fórmula da skill `experiment-design`) e grava
  `data/derived/<campanha>/replications.csv`.

## Comparações
- Cada implementação contra a libm, por máquina × N (× func, signal ou image): IC 95% da diferença de médias por
  Welch (`t.test(x, y, var.equal = FALSE)$conf.int`). Só se afirma diferença quando o IC não contém 0; caso
  contrário, as duas são indistinguíveis.
- Os resultados principais ficam em unidades absolutas (ns por chamada, ns por DCT, erro).
- Speedup em relação à libm, com a base declarada no texto e no eixo: S = média(libm) / média(impl) por estrato,
  com IC 95% por bootstrap percentil (10 000 reamostras, independentes em cada grupo, semente fixa no documento).
  Entre estratos, o resumo é a média geométrica dos S. Nunca média aritmética de razões, nem razão calculada
  sobre valores já normalizados.
- Toda análise é feita primeiro por estrato (máquina × N × func, signal ou image). Afirmação agregada só quando a
  direção do efeito é a mesma em todos os estratos, para evitar o paradoxo de Simpson.

## Interpretação
- Efeito de implementação dentro da mesma máquina vem de experimento aleatorizado e pode ser afirmado como
  causal.
- Diferença entre máquinas é associação, porque a arquitetura está confundida com SO, compilador e libm. O
  texto diz "na máquina x86_64-linux…", nunca "x86 é…".
- O texto diz quais hipóteses foram refutadas e quais sobreviveram; resultado nulo também entra.
- Todo número citado no relatório é exportado por `write_values_tex()` para
  `report/generated/values-<campanha>.tex`.
