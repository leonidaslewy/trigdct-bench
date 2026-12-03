---
name: numerical-accuracy
description: Padrão numérico do trigdct-bench — geração dos sinais e das imagens de entrada, verdade de referência em 256 bits com Rmpfr, definições exatas das métricas de erro (absoluto, RMS, ULP, L2 relativo, reconstrução, Parseval), desfechos e validação da precisão. Use sempre que for gerar ou mudar `data/inputs` ou `data/reference`, calcular, interpretar ou comparar erros numéricos, definir `tol_abs`, ou investigar resultados diferentes entre máquinas.
---

# Precisão numérica

## Entradas
`make inputs` executa `src/r/inputs.R` e grava `data/inputs/signals_n<N>.csv` (colunas `signal, index, value, seed`)
para N ∈ {8, 64, 256}. A semente 20261107 (`set.seed`) é declarada no topo do script.
- impulse: x_0 = 1 e x_n = 0 para n > 0.
- sine: x_n = sin(2π · 3 · n / N), três ciclos por bloco.
- noise: x_n ~ U(−1, 1) com `runif`, gerado na ordem N = 8, 64, 256.
- Imagens em tons de cinza, 8 bits, em `data/inputs/images/<image>-<resolution>.pgm` (PGM binário, P5),
  nas resoluções 720p (1280 × 720) e 480p (848 × 480): 16:9 e múltiplos de 16, como o JPEG exige. Com W × H a
  resolução e r ∈ [0, H), c ∈ [0, W):
  - gradient: v = ⌊255 · (r / (H − 1) + c / (W − 1)) / 2 + 0,5⌋, rampa suave;
  - checker: tabuleiro de casas de 40 px, v = 255 se ⌊r/40⌋ + ⌊c/40⌋ for par e 0 se ímpar; bordas retas que não
    coincidem com os blocos de 8, 64 e 256;
  - disk: v = 255 se (r − (H − 1)/2)² + (c − (W − 1)/2)² ≤ (H/3)² e 0 fora, borda curva.

  As imagens dão a métrica visual dos slides: a imagem reconstruída por cada implementação.
- Fotos coloridas, 8 bits por canal, em `data/inputs/photos/<name>.ppm` (PPM binário, P6), geradas por
  `src/r/photos.R` a partir dos originais (PNG ou JPEG) em `data/inputs/photos/originals/`:
  - as 24 do Kodak Lossless True Color Image Suite (`make kodak`, 768 × 512 ou 512 × 768) e as do grupo;
  - cada original tem uma linha em `originals/sources.csv` (`file, source, url, license`); sem ela, o script
    para;
  - o R decodifica (pacotes `png` e `jpeg`, fixados pelo Nix), descarta o canal alfa e recusa imagem sem cor;
    o C nunca lê PNG nem JPEG;
  - as fotos ficam no tamanho original (o custo cresce com o número de pixels: cerca de 75 s por foto de
    768 × 512 somando implementações e N);
  - os PPM não são versionados, porque uma foto grande passa de 100 MB; `make inputs` os gera de novo a partir
    dos originais, que são versionados;
  - `data/inputs/photos/photos.csv`, versionado, lista as fotos (`name, file, width, height, original_md5,
    ppm_md5`) e é a lista que o design usa. Se um PPM gerado de novo tiver md5 diferente do versionado para o
    mesmo original, o script para: o decodificador mudou.

As entradas são geradas uma vez e versionadas; as duas máquinas leem os mesmos valores.

## Referência
`make reference` executa `src/r/reference.R` (Rmpfr, 256 bits de precisão) e grava:
- `data/reference/trig_n<N>.csv`, colunas `index, theta, sin_hi, sin_lo, cos_hi, cos_lo`. `theta` percorre os
  valores distintos de θ(n,k), avaliados em double com a mesma expressão do C (`pi * (2*n + 1) * k / (2 * N)`),
  em ordem crescente. hi = valor em 256 bits arredondado para double; lo = (valor − hi) arredondado para double.
  O par hi + lo tem cerca de 106 bits, mais que suficiente para medir o erro de um resultado double.
- `data/reference/dct_n<N>.csv`, colunas `signal, k, X_hi, X_lo`: DCT-II ortonormal das amostras (valores double
  exatos), com π, ângulos e cossenos em 256 bits; isto é, a DCT matemática das amostras.
A referência é gerada uma vez, versionada e nunca recalculada durante campanhas.

## Métricas
Calculadas em C nos modos acc-trig, acc-dct, acc-image e acc-color. Seja y* = hi + lo a referência e ŷ o resultado da implementação.
- Erro absoluto: e = |(ŷ − hi) − lo|.
- ulp(y*) = 2^(⌊log2 |hi|⌋ − 52) se |hi| ≥ 2^−1022, e 2^−1074 caso contrário. Erro em ULP: e / ulp(y*).
- Trigonométricas, sobre os ângulos distintos de cada N: `max_abs_err` = max e; `rms_abs_err` = √(média de e²);
  `max_ulp_err` = max e/ulp sobre os pontos com hi ≠ 0 (num zero exato, como sin 0, qualquer erro vale infinitas
  ULP); `n_nonfinite` = saídas NaN ou ±∞; `n_over_tol` = pontos com e > `tol_abs`.
- DCT, por sinal e N:
  - `rel_l2_err` = ‖X̂ − X*‖₂ / ‖X*‖₂;
  - `max_abs_err` = max_k |X̂_k − X*_k|;
  - `recon_rel_l2_err` = ‖dct3(dct2(x)) − x‖₂ / ‖x‖₂, com a mesma implementação nas duas transformadas;
  - `parseval_rel_err` = |‖X̂‖₂² − ‖x‖₂²| / ‖x‖₂²;
  - `n_nonfinite`.
- Imagens, por imagem, resolução e N, com x̂ = dct3_2d(dct2_2d(x)) em double, sobre os pixels reais:
  - `psnr_db` = 10 · log10(255² / MSE), com MSE a média de (x̂ − x)²; MSE = 0 dá `Inf`;
  - `max_abs_err` = max |x̂ − x|, em níveis de cinza;
  - `n_changed_pixels` = pixels em que round(x̂), limitado a [0, 255], difere de x: o erro que se vê;
  - `n_nonfinite`.
  As imagens não precisam de referência em 256 bits: a original é exata.
- Fotos coloridas (acc-color), por foto e N. Conversão RGB → YCbCr do JPEG (JFIF, pesos BT.601 Kr = 0,299 e
  Kb = 0,114), sem o deslocamento de +128 do croma, que só muda o coeficiente DC: Y = Kr·R + Kg·G + Kb·B,
  Cb = (B − Y) / (2(1 − Kb)), Cr = (R − Y) / (2(1 − Kr)); a volta é a inversa algébrica exata, em double. Cada
  plano passa por dct3_2d(dct2_2d(·)) em blocos N × N, sem subamostragem do croma nem quantização, e volta para
  RGB:
  - `psnr_db`, `max_abs_err` e `n_nonfinite` como nas imagens, sobre os valores R, G e B;
  - `psnr_y_db`: PSNR do plano Y, antes da volta para RGB;
  - `n_changed_pixels`: pixels com algum canal de round(x̂), limitado a [0, 255], diferente do original;
    `n_pixels` = largura × altura. As fotos têm tamanhos diferentes, então a comparação entre fotos usa a fração
    `n_changed_pixels / n_pixels`; `max_abs_err` tende a crescer com o número de pixels (é um máximo);
  - `color_only_max_abs_err` e `color_only_changed_pixels`: a mesma conversão sem a DCT, o piso de erro do
    método (cerca de 1e-13 níveis, nenhum pixel alterado);
  - `n_diff_clamped`: valores cuja diferença não coube na imagem de diferença (ver skill `c-implementation`).
- Desfecho de cada ponto: correto (e ≤ `tol_abs`), incorreto (e > `tol_abs`), falha (resultado não finito).

## Controles numéricos
- Flags fixas, ordem de operações fixa e constantes como literais (skill `c-implementation`); mesmas entradas e
  mesma referência nas duas máquinas; sementes fixas.
- A campanha accuracy roda uma vez por máquina (R = 1).

## Validação
Toda conclusão sobre precisão passa por duas verificações independentes:
- DCT com libm contra a referência: `rel_l2_err ≤ 1e-11` no `make check`. Acima disso é bug na DCT, não erro da
  libm.
- Limite teórico, para cada implementação, sinal e N:
  |X̂_k − X*_k| ≤ α_k · Σ_n |x_n| · max_abs_err(cos, N) + |X̂_k(libm) − X*_k|.
  Medição acima do limite é investigada e registrada no caderno antes de qualquer conclusão.
- Mesma implementação não-libm com erros diferentes entre as máquinas indica diferença de compilação (código,
  flags e entradas são os mesmos) e precisa de explicação. Na libm, a diferença é real: glibc contra a libm do
  macOS.
