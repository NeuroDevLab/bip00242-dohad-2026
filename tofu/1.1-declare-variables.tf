variable "instance_type" {
  description = "Máquina com 4vCPU e 16GB RAM. Essa configuração oferece a melhor relação custo/beneficio para a construção da imagem docker do runtime Quarto."
  type        = string
  default     = "m7i.xlarge"
}

variable "root_volume_gb" {
  description = "Vamos usar 30GB porque o volume padrão vem com apenas 4GB, não há nem pra começar."
  type        = number
  default     = 30
}
