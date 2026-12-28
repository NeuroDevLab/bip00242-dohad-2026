# Salva as figuras do relatório como arquivos PNG, em resultados/figuras/.
#
# O relatório embute as imagens no próprio HTML, em base64. Aqui elas são
# extraídas de volta para arquivos, que entram nos anexos da entrega e no
# resumo expandido.
# O relatório (main.qmd) precisa ter sido renderizado antes.
#
# Uso: Rscript includes/figuras.R [relatório] [pasta de saída]

salvar_figuras <- function(relatorio = "main.html",
                           pasta = "resultados/figuras") {
  if (!file.exists(relatorio)) {
    message(
      "Relatório não encontrado (", relatorio, "): renderize main.qmd antes."
    )
    return(invisible(character(0)))
  }
  dir.create(pasta, showWarnings = FALSE, recursive = TRUE)
  html <- paste(readLines(relatorio, warn = FALSE), collapse = "\n")

  # Cada figura é uma div cujo id começa com "fig-", seguida da imagem embutida
  marcador <- 'src="data:image/png;base64,'
  blocos <- strsplit(html, '<div id="fig-', fixed = TRUE)[[1]][-1]
  salvos <- character(0)
  for (bloco in blocos) {
    rotulo <- paste0("fig-", sub('".*$', "", bloco))
    inicio <- regexpr(marcador, bloco, fixed = TRUE)
    if (inicio < 0) next
    resto <- substring(bloco, inicio + nchar(marcador))
    dados <- substring(resto, 1, regexpr('"', resto, fixed = TRUE) - 1)
    arquivo <- file.path(pasta, paste0(rotulo, ".png"))
    writeBin(base64enc::base64decode(dados), arquivo)
    salvos <- c(salvos, arquivo)
  }
  message(length(salvos), " figuras salvas em ", pasta)
  invisible(salvos)
}

# Executa sozinho quando chamado por Rscript. O resumo expandido carrega este
# arquivo com source() e chama salvar_figuras() diretamente.
if (any(grepl("figuras\\.R$", commandArgs(trailingOnly = FALSE)))) {
  argumentos <- commandArgs(trailingOnly = TRUE)
  salvar_figuras(
    relatorio = if (length(argumentos) > 0) argumentos[1] else "main.html",
    pasta = if (length(argumentos) > 1) argumentos[2] else "resultados/figuras"
  )
}
