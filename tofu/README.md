# Máquina de build do runtime Quarto

Estes descritores sobem uma instância EC2 efêmera, de 4 vCPU e 16 GB, cuja
única função é construir a imagem Docker do ambiente de execução do relatório
e publicá-la num registro de contêineres.

Ela existe porque o build precisa ser **amd64**, que é a arquitetura dos
runners do GitHub. Num Mac com Apple Silicon esse build roda sob emulação e
leva dezenas de minutos; aqui roda nativo.

A máquina **cobra por hora enquanto existir**. Destrua ao terminar — é o
último passo deste guia, e não é opcional.

Acesso por [AWS Systems Manager][ssm] (SSM): sem chave SSH, sem porta aberta,
sem usuário e senha. O grupo de segurança não tem nenhuma regra de entrada.

[ssm]: https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager.html

---

## 1. Pré-requisitos no console da AWS

Estes dois itens são **de nível administrativo da conta** e não são criados
por estes descritores, de propósito: quem provisiona a máquina não precisa
ter poder para criar credenciais ou buckets.

Peça a quem administra a conta, ou faça pelo console se a conta for sua.

### 1.1 Credencial de acesso

No console: **IAM → Users → Create user**, depois, no usuário criado,
**Security credentials → Create access key → Command Line Interface (CLI)**.

Anote o *Access key ID* e o *Secret access key*. **O segredo aparece uma única
vez.** Se perder, revogue a chave e crie outra.

A credencial precisa poder criar e destruir EC2, grupos de segurança, perfis
de instância e papéis do IAM, e ler e gravar no bucket de estado.

> Chave de acesso de longa duração é o método mais simples e o menos seguro.
> Se a conta usa **IAM Identity Center**, prefira `aws sso login` e pule esta
> etapa: o OpenTofu usa o perfil normalmente.

### 1.2 Bucket do estado remoto

O OpenTofu guarda num bucket S3 o que ele criou. Sem isso, cada máquina em
que você rodar o comando acha que não existe nada e tenta criar tudo de novo.

No console: **S3 → Create bucket**, e nas propriedades do bucket criado:

- **Bucket Versioning: Enable** — permite voltar a um estado anterior se um
  `apply` corromper o arquivo. É a rede de segurança do estado.
- **Block all public access: On** — o estado contém identificadores da sua
  infraestrutura.
- **Default encryption: SSE-S3** ou SSE-KMS.

Anote o nome do bucket e escolha um caminho para a chave do estado, por
exemplo `quarto-runtime/builder.tfstate`.

---

## 2. Instalar a AWS CLI

**macOS:**

```bash
brew install awscli
```

**Linux (x86_64):**

```bash
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o awscliv2.zip && unzip -q awscliv2.zip && sudo ./aws/install
```

Confira e configure:

```bash
aws --version
```

```bash
aws configure
```

Informe o *Access key ID*, o *Secret access key*, a região (por exemplo
`us-east-1`) e deixe o formato em `json`.

Valide que a credencial responde:

```bash
aws sts get-caller-identity
```

---

## 3. Instalar o OpenTofu

**macOS:**

```bash
brew install opentofu
```

**Linux:**

```bash
curl -fsSL https://get.opentofu.org/install-opentofu.sh -o install-opentofu.sh && chmod +x install-opentofu.sh && ./install-opentofu.sh --install-method deb && rm install-opentofu.sh
```

Troque `--install-method deb` por `rpm` em distribuições da família Red Hat,
ou por `standalone` para instalar o binário sem gerenciador de pacotes.

```bash
tofu version
```

---

## 4. Inicializar o OpenTofu com o backend remoto

Os descritores ficam na pasta `tofu/`, e é de dentro dela que os comandos
rodam:

```bash
cd tofu
```

O bloco `backend "s3"` dos descritores é propositalmente vazio: o nome do
bucket não fica versionado, porque varia de conta para conta. Informe-o no
`init`, com os valores do passo 1.2:

```bash
tofu init -backend-config="bucket=<nome-do-bucket>" -backend-config="key=quarto-runtime/builder.tfstate" -backend-config="region=us-east-1"
```

Isso baixa o provider da AWS e conecta o estado ao bucket. Basta uma vez por
cópia do repositório; depois disso o OpenTofu lembra a configuração, na pasta
local `.terraform/`.

As credenciais vêm do `aws configure` do passo 2 — o provider as lê sozinho.
Para alternar entre contas, exporte `AWS_PROFILE` com o nome do perfil.

---

## 5. Criar a máquina

Confira o que será criado antes de criar:

```bash
tofu plan
```

Leia a saída: ela deve criar uma instância, um grupo de segurança, uma regra
de saída, um papel do IAM e um perfil de instância. Se aparecer destruição de
alguma coisa, pare e entenda o motivo antes de seguir.

Se o plano estiver coerente, aplique:

```bash
tofu apply
```

O comando mostra o plano de novo e pede confirmação: responda `yes`.

O `user-data.sh` instala o Docker e o buildx no primeiro boot. Isso leva um
ou dois minutos **depois** de o `apply` terminar, então a instância pode estar
de pé antes de estar pronta. O marcador é o arquivo `/var/lib/cloud/builder-ready`.

---

## 6. Entrar na máquina pelo console, via SSM

No console da AWS: **EC2 → Instances**, selecione a instância
`máquina-builder-dohad-GSE287771`, e clique em **Connect → Session Manager →
Connect**.

Abre um terminal no navegador. Não há chave para guardar nem porta exposta.

Se o botão estiver desabilitado, o agente do SSM ainda não registrou a
instância — espere um minuto e recarregue. O registro depende do perfil de
instância que estes descritores criam.

Pelo terminal local, o mesmo acesso:

```bash
aws ssm start-session --target <instance-id>
```

Confirme que o boot terminou antes de seguir:

```bash
cloud-init status --wait && ls -l /var/lib/cloud/builder-ready
```

---

## 7. Clonar o repositório na máquina

O repositório é público, então não é preciso credencial de git:

```bash
sudo -iu ubuntu
```

```bash
git clone https://github.com/NeuroDevLab/bip00242-dohad-2026.git && cd bip00242-dohad-2026
```

---

## 8. Construir a imagem e publicar no GHCR

Substitua `SEU_USUARIO_AQUI` pelo seu usuário do GitHub em todos os comandos.

### 8.1 Autenticar no registro

Crie um *personal access token* (classic) no GitHub com o escopo
`write:packages`, em **Settings → Developer settings → Personal access tokens**.

```bash
read -rsp 'Token do GitHub: ' GHCR_TOKEN && echo
```

```bash
echo "$GHCR_TOKEN" | docker login ghcr.io -u SEU_USUARIO_AQUI --password-stdin
```

O `read -rs` evita que o token fique no histórico do shell.

### 8.2 Construir

O build roda a partir da **raiz do repositório**, porque o Dockerfile monta
`includes/packages.R` do contexto:

```bash
docker build -f docker/Dockerfile --build-arg BUILD_DATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)" --build-arg VCS_REF="$(git rev-parse --short HEAD)" -t ghcr.io/SEU_USUARIO_AQUI/quarto-r-runtime:1.1.0 .
```

Não é preciso `--platform linux/amd64`: a máquina já é amd64, que é o ponto
de usá-la. Os dois `--build-arg` preenchem os rótulos OCI de data e commit.

### 8.3 Publicar

```bash
docker push ghcr.io/SEU_USUARIO_AQUI/quarto-r-runtime:1.1.0
```

A imagem nasce **privada**. Para que o workflow do GitHub a baixe, ou torne-a
pública em **Packages → Package settings → Change visibility**, ou dê ao
repositório acesso de leitura ao pacote, na mesma tela.

Confira os rótulos publicados:

```bash
docker image inspect ghcr.io/SEU_USUARIO_AQUI/quarto-r-runtime:1.1.0 --format '{{json .Config.Labels}}'
```

---

## 9. Destruir a máquina

**Este passo não é opcional.** A instância cobra por hora enquanto existir, e
ela não tem mais função depois que a imagem foi publicada.

Saia da sessão do SSM: os comandos abaixo rodam no **seu computador**, na
pasta `tofu/` do repositório, onde você fez o `init`.

```bash
tofu destroy
```

O comando lista o que será removido e pede confirmação: responda `yes`.
Confira depois, no console, que a instância aparece como *terminated*.

O estado no S3 permanece, e é o que permite recriar a máquina idêntica quando
for preciso reconstruir a imagem.
