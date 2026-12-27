# Bioinformática e DOHaD: estresse pré-natal e transcriptoma da placenta

Reanálise reprodutível, em R e Quarto, de dados públicos de RNA-Seq de placenta de camundongo. A pergunta central é como o estresse materno durante a gestação altera a expressão gênica da placenta e se essa resposta difere entre fêmeas e machos.

O projeto foi desenvolvido no Programa de Pós-Graduação em Bioquímica (PPGBioq) da UFRGS, no âmbito das Origens Desenvolvimentistas da Saúde e da Doença (*DOHaD — Developmental Origins of Health and Disease*), durante a disciplina *Tópicos Especiais: Bioinformática Aplicada aos Estudos das Origens Desenvolvimentistas da Saúde e da Doença (DOHaD)*.

## Dados

|  |  |
|------------------------------------|------------------------------------|
| **Acesso no GEO** | [GSE287771](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE287771) |
| **Estudo original** | [Maurer et al., 2025](https://doi.org/10.1016/j.jpsychires.2024.12.048) |
| **Organismo e tecido** | *Mus musculus*, placenta no dia embrionário 13 (E13) |
| **Exposição** | Estresse por contenção em fêmeas prenhes |
| **Amostras** | 24, com 6 por combinação de sexo e tratamento |

A exposição ocorre na mãe, portanto a unidade experimental é a ninhada, e irmãos não são réplicas independentes. O GEO não informa a ninhada de cada amostra: neste projeto, ela é inferida pelo prefixo do nome da biblioteca.

## Etapas da análise

- [x] Download das contagens e dos valores de TPM
- [x] Validação das matrizes e conferência dos metadados com o GEO
- [x] Conferência do sexo das amostras pela expressão de *Ddx3y*
- [x] Filtro de genes de baixa expressão
- [x] Análise de componentes principais (PCA) e interpretação dos componentes
- [x] Expressão diferencial (DESeq2 e limma-voom) e verificação com rótulos embaralhados
- [x] Enriquecimento funcional (GO)
- [ ] Enriquecimento de vias (KEGG)
- [ ] Rede de associação entre proteínas (STRING) e genes centrais
- [ ] Predição de microRNAs reguladores

## Expressão diferencial

Comparamos estresse e controle dentro de cada sexo com o DESeq2, a partir das contagens brutas. Cada contraste tem dois modelos: sem ajuste e com ajuste pela composição do tecido (escores de decídua e de saco vitelino). Um gene é considerado diferencialmente expresso (DEG) com padj < 0,05 e |log2FC| ≥ 1.

| Contraste | Modelo | DEGs | UP | DOWN |
|-----------|------------|-----:|---:|-----:|
| Fêmeas | Sem ajuste | 4 | 0 | 4 |
| Fêmeas | Com ajuste | 6 | 2 | 4 |
| Machos | Sem ajuste | 1 | 0 | 1 |
| Machos | Com ajuste | 5 | 2 | 3 |

UP: mais expresso no estresse. DOWN: menos expresso.

- **A evidência de efeito do estresse é fraca.** Com os rótulos de tratamento embaralhados, é comum encontrar tantos DEGs quanto com os grupos reais.
- **Três genes são DEGs nos dois modelos, todos nas fêmeas:** *Fggy*, *Rps27* e *Rps3a2*. *Fggy* é o mais consistente. *Rps3a2* parece refletir diferenças entre ninhadas, e não o tratamento.
- **Os sexos juntos e a interação sexo × estresse**, analisados com limma-voom e a ninhada como bloco, não tiveram nenhum DEG.

O relatório traz as listas completas, o volcano plot, o heatmap e os pontos que pedem cautela na interpretação.

## Como reproduzir

Você precisa do [R](https://www.r-project.org/), do [Quarto](https://quarto.org/) e de acesso à internet. Na raiz do repositório, execute:

``` bash
quarto render main.qmd
```

O resultado é o arquivo `main.html`, que pode ser aberto em qualquer navegador. As tabelas completas da expressão diferencial, com todos os genes, são salvas em CSV na pasta `resultados/`.

Na primeira execução, [`includes/packages.R`](includes/packages.R) instala os pacotes que faltam, vindos do CRAN, do Bioconductor e do GitHub, e o relatório baixa os dados do GEO para `data/raw/`. Por isso, ela demora mais que as seguintes.

O teste com rótulos embaralhados leva alguns minutos, por isso o resultado já está salvo em `includes/permutacao_deg.csv`. Se você mudar o filtro, os modelos ou o critério de DEG, apague esse arquivo e renderize de novo para recalcular.

## Estrutura

``` text
├── main.qmd                    # Relatório: texto, código e figuras
├── main.html                   # Relatório renderizado
├── references.bib              # Referências bibliográficas
├── docker/Dockerfile           # Ambiente com R, Quarto e os pacotes
├── includes/packages.R         # Instalação e carga dos pacotes
├── includes/permutacao_deg.R   # Teste com rótulos embaralhados
├── includes/permutacao_deg.csv # Resultado salvo do teste
├── data/                       # Dados locais, fora do Git
├── resultados/                 # Tabelas de DEG em CSV, geradas no render, fora do Git
└── .github/workflows/main.yml  # Renderização e publicação no GitHub Pages
```

A cada push na branch `main`, o workflow renderiza o relatório e o publica no GitHub Pages.

## Autoria

- Eduarda Colchete, UFRGS
- Lincolm Aguiar, UFRGS ([ORCID](https://orcid.org/0000-0003-3750-7019))

## Referência dos dados

Ao usar os dados, cite o estudo original:

> Maurer SV, Hing BWQ, Lussier S, Radhakrishna S, Davis JLB, Abbott PW, Michaelson JJ, Stevens HE. Prenatal stress alters mouse offspring dorsal striatal development and placental function in sex-specific ways. *Journal of Psychiatric Research*. 2025;182:149-160. doi: [10.1016/j.jpsychires.2024.12.048](https://doi.org/10.1016/j.jpsychires.2024.12.048)
