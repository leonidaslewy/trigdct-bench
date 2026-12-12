---
name: experiment-design
description: Padrão de projeto experimental (DoE) do trigdct-bench — sistema e desfechos, respostas, parâmetros, fatores e níveis, carga de trabalho, réplicas, aleatorização e geração do CSV de design com DoE.base. Use sempre que for planejar, criar ou alterar uma campanha (micro, dct, accuracy ou counters), definir ou mudar fatores, níveis, respostas ou número de réplicas, rodar `make design` ou escrever `src/r/design-*.R`, mesmo que o pedido não fale em "DoE" ou "projeto experimental".
---

# Projeto experimental

O critério DOE da especificação avalia o código que gera o projeto experimental. Por isso todo experimento
nasce de um CSV gerado por script R com semente fixa, e nada é executado fora de um design.

## Vocabulário
Usar estes termos no caderno, nas análises e no relatório:
- Resposta: grandeza observada.
- Fator: parâmetro variado de propósito. Nível: valor de um fator.
- Fator primário: efeito que se quer quantificar. Fator secundário: afeta o desempenho, fica fixo e é registrado.
- Réplica: repetição independente de uma combinação de níveis.
- Interação: o efeito de um fator depende do nível de outro.
- Design: a lista de execuções (combinações × réplicas) na ordem em que serão executadas.

## Sistema e desfechos
- Sistema sob teste: a DCT-II ortonormal por somatório direto (macro) chamando uma implementação de seno e
  cosseno (micro).
- Serviços: calcular sin/cos de um ângulo; calcular a DCT de um bloco.
- Desfechos de cada serviço: correto (erro ≤ `tol_abs` da implementação), incorreto (erro > `tol_abs`) e
  falha (saída NaN ou infinita). A campanha accuracy mede os três.

## Respostas
Todas são do tipo "menor é melhor".

| Resposta | Unidade | Campanha |
|---|---|---|
| `ns_per_op`, com op = uma chamada de sin/cos | ns | timing (modo micro) |
| `ns_per_op`, com op = uma DCT | ns | timing (modo dct) |
| `max_abs_err`, `rms_abs_err`, `max_ulp_err` | adimensional, adimensional, ULP | accuracy (trig) |
| `rel_l2_err`, `max_abs_err`, `recon_rel_l2_err`, `parseval_rel_err` | adimensional | accuracy (dct) |
| `n_nonfinite`, `n_over_tol` | contagem | accuracy |
| `cycles`, `instructions`, `branch_misses`, `l1d_loads`, `l1d_load_misses` | contagem | counters |
| linhas de código e linhas de dados tocadas pela implementação (linhas de 64 B) | contagem | memory |
| tamanho estático de código e de dados constantes da implementação | B | memory |

As definições exatas dos erros estão na skill `numerical-accuracy`.

## Parâmetros
- Do sistema, fixos e registrados em toda campanha: máquina, SO, compilador e versão, flags, libm.
- Da carga: N, sinal, imagem, resolução, conjunto de ângulos, `inner` (repetições dentro da região cronometrada), `warmup`.

## Fatores e níveis
| Fator | Níveis | Campanhas |
|---|---|---|
| `impl` | libm, taylor, lut, bhaskara, minimax (`impls` em `design-common.R`) | todas |
| `n` | 8, 64, 256 | todas |
| `func` | sin, cos | timing, counters e memory (micro), accuracy (trig) |
| `signal` | impulse, sine, noise | timing (dct), accuracy (dct); counters e memory só com noise |
| `image` | gradient, checker, disk | accuracy (image) |
| `image` (fotos) | nomes em `data/inputs/photos/photos.csv` | accuracy (color) |
| `resolution` | 480p, 720p | accuracy (image) |

- O CORDIC saiu das campanhas em 2026-12-03 (caderno, `04_drop-cordic.qmd`): estava só nos pilotos, que usam
  `impls_pilot` (seis implementações) e continuam reproduzíveis.
- A máquina não é coluna do design: o mesmo CSV roda inteiro em cada máquina.
- Ideias de campanhas futuras ficam em `notebook/campaign-ideas.md`; ao planejar uma campanha, consultar esse
  arquivo e tirar dele a ideia que virou plano.
- Mudar fator ou nível exige, antes de gerar o design, uma entrada de decisão no caderno e a atualização
  desta skill.

## Carga de trabalho
- O micro-benchmark percorre exatamente o multiconjunto de ângulos θ(n,k) = π(2n+1)k/(2N), n,k ∈ [0,N), na
  ordem em que a DCT os usa. Assim o micro mede a mesma carga que a DCT impõe à função trigonométrica.
- Os sinais e as imagens vêm de `data/inputs/` e são os mesmos nas duas máquinas.

## Comparação justa
- Todas as implementações usam as mesmas flags, são chamadas pelo mesmo tipo de ponteiro de função e recebem
  as mesmas entradas.
- A libm é a referência e não recebe tratamento pior; nenhuma implementação recebe otimização que as outras
  não recebem.

## Réplicas e aleatorização
- Cada linha do design é uma execução independente do binário (processo novo). Repetições dentro de um mesmo
  processo não contam como réplicas.
- A ordem de execução é a ordem do CSV, aleatorizada pelo `fac.design`; o runner nunca reordena e nenhuma
  implementação roda em bloco seguido.
- timing: pilotos micro e dct com R = 10. Do piloto, para cada estrato (máquina × combinação),
  r_nec = ⌈(qt(0.975, 9) · sd / (0.02 · média))²⌉; a campanha definitiva usa R = máximo dos r_nec, limitado a
  [10, 50]. O cálculo vai para o caderno.
- accuracy: R = 1, porque a resposta é determinística para o mesmo binário e as mesmas entradas.
- counters: R = 5, com `inner` em dois níveis (o calibrado e o dobro) e a dct só com o sinal noise, porque o
  sinal não muda o tempo (H6); `src/r/design-counters.R`.
- memory: R = 2, `inner` = 1 e `warmup` = 0. Sob o valgrind a execução é determinística, a não ser pela posição
  da pilha, e uma passada pelos ângulos já toca todas as linhas; a segunda réplica confere a repetibilidade
  (caderno, `2026-12-11/01_memory-method.qmd`); `src/r/design-memory.R`.

## Geração do design
- Script `src/r/design-<tipo>.R`, chamado por `make design TYPE=<tipo> R=<R>`.
- Usa `DoE.base::fac.design(factor.names = list(...), replications = R, randomize = TRUE, seed = <semente>)`.
  A semente é um inteiro fixo declarado na primeira linha de código e gravado na coluna `design_seed`.
- Modos por tipo de campanha: timing → `micro` (impl × func × n) e `dct` (impl × n × signal), um `fac.design`
  por modo, embaralhados juntos dentro de cada réplica com a mesma semente (o `fac.design` não aceita um fator
  único que junte os modos), para os dois modos verem o mesmo estado da máquina; micro → `micro` e dct → `dct`
  só nos pilotos de 2026-11-08; accuracy → `acc-trig` (impl × func × n), `acc-dct`
  (impl × n × signal), `acc-image` (impl × n × image × resolution) e `acc-color` (impl × n × image, com as
  fotos de `photos.csv` no momento da geração), quatro `fac.design` empilhados;
  counters e memory → `micro` e `dct` (só noise), embaralhados juntos como na timing.
- Colunas do CSV, nesta ordem: `run_order, mode, impl, func, n, signal, image, resolution, replicate, inner,
  warmup, env_pad, design_seed`.
  - `run_order`: 1 até o número de linhas, na ordem de execução.
  - `replicate`: índice da réplica.
  - Colunas que não se aplicam ao modo ficam vazias.
  - `warmup` = 3 (0 na memory). `inner` é calibrado no piloto para a região cronometrada da implementação mais rápida durar
    pelo menos 10 ms; é o mesmo para todas as implementações do mesmo modo e N.
  - `env_pad`: inteiro uniforme em [0, 4095] sorteado com a mesma semente. O runner cria uma variável de
    ambiente com esse tamanho, o que aleatoriza o alinhamento da pilha entre execuções.
- Saída: `data/designs/<AAAA-MM-DD>_<tipo>-r<R>.csv`, escrita com `readr::write_csv`. O CSV é commitado antes
  da execução e nunca editado.
