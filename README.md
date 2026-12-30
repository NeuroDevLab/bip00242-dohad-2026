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
- [x] Enriquecimento de vias (KEGG)
- [x] Rede de associação entre proteínas (STRING)
- [x] Genes centrais da rede (hubs)
- [x] Predição de microRNAs reguladores
- [x] Resumo expandido da entrega, em PDF

## Expressão diferencial

Em todos os contrastes, um gene é considerado diferencialmente expresso (DEG) com padj < 0,05 e |log2FC| ≥ 1.

### Machos vs. fêmeas no estresse (contraste principal)

Comparamos os irmãos das 6 ninhadas do grupo estresse com o DESeq2, no modelo pareado `~ ninhada + sexo`. A análise de sensibilidade inclui os escores de decídua e de saco vitelino.

| Modelo | DEGs | UP | DOWN |
|--------------------|-----:|---:|-----:|
| Pareado | 54 | 51 | 3 |
| Pareado com ajuste | 4 | 2 | 2 |

UP: mais expresso nos machos. DOWN: menos expresso.

- **A maior parte dos DEGs pode refletir a decídua, e não o sexo.** Em 5 das 6 ninhadas, a amostra do macho tem mais decídua do que a da irmã, e nenhum gene é DEG nos dois modelos.
- **Os genes do cromossomo Y e o *Xist* não foram testados**, porque não constam no arquivo de contagens do GEO.
- **O contraste não testa a interação sexo × estresse.**

### Estresse vs. controle (análise complementar)

Comparamos estresse e controle dentro de cada sexo com o DESeq2, a partir das contagens brutas. Cada contraste tem dois modelos: sem ajuste e com ajuste pela composição do tecido (escores de decídua e de saco vitelino).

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
quarto render
```

O resultado são dois documentos: `main.html`, o relatório completo, que pode ser aberto em qualquer navegador, e `resumo.pdf`, o resumo expandido da entrega. Os metadados organizados, as tabelas de expressão diferencial, GO, KEGG, rede, hubs e microRNAs e as figuras em arquivos são salvos na pasta `resultados/`.

O resumo expandido não refaz a análise: ele lê as tabelas que o relatório escreve. Por isso, renderize o relatório antes, ou use `quarto render`, que já faz os dois na ordem certa.

Na primeira execução, [`includes/packages.R`](includes/packages.R) instala os pacotes que faltam, vindos do CRAN, do Bioconductor e do GitHub, e o relatório baixa os dados do GEO para `data/raw/`. Por isso, ela demora mais que as seguintes.

Os testes com rótulos embaralhados levam alguns minutos, por isso os resultados já estão salvos em `includes/permutacao_sexo.csv` e `includes/permutacao_deg.csv`. Se você mudar o filtro, os modelos ou o critério de DEG, apague esses arquivos e renderize de novo para recalcular.

A publicação usa um ambiente fixo: uma imagem Docker que fixa o R, o Quarto e os pacotes de CRAN e Bioconductor em um snapshot datado, publicada em registro privado e mantida fora deste repositório. Você não precisa dela para reproduzir a análise — as versões efetivas de cada pacote ficam registradas na seção *Session information*, ao final do relatório.

## Estrutura

``` text
├── main.qmd                    # Relatório: texto, código e figuras
├── main.html                   # Relatório renderizado (gerado, fora do git)
├── resumo.qmd                  # Resumo expandido da entrega
├── resumo.pdf                  # Resumo expandido renderizado (gerado, fora do git)
├── references.bib              # Referências bibliográficas
├── includes/packages.R         # Instalação e carga dos pacotes
├── includes/permutacao_sexo.R  # Teste com os sexos trocados dentro da ninhada
├── includes/permutacao_sexo.csv # Resultado salvo do teste
├── includes/permutacao_deg.R   # Teste com os tratamentos embaralhados
├── includes/permutacao_deg.csv # Resultado salvo do teste
├── includes/string_*           # Consulta ao STRING: script e rede salva
├── includes/hubs_cytoscape.*   # Grau dos hubs no Cytoscape: script e resultado salvo
├── includes/figuras.R          # Salva as figuras do relatório como arquivos PNG
├── includes/mirna*             # Consulta de microRNAs: script, resultado salvo e conferência dos artigos
├── data/                       # Dados locais, fora do Git
├── resultados/                 # Tabelas e redes geradas no render, fora do Git
├── _quarto.yml                 # Ordem de renderização dos dois documentos
└── .github/workflows/main.yml  # Renderização e publicação no GitHub Pages
```

A cada push na branch `main`, o workflow renderiza o relatório e o publica no GitHub Pages.

## Autoria

- Eduarda Colchete, UFRGS
- Lincolm Aguiar, UFRGS ([ORCID](https://orcid.org/0000-0003-3750-7019))

## Licenciamento

Duas licenças, porque código e texto são coisas diferentes.

**Código** — `includes/` e os chunks de R dos documentos — sob **Apache-2.0**
([LICENSE](LICENSE)), copyright 2026 BioAIQ LTDA, conforme o [NOTICE](NOTICE).
É permissiva e acrescenta concessão explícita de patente. Os descritores de
infraestrutura (`tofu/`, `docker/`) seguem a mesma licença, mas são mantidos
fora deste repositório.

**Texto e figuras** do relatório e do resumo expandido sob **CC BY 4.0**
([LICENSE-CC-BY-4.0.txt](LICENSE-CC-BY-4.0.txt)), com atribuição a BioAIQ LTDA.
Licenças de software não foram escritas para prosa; CC BY é o instrumento usual
no meio acadêmico.

**Dados**: GSE287771, do NCBI GEO, não redistribuídos aqui — o código os baixa
na execução. O estudo original deve ser citado.

**A imagem Docker do ambiente** não recebe nenhuma das duas: ela empacota o R
(GPL), a base Ubuntu e centenas de pacotes sob licenças próprias. Seu rótulo
OCI declara `NOASSERTION`, a convenção SPDX para licença não declarada.

## Referência dos dados

Ao usar os dados, cite o estudo original:

> Maurer SV, Hing BWQ, Lussier S, Radhakrishna S, Davis JLB, Abbott PW, Michaelson JJ, Stevens HE. Prenatal stress alters mouse offspring dorsal striatal development and placental function in sex-specific ways. *Journal of Psychiatric Research*. 2025;182:149-160. doi: [10.1016/j.jpsychires.2024.12.048](https://doi.org/10.1016/j.jpsychires.2024.12.048)
