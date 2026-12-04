# 💳 PayFlow Ruby — API de Pagamentos

API REST para criação e consulta de pagamentos, desenvolvida com Ruby on Rails e PostgreSQL.

O projeto implementa uma API backend para gerenciamento de pagamentos, com integração a um gateway externo, persistência de dados, validações, tratamento de erros, histórico de status, idempotência, documentação interativa e testes automatizados.

## 🎯 Objetivos

- Desenvolver uma API REST para gerenciamento de pagamentos.
- Integrar a aplicação ao gateway Juntos Se Faz em ambiente Sandbox.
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
- [x] Integração HTTP com o gateway Juntos Se Faz.
- [x] Tratamento de erros e respostas do gateway.
- [x] Testes automatizados dos models, serviços e endpoints.
- [x] Documentação interativa com Swagger/OpenAPI.

## ⚙️ Pré-requisitos

- Docker Desktop.
- Docker Compose.
- Git.

Não é necessário instalar Ruby ou PostgreSQL diretamente na máquina, pois o ambiente de desenvolvimento utiliza containers Docker.

## 🚀 Instalação

Clone o repositório:

```bash
git clone https://github.com/RafaelRibeiro/api-pagamentos_ruby.git
```

Acesse a pasta:

```bash
cd api-pagamentos_ruby
```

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
| `JUNTOS_SE_FAZ_BASE_URL` | Endereço da API do gateway. |
| `JUNTOS_SE_FAZ_API_TOKEN` | Token de autenticação do gateway. |

**Importante:** o arquivo `.env` contém configurações locais e credenciais. Ele não deve ser versionado no Git.

## 🐳 Executando com Docker

Inicie os containers:

```bash
docker compose up -d
```

Verifique os serviços:

```bash
docker compose ps
```

Crie e prepare o banco de dados:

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

A integração está implementada, mas sua validação ponta a ponta no ambiente Sandbox depende de credenciais válidas fornecidas pelo gateway.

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
docker compose exec app bundle exec rake rswag:specs:swaggerize
```

## 🧪 Testes

Os testes automatizados são desenvolvidos utilizando RSpec e executados dentro do container da aplicação.

Para executar toda a suíte:

```bash
docker compose exec app bundle exec rspec
```

### Cobertura atual

- Model `Payment`: 17 exemplos.
- Model `PaymentStatusHistory`: 10 exemplos.
- Serviço de criação de pagamentos: 8 exemplos.
- Testes de requisições: 10 exemplos.
- Testes de documentação Swagger: 10 exemplos.

**Total: 55 exemplos, 0 falhas.**

## 🧠 Uso de Inteligência Artificial

O ChatGPT foi utilizado como apoio durante o desenvolvimento para:

- Planejamento da arquitetura.
- Orientação na implementação.
- Explicação de conceitos e tecnologias.
- Apoio na documentação.
- Revisão de código e identificação de possíveis melhorias.
- Apoio na elaboração e análise dos testes automatizados.

As implementações são revisadas e testadas durante o desenvolvimento.

## 👨‍💻 Autor

**Rafael Ribeiro da Costa**

[GitHub](https://github.com/RafaelRibeiro)
