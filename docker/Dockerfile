# Ambiente de execução do relatório: R, Quarto e os pacotes de R.
#
# A imagem não guarda nenhum arquivo do projeto. O relatório e os dados são
# montados na hora de executar, de modo que a mesma imagem serve para qualquer
# versão do texto.
#
# Construa a partir da raiz do repositório, porque o passo dos pacotes monta
# includes/packages.R do contexto de build (os runners do GitHub são amd64):
#
#   docker build --platform linux/amd64 \
#     -f tofu/docker/Dockerfile \
#     -t ghcr.io/bioaiq/quarto-r-runtime:1.1.0 .
#
# É esta a imagem que o workflow do GitHub baixa.

FROM rocker/r-ver:4.6.2

ARG QUARTO_VERSION=1.11.10
ARG TARGETARCH

# Data do snapshot dos repositórios de pacotes.
#
# O Rprofile.site que vem na imagem da rocker aponta o CRAN para ".../latest".
# Com isso, duas construções deste mesmo arquivo instalam versões diferentes —
# foi o que aconteceu aqui: GEOquery, S4Arrays e DelayedArray mudaram de versão
# entre dois builds feitos no mesmo dia. Apontando para um snapshot datado do
# P3M, e o BiocManager para o snapshot correspondente do Bioconductor, uma
# reconstrução volta a instalar exatamente as mesmas versões.
#
# Avance SNAPSHOT de propósito, nunca por acidente.
ARG SNAPSHOT=2026-12-27
ENV CRAN=https://p3m.dev/cran/__linux__/resolute/${SNAPSHOT}

# A troca é feita dentro do arquivo, não por cima dele: o Rprofile.site da
# rocker também define HTTPUserAgent, e é esse cabeçalho que faz o P3M devolver
# binários já compilados. Sobrescrever o arquivo apaga essa linha, e aí todo
# pacote passa a compilar do fonte — sob emulação amd64, o build falha.
#
# O stopifnot abaixo quebra a construção na hora se isso voltar a acontecer,
# em vez de deixar passar silenciosamente.
RUN sed -i "s|resolute/latest|resolute/${SNAPSHOT}|" /usr/local/lib/R/etc/Rprofile.site \
 && printf "options(BioC_mirror = 'https://p3m.dev/bioconductor/__linux__/resolute/%s')\n" \
      "${SNAPSHOT}" >> /usr/local/lib/R/etc/Rprofile.site \
 && Rscript -e 'r <- getOption("repos")[["CRAN"]]; \
      stopifnot(identical(r, Sys.getenv("CRAN")), \
                !grepl("latest", r, fixed = TRUE), \
                nzchar(getOption("HTTPUserAgent")), \
                grepl("bioconductor", getOption("BioC_mirror"), fixed = TRUE)); \
      cat(r, "\n")'

# Bibliotecas para compilar e carregar os pacotes de R, mais as fontes usadas
# nas figuras. libglpk e libgmp são exigidas pelo igraph, que sustenta a rede.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl git \
      cmake make pkg-config \
      libcurl4-openssl-dev libssl-dev libxml2-dev zlib1g-dev \
      libbz2-dev liblzma-dev libpng-dev libjpeg-dev \
      libcairo2-dev libfontconfig1-dev libfreetype-dev \
      libglpk-dev libgmp-dev \
      fontconfig fonts-liberation \
 && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL -o /tmp/quarto.deb \
      "https://github.com/quarto-dev/quarto-cli/releases/download/v${QUARTO_VERSION}/quarto-${QUARTO_VERSION}-linux-${TARGETARCH}.deb" \
 && dpkg -i /tmp/quarto.deb \
 && rm /tmp/quarto.deb \
 && quarto --version

# O Quarto precisa destes dois para executar código em R
RUN Rscript -e 'install.packages(c("knitr", "rmarkdown")); library(knitr); library(rmarkdown)' \
 && rm -rf /tmp/Rtmp* /tmp/downloaded_packages

# includes/packages.R é a lista única de pacotes. Ela é montada só neste passo,
# e o library() que o script executa derruba a construção se algum pacote
# deixar de instalar.
#
# TAR=internal usa o tar do próprio R: o do sistema falha quando a imagem amd64
# é construída sob emulação num Mac com Apple Silicon.
RUN --mount=type=bind,source=includes/packages.R,target=/tmp/packages.R \
    TAR=internal Rscript -e 'options(Ncpus = 3); source("/tmp/packages.R", encoding = "UTF-8")' \
 && rm -rf /tmp/Rtmp* /tmp/downloaded_packages

WORKDIR /work

# Renderiza os dois documentos do projeto: o relatório e o resumo expandido
CMD ["quarto", "render"]

# Rótulos da especificação OCI (Open Container Initiative).
#
# Ficam no fim de propósito: BUILD_DATE e VCS_REF mudam a cada construção, e um
# ARG usado lá em cima invalidaria o cache de todas as camadas seguintes.
ARG BUILD_DATE
ARG VCS_REF
ARG VERSION=1.1.0
ARG LICENSE=NOASSERTION
ARG SOURCE_URL=https://github.com/neurodevlab/bip00242-dohad-2026

LABEL org.opencontainers.image.title="quarto-r-runtime" \
      org.opencontainers.image.description="Ambiente de execução para renderizar o relatório de bioinformática e DOHaD: R, Quarto e os pacotes de R, com as versões presas a um snapshot datado." \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.created="${BUILD_DATE}" \
      org.opencontainers.image.revision="${VCS_REF}" \
      org.opencontainers.image.authors="BioAIQ LTDA" \
      org.opencontainers.image.vendor="BioAIQ LTDA" \
      org.opencontainers.image.licenses="${LICENSE}" \
      org.opencontainers.image.url="https://bioaiq.com/" \
      org.opencontainers.image.source="${SOURCE_URL}" \
      org.opencontainers.image.documentation="${SOURCE_URL}#readme" \
      org.opencontainers.image.ref.name="${VERSION}" \
      org.opencontainers.image.base.name="docker.io/rocker/r-ver:4.6.2"
