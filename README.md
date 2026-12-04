# 💳 PayFlow Ruby — API de Pagamentos

API REST para criação e consulta de pagamentos, desenvolvida com Ruby on Rails e PostgreSQL.

O projeto implementa uma API backend para gerenciamento de pagamentos, com integração funcional a um gateway externo em ambiente Staging, persistência de dados, validações, tratamento de erros, histórico de status, idempotência, documentação interativa e testes automatizados.

## 🎯 Objetivos

- Desenvolver uma API REST para gerenciamento de pagamentos.
- Integrar a aplicação ao gateway Juntos Se Faz em ambiente Staging.
- Persistir pagamentos e seus respectivos status.
- Implementar validações e tratamento de erros.
- Aplicar arquitetura em camadas e boas práticas de desenvolvimento.
- Documentar os endpoints utilizando Swagger/OpenAPI.
- Desenvolver testes automatizados.

## 🛠️ Tecnologias

- **Ruby 3.4.13** — linguagem de programação.
- **Ruby on Rails 8.1.4.1** — framework backend.
- **PostgreSQL 16** — banco de dados relacional.
- **Docker** — containerização do ambiente.
- **Docker Compose** — gerenciamento dos serviços.
- **RSpec** — testes automatizados.
- **Faraday** — comunicação HTTP com serviços externos.
- **rswag** — documentação Swagger/OpenAPI.

## 🏗️ Arquitetura

A aplicação utiliza Ruby on Rails em modo API, com separação de responsabilidades entre controladores, modelos e serviços.

A estrutura contempla:

- **Controllers:** recebem as requisições HTTP, encaminham os dados para os serviços e retornam as respostas.
- **Models:** representam as entidades e concentram as validações e regras de persistência.
- **Services:** isolam as regras de negócio e a comunicação com o gateway externo.

A persistência utiliza os models `Payment` e `PaymentStatusHistory`.

O model `Payment` representa os pagamentos. Já `PaymentStatusHistory` registra as alterações de status, permitindo acompanhar o histórico de cada operação.

A integração com o Juntos Se Faz está isolada em um cliente próprio, reduzindo o acoplamento entre as regras de negócio e o provedor externo.

## 📋 Funcionalidades

- [x] Estrutura da aplicação Rails em modo API.
- [x] Configuração do PostgreSQL.
- [x] Ambiente de desenvolvimento com Docker Compose.
- [x] Configuração das variáveis de ambiente.
- [x] Modelagem e persistência de pagamentos.
- [x] Model `Payment` com validações.
- [x] Histórico de alterações de status.
- [x] Relacionamento entre pagamentos e histórico.
- [x] Criação de pagamentos.
- [x] Consulta individual de pagamentos.
- [x] Listagem de pagamentos.
- [x] Filtro de pagamentos por status.
- [x] Limitação da quantidade de registros retornados.
- [x] Controle de idempotência por meio do header `Idempotency-Key`.
- [x] Integração HTTP funcional com o gateway Juntos Se Faz em Staging.
- [x] Tratamento de erros e respostas do gateway.
- [x] Testes automatizados dos models, serviços e endpoints.
- [x] Documentação interativa com Swagger/OpenAPI.

## ⚙️ Pré-requisitos

Antes de executar o projeto, é necessário instalar:

### 1. Git

Utilizado para clonar o repositório e gerenciar o código-fonte.

- Download: https://git-scm.com/downloads

### 2. Docker Desktop

Utilizado para executar a aplicação e o banco de dados em containers.

- Download: https://www.docker.com/products/docker-desktop/

O Docker Desktop já inclui o Docker Compose, utilizado para gerenciar os serviços do projeto.

Após a instalação, abra o Docker Desktop e aguarde até que o serviço esteja em execução.

### 3. Editor de código (opcional)

Recomendamos um editor para visualizar e editar o código-fonte.

- [Visual Studio Code](https://code.visualstudio.com/)
- [Cursor](https://cursor.com/)

**Observação:** Ruby, Ruby on Rails, PostgreSQL e as dependências da aplicação são configurados e executados dentro dos containers Docker. Não é necessário instalá-los diretamente na máquina.

## 🚀 Instalação

### 1. Clonar o repositório

```bash
git clone https://github.com/RafaelRibeiro/api_pagamentos_ruby.git
```

### 2. Acessar a pasta do projeto

```bash
cd api_pagamentos_ruby
```

### 3. Configurar as variáveis de ambiente

Crie o arquivo `.env` na raiz do projeto utilizando o `.env.example` como referência.

Configure as variáveis necessárias antes de iniciar a aplicação.

## 🔧 Variáveis de ambiente

As configurações do projeto são realizadas por variáveis de ambiente.

| Variável | Descrição |
|---|---|
| `POSTGRES_USER` | Usuário do PostgreSQL. |
| `POSTGRES_PASSWORD` | Senha do PostgreSQL. |
| `POSTGRES_DB` | Banco de dados de desenvolvimento. |
| `POSTGRES_TEST_DB` | Banco de dados de testes. |
| `JUNTOS_SE_FAZ_BASE_URL` | Endereço-base da API do gateway. |
| `JUNTOS_SE_FAZ_API_TOKEN` | Token de autenticação do gateway. |

**Importante:** o arquivo `.env` contém configurações locais e credenciais. Ele não deve ser versionado no Git.

Para utilizar a integração, configure as credenciais disponibilizadas pelo Juntos Se Faz no ambiente Staging.

## 🚀 Executando com Docker

### 1. Iniciar os containers

```bash
docker compose up -d
```

### 2. Verificar os serviços

```bash
docker compose ps
```

### 3. Criar e preparar o banco de dados

```bash
docker compose exec app bundle exec rails db:create db:migrate
```

A aplicação ficará disponível em:

```text
http://localhost:3000
```

## ❤️ Health Check

A aplicação disponibiliza o endpoint:

```http
GET /up
```

Esse endpoint permite verificar se a aplicação está respondendo.

## 💳 Endpoints da API

A API disponibiliza os seguintes endpoints:

| Método | Endpoint | Descrição |
|---|---|---|
| `POST` | `/api/v1/payments` | Cria um pagamento. |
| `GET` | `/api/v1/payments` | Lista os pagamentos. |
| `GET` | `/api/v1/payments/:id` | Consulta um pagamento específico. |

### Criar pagamento

```http
POST /api/v1/payments
```

Exemplo de requisição:

```json
{
  "payment": {
    "amount": 39.90,
    "currency": "BRL",
    "payment_method": "pix",
    "description": "Pagamento do pedido 123",
    "customer_email": "cliente@example.com",
    "external_reference": "pedido-123"
  }
}
```

Para evitar pagamentos duplicados em requisições repetidas, a API aceita o header:

```http
Idempotency-Key: pedido-123-unique-key
```

Quando uma chave já utilizada é enviada novamente, o pagamento existente é retornado em vez de criar uma nova operação.

### Listar pagamentos

```http
GET /api/v1/payments
```

A listagem permite filtrar os pagamentos por status e limitar a quantidade de registros.

Exemplo:

```http
GET /api/v1/payments?status=pending&limit=50
```

### Consultar pagamento

```http
GET /api/v1/payments/:id
```

Consulta os dados de um pagamento pelo identificador local.

## 📡 Integração com gateway

A aplicação utiliza o gateway Juntos Se Faz, configurado por meio de variáveis de ambiente.

**URL-base:**

```text
https://www.juntosefaz.com.br/gateway/api/v1
```

A comunicação HTTP é realizada com a biblioteca Faraday, utilizando autenticação Bearer e formato JSON.

O fluxo de criação contempla:

1. Recebimento dos dados da requisição.
2. Verificação da chave de idempotência.
3. Validação dos dados do pagamento.
4. Verificação da configuração do token.
5. Persistência do pagamento.
6. Comunicação com o gateway.
7. Atualização do status conforme a resposta recebida.
8. Registro do histórico de status.

### Validação da integração

A integração foi validada ponta a ponta no ambiente Staging do Juntos Se Faz.

Os testes realizados confirmaram:

- `GET /health`: resposta HTTP `200`, confirmando a autenticação e o ambiente Staging.
- `POST /payments`: resposta HTTP `201`, confirmando a criação do pagamento simulado pelo gateway.
- Fluxo pela API local: pagamento criado, resposta do gateway processada e dados persistidos no PostgreSQL, incluindo o identificador retornado pelo provedor e o histórico inicial de status.

O ambiente Staging utiliza pagamentos simulados e não movimenta dinheiro real.

### Comunicação HTTP

O cliente Faraday utiliza caminhos relativos nas requisições aos endpoints do gateway.

Essa configuração preserva o prefixo `/gateway/api/v1` definido na URL-base, evitando que o caminho da API seja descartado durante a montagem da URL final.

## ⚠️ Tratamento de erros

A API utiliza códigos HTTP para representar os resultados das operações.

| Código HTTP | Descrição |
|---|---|
| `200` | Pagamento existente retornado por idempotência ou consulta realizada com sucesso. |
| `201` | Pagamento criado. |
| `400` | Parâmetros obrigatórios ausentes. |
| `404` | Pagamento não encontrado. |
| `422` | Dados de pagamento inválidos. |
| `502` | Erro ou rejeição na comunicação com o gateway. |
| `503` | Integração indisponível por falta de configuração do token. |

## 📚 Documentação da API

A documentação interativa utiliza Swagger/OpenAPI, permitindo visualizar os endpoints, consultar parâmetros, verificar schemas e executar requisições.

Com a aplicação em execução, acesse:

**Swagger UI:**

```text
http://localhost:3000/api-docs
```

**Especificação OpenAPI:**

```text
http://localhost:3000/api-docs/v1/swagger.yaml
```

Para regenerar a documentação:

```bash
docker compose exec -e RAILS_ENV=test app bundle exec rake rswag:specs:swaggerize
```

## 🧪 Testes

Os testes automatizados são desenvolvidos utilizando RSpec e executados dentro do container da aplicação.

**Importante:** os testes devem ser executados com `RAILS_ENV=test` para garantir a utilização do banco de dados de testes, separado do banco de desenvolvimento.

Para executar toda a suíte:

```bash
docker compose exec -e RAILS_ENV=test app bundle exec rspec
```

### Cobertura atual

- Model `Payment`: 17 exemplos.
- Model `PaymentStatusHistory`: 10 exemplos.
- Serviço de criação de pagamentos: 8 exemplos.
- Testes de requisições: 10 exemplos.
- Testes de documentação Swagger: 10 exemplos.

**Total: 55 exemplos, 0 falhas.**

## 🧠 Utilização de Inteligência Artificial

Foi utilizado o **ChatGPT (OpenAI)** como ferramenta de apoio durante o desenvolvimento, nas seguintes atividades:

- **Planejamento:** discussão da arquitetura e organização das responsabilidades da aplicação.
- **Implementação:** apoio no desenvolvimento e revisão de funcionalidades, integração com o gateway Juntos Se Faz e documentação Swagger/OpenAPI.
- **Resolução de problemas:** investigação de erros, análise de alternativas e aprimoramento do código.
- **Testes e documentação:** apoio na elaboração dos testes RSpec e revisão do README.

As sugestões foram avaliadas criticamente e adaptadas conforme os requisitos do projeto. A implementação envolveu análise das soluções, decisões técnicas e validação prática das funcionalidades.

A solução foi validada com **55 testes automatizados sem falhas**, além de testes dos endpoints, persistência no PostgreSQL e integração ponta a ponta com o gateway em ambiente Staging.

## 👨‍💻 Autor

**Rafael Ribeiro da Costa**

[GitHub](https://github.com/RafaelRibeiro)
