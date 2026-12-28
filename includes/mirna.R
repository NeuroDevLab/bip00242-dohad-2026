# Consulta, pelo pacote multiMiR, os microRNAs previstos e os já testados para
# os genes escolhidos.
#
# O main.qmd chama este script se os arquivos includes/mirna_*.csv não
# existirem ou se a lista de genes mudar. Para consultar de novo, apague os
# arquivos e renderize.
# Usa objetos do relatório: genes_mirna (Ensembl), limiar_context (score do
# TargetScan) e simbolo_mirna (nome de cada gene, com o Ensembl como nome do
# vetor).

consultar_mirna <- function(tabela, ...) {
  r <- NULL
  invisible(capture.output(r <- suppressMessages(multiMiR::get_multimir(
    org = "mmu",
    target = genes_mirna,
    table = tabela,
    summary = FALSE,
    use.tibble = FALSE,
    ...
  ))))
  x <- r@data
  x$gene <- unname(simbolo_mirna[x$target_ensembl])
  x[!is.na(x$gene), ]
}
# O corte alto traz todos os registros; por padrão, o multiMiR devolve só os
# 20% melhores da base
todos <- list(predicted.cutoff.type = "n", predicted.cutoff = 1e9)
conservados <- do.call(
  consultar_mirna,
  c("targetscan", todos, predicted.site = "conserved")
)
nao_conservados <- do.call(
  consultar_mirna,
  c("targetscan", todos, predicted.site = "nonconserved")
)
mirdb <- do.call(consultar_mirna, c("mirdb", todos))
evidencia <- consultar_mirna("mirtarbase")

# TargetScan: um registro por par, com o melhor score (o mais negativo)
colunas <- c("mature_mirna_id", "gene", "target_ensembl", "score")
previstos <- rbind(
  cbind(conservados[, colunas], sitio_conservado = TRUE),
  cbind(nao_conservados[, colunas], sitio_conservado = FALSE)
)
# O TargetScan separa variantes com sufixo .1 e .2, que são o mesmo microRNA
# maduro
previstos$mature_mirna_id <- sub("\\.[0-9]+$", "", previstos$mature_mirna_id)
previstos$score <- as.numeric(previstos$score)
par <- function(x) paste(x$mature_mirna_id, x$gene)
previstos$sitio_conservado <- par(previstos) %in%
  par(previstos[previstos$sitio_conservado, ])
previstos <- previstos[order(previstos$score), ]
previstos <- previstos[
  !duplicated(par(previstos)) & previstos$score <= limiar_context,
]
names(previstos)[names(previstos) == "score"] <- "context_targetscan"
mirdb$score <- as.numeric(mirdb$score)
mirdb <- mirdb[order(-mirdb$score), ]
previstos$score_mirdb <- round(
  mirdb$score[match(par(previstos), par(mirdb))], 1
)

# miRTarBase: junta os métodos e os artigos de cada par
evidencia <- evidencia[, c(
  "mature_mirna_id", "gene", "target_ensembl", "experiment", "support_type",
  "pubmed_id"
)]
juntar <- function(x) {
  paste(sort(unique(x[!is.na(x) & x != ""])), collapse = "; ")
}
evidencia <- aggregate(
  cbind(experiment, support_type, pubmed_id) ~
    mature_mirna_id + gene + target_ensembl,
  evidencia,
  juntar
)

bases <- multiMiR::multimir_dbInfo()
bases <- bases[
  bases$map_name %in% c("targetscan", "mirdb", "mirtarbase"),
  c("source_name", "source_version", "source_date")
]
bases$consulta <- as.character(Sys.Date())

write.csv(previstos, "includes/mirna_previstos.csv", row.names = FALSE)
write.csv(evidencia, "includes/mirna_evidencia.csv", row.names = FALSE)
write.csv(bases, "includes/mirna_bases.csv", row.names = FALSE)
write.csv(
  data.frame(ensembl = genes_mirna, gene = simbolo_mirna[genes_mirna]),
  "includes/mirna_genes.csv",
  row.names = FALSE
)
