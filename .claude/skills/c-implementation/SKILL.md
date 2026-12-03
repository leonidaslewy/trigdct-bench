---
name: c-implementation
description: Padrão do código C11 do trigdct-bench — layout de src/c, as seis implementações de seno/cosseno, redução de argumento própria de cada implementação, DCT-II/DCT-III em 1D e 2D, driver `build/bench`, testes `make check`, flags de compilação e Makefile. Use sempre que for escrever, revisar ou alterar qualquer arquivo em src/c, adicionar ou mudar uma implementação trigonométrica, mexer no driver de benchmark, nas flags ou no `make check`.
---

# Código C

## Layout
- `src/c/trig.h`: `typedef double (*trig_fn)(double);`, a `struct trig_impl {name, sin, cos, tol_abs}` e o
  registro.
- `src/c/trig/<impl>.c`: uma implementação por arquivo, com `sin` e `cos` `static` e uma única definição
  exportada, `const struct trig_impl trig_impl_<impl>`, ao lado do comentário que deduz o `tol_abs`.
- `src/c/trig/cody_waite.h`: redução por π/2 de Cody–Waite, para as implementações cujo núcleo trabalha em
  [−π/4, π/4].
- `src/c/trig/tables.h`: constantes, coeficientes e tabelas, gerado por `src/r/coefficients.R` em 256 bits e
  versionado; o make o regenera quando o script muda.
- O CORDIC continua no código e no `make check` para os pilotos serem reproduzíveis, mas não entra nos designs
  desde 2026-12-03 (skill `experiment-design`).
- `src/c/registry.c`: `trig_registry[]`, ponteiros para as seis implementações na ordem libm, taylor, cordic,
  lut, bhaskara, minimax, e `trig_find()`.
- `src/c/dct.c`: `dct_angle()`, `dct2()` (DCT-II ortonormal), `dct3()` (inversa ortonormal), `dct2_2d()`,
  `dct3_2d()` (um bloco N × N) e `image_roundtrip()` (a imagem em blocos).
- `src/c/io.c`: leitura de `data/inputs/` e `data/reference/` (números com `strtod`, exato), PGM e PPM.
- `src/c/accuracy.c`: métricas dos modos acc-trig, acc-dct, acc-image e acc-color (com a conversão RGB ↔ YCbCr),
  usadas pelo driver e pelo check.
- `src/c/bench.c`: driver. `src/c/check.c`: testes de correção.

## Compilação
- `CC = clang` (o do ambiente Nix); `CPPFLAGS = -D_DEFAULT_SOURCE`; `CFLAGS = -std=c11 -O2 -ffp-contract=off -Wall -Wextra -Werror`;
  `LDLIBS = -lm`; binários em `build/`. As flags são idênticas nas duas máquinas e para todas as implementações.
- `-D_DEFAULT_SOURCE` libera na glibc as declarações POSIX e XSI que o modo estrito do C11 esconde
  (`clock_gettime`, `CLOCK_MONOTONIC_RAW`, `M_PI`); no macOS não tem efeito. Nenhum arquivo-fonte define macros
  de seleção de recursos (`_GNU_SOURCE`, `_POSIX_C_SOURCE` e afins).
- Sem `-march`, `-mtune`, `-ffast-math` ou `-funroll-loops`. `-ffp-contract=off` impede o compilador de fundir
  multiplicação e soma em FMA de modo diferente em cada arquitetura; sem isso, diferenças de erro entre
  máquinas poderiam vir do compilador e não das implementações.

## Implementações
- Cada arquivo começa com um comentário com: método, parâmetros (grau, iterações ou tamanho de tabela),
  redução de argumento, domínio do núcleo e `tol_abs` (erro absoluto máximo esperado). O mesmo `tol_abs` vai
  no registro.
- libm: chama `sin` e `cos` de `<math.h>`, sem nada em volta.
- As outras cinco fazem a própria redução de argumento, a que o seu método pede, e usam a versão ideal do
  método: parâmetros escolhidos para o menor erro que ele alcança em double. A redução faz parte do algoritmo
  medido; erro ou custo alto em ângulos grandes é resultado e entra nos prós e contras de cada implementação.
- Coeficientes, tabelas e constantes ficam no código-fonte como literais; quando precisam ser calculados, um
  script em `src/r/` gera o arquivo `.h`, que é versionado. Nada é aproximado com a libm em tempo de execução,
  para que as duas máquinas usem exatamente os mesmos valores; funções exatas por definição (`nearbyint`,
  `floor`, `fabs`, `frexp`, `ldexp`, `sqrt`) podem ser usadas.
- Sem estado global mutável, sem alocação, sem threads e sem aleatoriedade.

## DCT
- X_k = α_k · Σ_{n=0}^{N−1} x_n · cos(θ(n,k)), com α_0 = √(1/N) e α_k = √(2/N) para k > 0.
- `dct_angle(n, k, N)` devolve `M_PI * (2*n + 1) * k / (2.0 * N)`, avaliado nessa ordem; é a mesma expressão
  usada para gerar a referência.
- Somatório direto: laço externo em k, interno em n, acumulação em `double` em ordem crescente de n.
- `dct3()` é a inversa ortonormal com a mesma implementação trigonométrica, usada só para medir o erro de
  reconstrução.
- `dct2_2d()` e `dct3_2d()` dividem a imagem em blocos N × N, como o JPEG, e em cada bloco aplicam a versão 1D
  às N linhas e depois às N colunas, em ordem crescente. Quando N não divide a largura ou a altura, a imagem é
  completada repetindo a última linha e a última coluna, como no JPEG, e as métricas usam só os pixels reais.
- Toda chamada trigonométrica, inclusive da libm, passa por `trig_fn`, para que o custo da chamada seja igual
  entre implementações.

## Driver `build/bench`
- Argumentos: `--mode <micro|dct|acc-trig|acc-dct|acc-image|acc-color> --impl <impl> [--func <sin|cos>]
  --n <N> [--signal <sinal>] [--image <imagem> [--resolution <480p|720p>] --image-out <arquivo>]
  [--inner <K>] [--warmup <W>]`. Executado a partir da raiz do repositório.
- micro: a região cronometrada percorre `inner` vezes o multiconjunto de ângulos da DCT de tamanho N, gerado
  com `dct_angle()` em um vetor antes da medição. dct: a região executa `inner` DCTs sobre o sinal pedido.
- A região roda `warmup` vezes sem medição e depois uma vez medida.
- Tempo com `clock_gettime(CLOCK_MONOTONIC_RAW)`. No início, o driver mede `timer_res_ns` (`clock_getres`) e
  `timer_overhead_ns` (mediana de 1001 diferenças entre chamadas consecutivas).
- Os resultados de cada chamada são acumulados em um checksum impresso na saída, para o compilador não
  eliminar o trabalho.
- Saída no stdout: uma linha de cabeçalho e uma de dados em CSV, reais com `%.17g`:
  - micro e dct: `mode,impl,func,n,signal,inner,warmup,elapsed_ns,ops,ns_per_op,checksum,timer_res_ns,timer_overhead_ns`
    (ops = inner·N² em micro, inner em dct);
  - acc-trig: `mode,impl,func,n,n_points,max_abs_err,rms_abs_err,max_ulp_err,n_nonfinite,n_over_tol`;
  - acc-dct: `mode,impl,n,signal,rel_l2_err,max_abs_err,recon_rel_l2_err,parseval_rel_err,n_nonfinite`.
  - acc-image: `mode,impl,n,image,resolution,psnr_db,max_abs_err,n_changed_pixels,n_nonfinite`;
  - acc-color: `mode,impl,n,image,n_pixels,psnr_db,psnr_y_db,max_abs_err,n_changed_pixels,n_nonfinite,
    color_only_max_abs_err,color_only_changed_pixels,n_diff_clamped` (sem `--resolution`: a foto tem o próprio
    tamanho).
- Em acc-image, o driver grava a imagem reconstruída, round(x̂) limitado a [0, 255], em `--image-out`, como PGM
  binário de 8 bits; o runner passa `runs/<run_order>_image.pgm` e a comprime com gzip depois da execução.
- Em acc-color, o driver grava a diferença round(x̂) − x + 128, limitada a [0, 255], como PPM binário em
  `--image-out` (o runner passa `runs/<run_order>_diff.ppm` e a comprime). Quase todas as implementações não
  mudam nenhum pixel, então a diferença comprime para cerca de 1 KB, enquanto a reconstrução de uma foto teria
  quase 1 MB. A reconstrução é x + diferença − 128, exata quando `n_diff_clamped` = 0.
- Fórmulas dos erros: skill `numerical-accuracy`.
- Erro de uso ou de leitura vai para o stderr com código de saída diferente de 0; nunca se imprime resultado
  parcial no stdout.

## `make check`
Bloqueia campanhas: o runner o executa antes de tudo.
- Os ângulos distintos gerados por `dct_angle()` são bit a bit iguais aos de `data/reference/trig_n<N>.csv`.
- Para cada implementação, função e N: `max_abs_err ≤ tol_abs` e `n_nonfinite = 0`.
- DCT com libm, para todo sinal e N: `rel_l2_err ≤ 1e-11`, `parseval_rel_err ≤ 1e-11` e
  `recon_rel_l2_err ≤ 1e-11`.
- DCT 2D com libm, para toda imagem, resolução e N: `psnr_db ≥ 200` e `n_changed_pixels = 0`.
- Fotos com libm (todas com N = 8; a primeira em ordem alfabética também com N = 64 e 256, porque todas em
  todo N levariam minutos): `psnr_db ≥ 200`, `psnr_y_db ≥ 200`, `n_changed_pixels = 0`,
  `color_only_max_abs_err ≤ 1e-9` e `color_only_changed_pixels = 0`.
- Saída: uma linha por teste com PASS ou FAIL; código de saída diferente de 0 se algum falhar.
