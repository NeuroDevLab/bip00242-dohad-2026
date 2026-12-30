data "aws_iam_policy_document" "assume" {
  statement {
    sid     = "EC2AssumesTheBuilderRole"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "builder" {
  name               = format("role-builder-dohad-%s", local.geo_accession_number)
  description        = "Permite a máquina de builder ser acessível via SSM Sesison Manager."
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = local.tags
}

# Permite que a máquna seja acessível via SSM Session Manager.
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.builder.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Um recurso instance_profile permite que uma máquina (EC2) possa
# ter uma regra de acesso (role) associada, tal que ela possa ter
# os privilégios necessários à sua exeção. No nosso caso, precisamos
# que o pesquisador consiga acessar a máquina pelo termina SSM da AWS
# sem ser necessário usar chaves de SSH ou nomes de usuáro e senha.
# Isso permite o ambiente estritametne seguro e sem comprometer vazamento
# de dados de acesso.
# Princípio: Safe by Design (Segurança por Concepção)
resource "aws_iam_instance_profile" "builder" {
  name = format("profile-builder-dohad-%s", local.geo_accession_number)
  role = aws_iam_role.builder.name
  tags = local.tags
}
