---
name: report-writing
description: Padrão do relatório final do trigdct-bench (LaTeX acmart, template sample-acmsmall, em português) — arquivos, estrutura das seções ligada aos critérios de avaliação, figuras e números gerados pela análise, limitações obrigatórias, recomendações, declaração de reprodutibilidade e seção de uso de IA. Use sempre que for escrever, revisar ou compilar o relatório ou qualquer seção dele, mexer na bibliografia, ou decidir o que entra no texto final.
---

# Relatório

## Arquivos
- `report/template/`: o ACM Primary Article Template baixado da URL da especificação (acmart 2.22; a URL não
  serve mais a 2.14), sem alterações e sem os PDFs, o `samples.zip` e os arquivos do git do pacote. `make report`
  usa a classe e o `ACM-Reference-Format.bst` dele, antes dos do TeX Live (caderno, 2026-12-12/02_acm-template.qmd).
- `report/main.tex`: estrutura do `sample-acmsmall.tex`, com `\documentclass[acmsmall,nonacm]{acmart}` e
  `\usepackage[brazilian]{babel}`.
- `report/references.bib`, com `\bibliographystyle{ACM-Reference-Format}`.
- `report/generated/`: macros (`values-<campanha>.tex`, uma por campanha) e tabelas (`tab-<nome>.tex`) geradas pela análise; nunca editadas à
  mão.
- `make report` compila com latexmk e grava `build/report/main.pdf`.

## Estrutura
| Seção | Conteúdo | Critério |
|---|---|---|
| Resumo | pergunta, método, principais resultados com números | RELAT |
| 1 Introdução | contexto, pergunta de pesquisa, hipóteses, trabalhos relacionados | REV |
| 2 Metodologia | implementações e DCT; máquinas, SO, compilador, flags e libm; técnica de medição; métricas; carga; projeto experimental; plano de análise | DESC, DOE, BOAS |
| 3 Resultados | figuras e tabelas com IC, por estrato | RESUL, ARTE, STAT |
| 4 Discussão | interpretação, validação, hipóteses refutadas e sobreviventes, limitações | DISC |
| 5 Conclusões e recomendações | qual implementação usar para cada orçamento de erro e de tempo, por máquina, e as implicações práticas | CONCL |
| 6 Reprodutibilidade | commit, sequência de comandos `make`, onde estão dados e cadernos | REPRO, LIT |
| 7 Uso de ferramentas de IA | os seis itens da seção 5.3, a partir de `notebook/ai-log.md` | 5.3 |
| Referências | | FORM |

## Regras
- Figuras entram por `\includegraphics{../results/figures/<name>.pdf}`. Toda figura é citada no texto
  (`Figura~\ref{...}`) e comentada; a legenda é autocontida.
- Todo número de resultado no texto vem de uma macro de `report/generated/values-<campanha>.tex`; nada é digitado à mão.
- Toda tabela de resultado é gerada pela análise em `report/generated/tab-<nome>.tex`.
- A Discussão declara: uma máquina por arquitetura, com arquitetura confundida com SO, compilador e libm; nenhum
  controle de CPU (frequência, turbo, SMT, afinidade); validade restrita às máquinas e versões usadas; a LUT
  tem 4096 intervalos por quadrante, múltiplo de todo N, então nos ângulos da DCT não interpola: o erro medido é
  o arredondamento da redução, não o do método em ângulos quaisquer (1,8e-8), e o tempo inclui a interpolação.
- As recomendações são concretas e condicionadas aos dados: implementação × N × máquina × orçamento de erro.
- Texto técnico-científico, claro e conciso, em frases curtas, com o vocabulário de projeto experimental da
  skill `experiment-design`.
- Nada produzido com ajuda de IA entra sem validação humana registrada; a seção 7 declara quais trechos, códigos
  e resultados tiveram ajuda de IA, total ou parcial.
