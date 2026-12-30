#!/bin/sh
# Instalamos todos os softwares que a máquina vai precisar para ter o ambiente funcional.
# E para isso, a plataforma é Docker. NADA, melhor, NADICA DE NADA, pode ser intalado diretamente
# na máquina, pois tudo o que precisa para rodar o relatório está no Dockerfile.
# Logo, a lógica é a seguinte:
# 1. Sobe a máquina do zero
# 2. Instala e configura e configura o Docker
# 3. Docker pronto, pode executar o relatório.
# Novamente Safe by Design. Mantendo o pacote mínimo de instalações na mãquina, diminuímos a superfície
# de ataaque e restringimos bastante ataques do tipo Supply Chain.
set -e

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends ca-certificates curl git

install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  > /etc/apt/sources.list.d/docker.list

apt-get update
apt-get install -y --no-install-recommends \
  docker-ce docker-ce-cli containerd.io docker-buildx-plugin

systemctl enable --now docker
usermod -aG docker ubuntu

# Apenas uma flag para impedir que um processo inicie uma construção 
# enquanto o cloud-init não terminou de instalar e configurar o Docker.
touch /var/lib/cloud/builder-ready
