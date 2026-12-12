---
name: figures
description: Padrão de gráficos do trigdct-bench em ggplot2 — tema, cores e formas fixas por implementação, tipos de gráfico permitidos, eixos e unidades, IC obrigatório, salvamento em results/figures e a checklist que toda figura do relatório ou dos slides tem de passar. Use sempre que for criar, alterar ou revisar qualquer gráfico, figura ou visualização, inclusive exploratória, ou escolher como apresentar um resultado visualmente.
---

# Figuras

## Base
- ggplot2 com `theme_project()` de `src/r/common.R`: `theme_bw(base_size = 9)`, grade principal clara, sem grade
  secundária, legenda embaixo quando houver.
- Cores e formas fixas por implementação, iguais em todas as figuras. A paleta Okabe–Ito sem o verde é legível
  por daltônicos e em projetor; cor e forma juntas mantêm a figura legível em preto e branco.

| impl | nome na figura | cor | forma (`shape`) |
|---|---|---|---|
| libm | libm | `#000000` | 16, círculo cheio |
| taylor | Taylor | `#E69F00` | 17, triângulo cheio |
| cordic | CORDIC | `#56B4E9` | 15, quadrado cheio |
| lut | LUT | `#0072B2` | 18, losango cheio |
| bhaskara | Bhaskara | `#D55E00` | 4, x |
| minimax | Minimax | `#CC79A7` | 8, asterisco |

- O nome da implementação aparece escrito na figura sempre que possível, e a cor e a forma só reforçam:
  - eixo categórico: nomes no eixo, sem legenda;
  - curvas: nome no fim de cada linha (`geom_text` com `hjust = 0` e margem direita ampliada);
  - dispersão: nome ao lado de cada ponto com `ggrepel::geom_text_repel`;
  - imagens e painéis: nome no título do painel.
  Legenda só quando os nomes não cabem sem sobreposição; nesse caso, uma única legenda embaixo.
- Os nomes vêm de `impl_labels` em `src/r/common.R`, um vetor nomeado com a coluna "nome na figura"; nenhum
  script escreve o nome de uma implementação à mão.

- Máquinas em facetas, rotuladas "x86-64 (Linux)" e "ARM64 (macOS)"; nunca como cor.
- Textos da figura em português.

## Tipos de gráfico
- Grandeza em escala linear por implementação (eixo x categórico): colunas começando em zero, com barras de IC
  95%, sem linhas ligando categorias.
- Grandeza em escala log por implementação (erros): pontos com barras de IC, porque coluna em eixo log não tem
  base.
- N é discreto (8, 64, 256): nunca linhas ligando níveis de N. Tempo por implementação e N: colunas a partir de
  zero com IC 95%, um painel por N com escala própria (`facet_wrap(~n, scales = "free_y")`). Erro (escala log)
  por N: pontos com IC, sem linhas.
- Trade-off tempo × erro: dispersão com um ponto por implementação e estrato, eixo de erro em log10.
- Verificação das réplicas: gráfico de sequência, lag plot, histograma em densidade e QQ-plot.
- Imagens (campanha accuracy): grade com `geom_raster` em tons de cinza, por resolução e N; a primeira coluna é
  a original e as demais, uma por implementação, a imagem reconstruída, com o PSNR (dB) e `n_changed_pixels` no
  título do painel. Abaixo de cada uma, os pixels alterados em vermelho sobre a original esmaecida. Nos slides,
  um recorte ampliado de uma borda, onde os erros aparecem primeiro.
- Fotos coloridas (acc-color): a mesma grade, com `geom_raster` e `fill = rgb(r, g, b, maxColorValue = 255)` e
  `scale_fill_identity()`; os pixels alterados em vermelho sobre a foto em cinza esmaecida. Nos slides, as
  implementações que não alteram nenhum pixel em nenhum N ficam numa coluna só, com o menor PSNR delas, e outra
  figura põe lado a lado a foto original e a reconstrução de Bhaskara com N = 256, em cor (10 × 3,7 pol, para as
  duas fotos ocuparem a largura do slide).
- Barras de contagem ou proporção começam em zero.
- Proibidos: pizza, 3D, dois eixos y, eixo quebrado, mais de 6 curvas por painel, mais de 10 barras por painel.

## Eixos, escalas e dados
- Rótulo de eixo = grandeza (unidade): "Tempo por chamada (ns)", "Tempo por DCT (µs)", "Erro absoluto máximo",
  "Erro (ULP)", "N (pontos)", "Speedup em relação à libm".
- Tempo em escala linear a partir de zero. Escala log10 só quando os valores cobrem mais de duas ordens de
  grandeza, com a justificativa escrita na legenda da figura.
- Toda média aparece com IC 95%. Com até 50 observações por grupo, os pontos brutos aparecem ao fundo
  (alpha 0,3, jitter só horizontal).

## Salvamento
- `save_fig(plot, name, width_in, height_in)` grava `results/figures/<name>.pdf` (cairo_pdf) e
  `results/figures/<name>.png` (300 dpi).
- `name` = `fig-<campanha>-<tema>`.
- Largura 5,48 pol (largura de texto do acmsmall) para o relatório; 10 × 5,6 pol para slides 16:9.
- Sem título dentro da imagem: o título é a legenda (caption) no LaTeX ou no Quarto, autocontida — o que é
  mostrado, quais máquinas, qual estatística, quantas execuções.

## Checklist
Toda figura que vai para o relatório ou para os slides passa por esta lista antes de entrar.
- Leitor: está claro quem lê e o que deve concluir; foram feitas pelo menos duas representações e escolhida a
  que mostra mais com menos.
- Dados: tipo de gráfico adequado à natureza do dado; interpolações e linhas fazem sentido; pontos suficientes;
  método de construção de cada curva explícito; IC mostrado; classes do histograma adequadas e em
  probabilidade.
- Objetos gráficos: legível em tela, em papel P&B e no projetor; sem cores parecidas nem verde; eixos
  identificados; escalas e unidades explícitas; curvas se cruzam sem ambiguidade; a grade ajuda a ler.
- Anotações: eixos rotulados por grandezas, com rótulos autocontidos e unidades; orientação esquerda→direita e
  baixo→cima; origem em (0, 0) ou justificada; eixos sem buracos; barras em ordem clássica (alfabética,
  temporal ou do melhor para o pior); cada curva e cada barra identificada.
- Informação: curvas na mesma escala; no máximo 6 curvas; curvas a comparar no mesmo gráfico; nenhuma curva ou
  objeto pode ser removido sem perda; médias com barras de erro.
- Contexto: símbolos definidos no texto; a figura mostra mais do que outra representação mostraria; legenda
  autocontida; figura citada e comentada no texto; aparência limpa.
