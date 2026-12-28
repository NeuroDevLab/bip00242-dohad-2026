# Consulta o STRING e salva a rede dos genes com FDR < 5% no contraste machos
# vs. fêmeas no estresse.
#
# O main.qmd chama este script se os arquivos includes/string_*.csv não
# existirem ou se a lista de genes mudar. Assim, o render não depende do site
# do STRING, e a rede não muda quando a base for atualizada. Para consultar de
# novo, apague os arquivos e renderize.
# Usa dois objetos do relatório: genes_rede e genes_deg (identificadores
# Ensembl).

versao_string <- "12.5"

# O menor score consultado (0,4); o relatório usa 0,7 como limiar principal
limiar_consulta <- 400

string_api <- function(metodo, ids, ...) {
  parametros <- c(
    list(
      identifiers = paste(ids, collapse = "\r"),
      species = 10090,
      caller_identity = "quarto_report"
    ),
    list(...)
  )
  valores <- sapply(parametros, function(v) {
    URLencode(as.character(v), reserved = TRUE)
  })
  consulta <- paste(names(parametros), valores, sep = "=", collapse = "&")
  url <- paste0(
    "https://version-", sub(".", "-", versao_string, fixed = TRUE),
    ".string-db.org/api/tsv/", metodo
  )
  Sys.sleep(1) # o STRING pede um intervalo de um segundo entre as consultas
  # A lista de genes é longa para um endereço, então vai no corpo da consulta
  # (POST)
  r <- curl::curl_fetch_memory(url, curl::new_handle(postfields = consulta))
  stopifnot("O STRING não respondeu" = r$status_code == 200)
  read.delim(
    text = rawToChar(r$content),
    quote = "",
    comment.char = "",
    stringsAsFactors = FALSE
  )
}

# Do Ensembl para a proteína do STRING, com uma proteína por gene
ids <- string_api("get_string_ids", genes_rede, limit = 1, echo_query = 1)
proteinas <- merge(
  data.frame(ensembl = genes_rede),
  data.frame(
    ensembl = ids$queryItem,
    string_id = ids$stringId,
    nome_string = ids$preferredName
  ),
  all.x = TRUE
)

# Sem add_nodes: a rede tem só os genes consultados, sem interatores externos
rede <- function(tipo) {
  string_api(
    "network",
    na.omit(proteinas$string_id),
    required_score = limiar_consulta,
    network_type = tipo
  )
}
colunas <- c(
  "stringId_A", "stringId_B", "score", "nscore", "fscore", "pscore",
  "ascore", "escore", "dscore", "tscore"
)
arestas <- unique(rede("functional")[, colunas])
fisica <- unique(rede("physical")[, c("stringId_A", "stringId_B", "score")])
par <- function(x) {
  paste(pmin(x$stringId_A, x$stringId_B), pmax(x$stringId_A, x$stringId_B))
}
arestas <- arestas[!duplicated(par(arestas)), ]
stopifnot(all(par(fisica) %in% par(arestas)))
arestas$score_fisico <- fisica$score[match(par(arestas), par(fisica))]
arestas <- arestas[order(-arestas$score), ]

# Número de arestas esperado ao acaso, segundo o próprio STRING
grupos <- list(
  DEGs = proteinas$string_id[proteinas$ensembl %in% genes_deg],
  exploratoria = proteinas$string_id
)
ppi <- do.call(rbind, lapply(names(grupos), function(g) {
  do.call(rbind, lapply(c(700, 400), function(s) {
    cbind(
      rede = g,
      limiar = s / 1000,
      string_api("ppi_enrichment", na.omit(grupos[[g]]), required_score = s)
    )
  }))
}))

proteinas$versao <- versao_string
proteinas$consulta <- as.character(Sys.Date())
write.csv(proteinas, "includes/string_proteinas.csv", row.names = FALSE)
write.csv(arestas, "includes/string_arestas.csv", row.names = FALSE)
write.csv(ppi, "includes/string_ppi.csv", row.names = FALSE)
