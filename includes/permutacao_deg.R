# Teste com os rótulos de tratamento embaralhados (permutação).
# Pergunta: quantos genes o DESeq2 aponta quando não há efeito do tratamento?
#
# O main.qmd só chama este script se o arquivo includes/permutacao_deg.csv
# não existir, porque o cálculo leva alguns minutos. Para recalcular, apague o
# CSV e renderize de novo.
# Usa objetos criados no chunk "deg": contagens_deg, meta_deg, modelos, sexos,
# fdr e lfc_minimo.

n_permutacoes <- 50

# Cada grupo falso recebe 3 controles e 3 estresses, para o efeito real se
# anular. São 20 x 20 divisões possíveis; fixar o primeiro controle em um dos
# grupos elimina as divisões repetidas (grupos trocados) e deixa 200 distintas.
trios <- combn(6, 3)
divisoes <- expand.grid(
  ctrl = which(trios[1, ] == 1),
  stress = seq_len(ncol(trios))
)
set.seed(2026)
divisoes <- divisoes[sample(nrow(divisoes), n_permutacoes), ]

contar_genes <- function(sexo, modelo, divisao) {
  amostras <- which(meta_deg$sexo == sexo)
  m <- meta_deg[amostras, ]
  ctrl <- which(m$tratamento == "Ctrl")
  stress <- which(m$tratamento == "Stress")
  stopifnot(length(ctrl) == 6, length(stress) == 6)

  falso <- rep("Ctrl", nrow(m))
  sorteados <- c(
    ctrl[trios[, divisoes$ctrl[divisao]]],
    stress[trios[, divisoes$stress[divisao]]]
  )
  falso[sorteados] <- "Stress"
  m$tratamento <- factor(falso, levels = c("Ctrl", "Stress"))

  dados <- DESeq2::DESeqDataSetFromMatrix(
    contagens_deg[, amostras], m, modelos[[modelo]]
  )
  ajuste <- suppressMessages(DESeq2::DESeq(dados, quiet = TRUE))
  r <- DESeq2::results(
    ajuste,
    contrast = c("tratamento", "Stress", "Ctrl"),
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
  divisao = seq_len(n_permutacoes),
  modelo = names(modelos),
  sexo = unname(sexos),
  stringsAsFactors = FALSE
)
contagem <- do.call(rbind, parallel::mclapply(
  seq_len(nrow(tarefas)),
  function(i) {
    contar_genes(tarefas$sexo[i], tarefas$modelo[i], tarefas$divisao[i])
  },
  mc.cores = min(4, parallel::detectCores())
))
stopifnot(
  is.numeric(contagem),
  nrow(contagem) == nrow(tarefas),
  !anyNA(contagem)
)
tarefas <- cbind(tarefas, contagem)

write.csv(tarefas, "includes/permutacao_deg.csv", row.names = FALSE)
