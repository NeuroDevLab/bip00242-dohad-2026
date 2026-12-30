# Aqui criamos a maquina na AWS em si.
resource "aws_instance" "builder" {
  ami                  = data.aws_ssm_parameter.ubuntu.value
  instance_type        = var.instance_type
  subnet_id            = data.aws_subnets.default.ids[0]
  iam_instance_profile = aws_iam_instance_profile.builder.name

  vpc_security_group_ids = [aws_security_group.builder.id]

  # Essa flag pode ser false se, e somente se, o pesquisador souber usar um Nat Gateway.
  # Não provisionamos um NAT gateway porque ele tarifação por hora de uso e por GB trafegado.
  # A VM só precisa de rota de saída, o IP publico na VM resolve isso muito bem, sem alocar um
  # Nat gateway ou mesmo um FK_NAT (uma vm que faz ela mesma o Nat). Entramos no tópicos de rede
  # e estamos assumido que o pesquisador tem pouco contato com AWS e rede para ele será rede
  # STRING. Como temos o firewall bloqueando qualquer acesso entrante (no INBOUD), é seguro
  # a máquina ter um IP publico e ainda assim estamos em confrormidade com o conceito de:
  # Safe by Design.
  associate_public_ip_address = true

  user_data                   = file("${path.module}/user-data.sh")
  user_data_replace_on_change = true

  root_block_device {
    volume_size           = var.root_volume_gb
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
    tags                  = local.tags
  }

  # Forçamos a máquina a acessar os recursos de credenciais da AWS somente via tokens
  # seguros. Safe by Design.
  metadata_options {
    http_tokens                 = "required"
    http_endpoint               = "enabled"
    http_put_response_hop_limit = 1
  }

  # É uma máquina efêmera. Ela sobe, o pesquisador deixa o trabalho rodando, vai fazer outra
  # coisa e depois vai ver se terminou. Se terminou, pronto, desliga a máquina.
  # Se precisar, sobe denovo via automação e volta uma máquina novinha pronta para o trabalho.
  # Não precisa de monitoramento ativo.
  monitoring = false

  tags = merge(local.tags, {
    Name = format("máquina-builder-dohad-%s", local.geo_accession_number)
  })
}
