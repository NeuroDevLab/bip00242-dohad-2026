# Nesse array, mantemos os pacotes que precisamos que estejam instalados
# Usamos o operador lapply para que instale se for necessário apenas.
# Veja que passamos o array diretamente para a função para que não tenhamos
# que remover seu estado, não nos interessa manter a memória do R com objetos
# que não sejam realmente importantes. O array de pacotes só tem necessidade
# para a instalação, por isso a chamada diretamente na função.
lapply(
  c(
    "BiocManager",
    "ggplot2",
    "igraph",
    "msigdbr",
    "remotes"
  ),
  FUN = function(x) {
    if (!require(x, character.only = TRUE)) {
      install.packages(x, dependencies = NA, ask = FALSE)
    }
    library(x, character.only = TRUE)
  }
)

# Esse é o pacote mais importante, se não tiver o pacote BioAIQ,
# tudo pára! :-D
if (!requireNamespace("bioaiq", quietly = TRUE)) {
  remotes::install_github("BioAIQ/r-themes-by-bioaiq")
}
library(bioaiq)

# Esses pacotes estão disponíveis via Bioconducor, mas para instalá-los
# precisamos que primeiro tenha instalado o Bioconductor, que foi feito
# no passo anterior. Mas usamos a mesma técnica de lapply para instalar
# os pacotes somente, e somente se (igual nos livros de matemática :-D),
# o pacote não estiver instalado.
lapply(
  c(
    "GEOquery",
    "DESeq2", 
    "edgeR",
    "EnhancedVolcano",
    "org.Mm.eg.db",
    "clusterProfiler",
    "multiMiR"
  ),
  FUN = function(x) {
    if (!require(x, character.only = TRUE)) {
      BiocManager::install(x)
    }
    library(x, character.only = TRUE)
  }
)


# Sem essa definição, tudo pára! :-D 
theme_set(theme_bioaiq())
