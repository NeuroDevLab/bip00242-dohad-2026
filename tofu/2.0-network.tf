locals {
  geo_accession_number = "GSE287771"
  tags = {
    Project      = "BioAIQ"
    BuiltBy      = "LincolmLabs"
    Application  = "QuartoRuntime"
    Study        = format("Replicação: %s", local.geo_accession_number)
    Study_Date   = "Dez/2026"
    Study_Scheme = "Tópicos Especiais: Bioinformática Aplicada aos Estudos das Origens Desenvolvimentistas da Saúde e da Doença (DOHaD)"
    ManagedBy    = "OpenTofu"
  }
}

# A máquina não terá transito de entrada (inboud), logo
# criamos uma regra de firewall de rede (security group)
# que não aceita nenhum transito de entrada, mas permite todo o 
# transito de saída (outbound).
resource "aws_security_group" "builder" {
  name        = format("nsg-builder-dohad-%s", local.geo_accession_number)
  description = "Somente conexões de saída, nenhuma conexão de entrada."
  vpc_id      = data.aws_vpc.default.id
  tags        = local.tags
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.builder.id
  description       = "Todos os protocolos de saída, para qualquer destino, estão liberados."
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}
