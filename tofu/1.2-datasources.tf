data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

# Usar a default VPC permite que qualquer pesquisador com uma conta na AWS já possa replicar o estudo.
# Mas, o recomendado é isolar em uma VPC dedicada e para isso, contate LincolmLabs (contato@lincolmlabs.com.br)
# para maiores detalhes sobre hardening e segurança.
data "aws_vpc" "default" {
  default = true
}

# A subnet default irá atuar bem, porém ela já tem exposição publica.
# Em uma configuração ideal, para apenas build, não precisa de exposição pública.
# Mas em um cenário de reprodutibilidade onde o pesquisaor por ter pouco ou nenhum
# contato com AWS, os valores padrão irão se comportar bem.
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# A imagem base será usada no Github Action e, logo, é prudente alocar a image no próprio
# Docker Registry do GitHub para otimizar o processo de download em etapas de construção
# do relatório. Para tal, a máquina na AWS seria melhor ser ARM mas o Runtime do GitHub é AMD 64,
# por isso em vez de fixar plataforma no build, podemos otimizar o processo de contrução para 
# um ambiente AMD64. É uma etapa a menos para o pesquisador replicar o estudo, pois construir uma 
# imagem em ARM e enviar para um registry em ADM64 não gera erro de compilação nem admissão no 
# registry. O erro só vai acontecer em tempo de geração do relatório onde o runner do GitHub
# não vai encontrar uma imagem compativel e, logo, nem inicia o processo.
data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}
