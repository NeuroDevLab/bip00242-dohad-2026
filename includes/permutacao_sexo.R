# Teste com os rótulos de sexo trocados dentro das ninhadas (permutação
# pareada). Pergunta: quantos genes o DESeq2 aponta quando o rótulo não
# corresponde ao sexo?
#
# O main.qmd só chama este script se o arquivo includes/permutacao_sexo.csv
# não existir, porque o cálculo leva alguns minutos. Para recalcular, apague o
# CSV e renderize de novo.
# Usa objetos criados no chunk "deg-sexo": contagens_sexo, meta_sexo,
# modelos_sexo, fdr e lfc_minimo.

# Em cada ninhada, os rótulos dos dois irmãos podem ser trocados ou não. São
# 2^6 = 64 combinações; trocar todas só inverte o sinal do log2FC, então
# fixamos a primeira ninhada e restam 32 distintas. A linha 1, sem nenhuma
# troca, é a dos rótulos reais.
ninhadas_sexo <- levels(meta_sexo$ninhada)
combinacoes <- rep(list(c(FALSE, TRUE)), length(ninhadas_sexo) - 1)
trocas <- cbind(FALSE, as.matrix(expand.grid(combinacoes)))

contar_troca <- function(modelo, troca) {
  m <- meta_sexo
  trocar <- as.character(m$ninhada) %in% ninhadas_sexo[trocas[troca, ]]
  real <- as.character(m$sexo)
  m$sexo <- factor(
    ifelse(trocar, ifelse(real == "Male", "Female", "Male"), real),
    levels = levels(meta_sexo$sexo)
  )

  dados <- DESeq2::DESeqDataSetFromMatrix(
    contagens_sexo, m, modelos_sexo[[modelo]]
  )
  ajuste <- suppressMessages(DESeq2::DESeq(dados, quiet = TRUE))
  r <- DESeq2::results(
    ajuste,
    contrast = c("sexo", "Male", "Female"),
    alpha = fdr
  )
  sig <- !is.na(r$padj) & r$padj < fdr
  # genes: mesmo critério da análise principal; genes_so_fdr: sem o corte de
  # log2FC
  c(
    genes = sum(sig & abs(r$log2FoldChange) >= lfc_minimo),
    genes_so_fdr = sum(sig)
  )
}

tarefas <- expand.grid(
  troca = seq_len(nrow(trocas))[-1],
  modelo = names(modelos_sexo),
  stringsAsFactors = FALSE
)
contagem <- do.call(rbind, parallel::mclapply(
  seq_len(nrow(tarefas)),
  function(i) contar_troca(tarefas$modelo[i], tarefas$troca[i]),
  mc.cores = min(4, parallel::detectCores())
))
stopifnot(
  is.numeric(contagem),
  nrow(contagem) == nrow(tarefas),
  !anyNA(contagem)
)
tarefas$ninhadas_trocadas <- apply(
  trocas[tarefas$troca, ], 1,
  function(x) paste(ninhadas_sexo[x], collapse = " ")
)

write.csv(
  cbind(tarefas, contagem),
  "includes/permutacao_sexo.csv",
  row.names = FALSE
)
