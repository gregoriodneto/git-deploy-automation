# Automação genérica de deploy com Git e Docker

Projeto didático para monitorar uma branch Git e publicar novos commits em um
servidor usando Docker Compose.

Não há nomes, domínios, caminhos ou credenciais de um projeto real. Antes de
usar, copie `config.env.example` para `config.env` e substitua todos os valores
de exemplo.

## Como funciona

1. O cron chama `deploy.sh` no intervalo configurado.
2. O script consulta o SHA mais recente da branch.
3. Se o SHA já foi publicado, ele termina sem fazer alterações.
4. Se existe um commit novo, o repositório é clonado numa pasta temporária.
5. O conteúdo de `protected/` é aplicado sobre o clone.
6. A versão preparada é copiada para o diretório da aplicação.
7. O Docker Compose valida, constrói e inicia a aplicação.
8. O SHA publicado é salvo em `state/last_deployed_sha`.

## Por que existe a pasta protected

Um gerador de código, integração externa ou colaborador pode alterar o
`Dockerfile` e o arquivo do Compose dentro do repositório monitorado. Os arquivos
guardados em `protected/` sempre vencem antes do deploy.

Troque os exemplos de `protected/` pelos arquivos adequados ao seu projeto.

## Arquivos

- `deploy.sh`: fluxo principal, dividido em oito etapas comentadas.
- `install-cron.sh`: instala o agendamento sem duplicar a linha.
- `config.env.example`: valores que devem ser personalizados.
- `protected/`: arquivos locais que prevalecem sobre os recebidos do Git.

## Dependências do servidor

- `git`
- `rsync`
- `flock`
- `docker` com o plugin `docker compose`
- uma chave SSH de leitura autorizada no repositório

## Limitações intencionais

Esta versão foi simplificada para estudo. Ela não implementa imagem candidata,
teste HTTP externo ou rollback automático. Esses recursos devem ser adicionados
antes de usar o modelo em um ambiente crítico.

## Segurança

- Nunca versione `config.env`, chaves privadas ou `known_hosts` personalizados.
- Use uma deploy key sem permissão de escrita.
- Mantenha `StrictHostKeyChecking=yes`.
- Revise os arquivos protegidos antes de cada reutilização.

