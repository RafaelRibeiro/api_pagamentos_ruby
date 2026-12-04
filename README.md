
# 💳 PayFlow Ruby — API de Pagamentos

API REST para gerenciamento de pagamentos, desenvolvida com Ruby on Rails e PostgreSQL.

O projeto tem como objetivo implementar uma API backend para criação e consulta de pagamentos, com integração a um gateway externo, persistência de dados, validações, tratamento de erros e testes automatizados.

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

A aplicação utiliza Ruby on Rails em modo API, com organização voltada à separação de responsabilidades entre controladores, modelos e serviços.

A integração com o gateway de pagamentos será isolada em uma camada própria, evitando acoplamento entre as regras de negócio e o provedor externo.

A persistência utiliza os models Payment e PaymentStatusHistory. O segundo registra as alterações de status e mantém o relacionamento com o pagamento correspondente, permitindo rastreabilidade.

## 📋 Funcionalidades

- [x] Estrutura inicial da aplicação Rails.
- [x] Configuração do PostgreSQL.
- [x] Ambiente de desenvolvimento com Docker Compose.
- [x] Configuração das variáveis de ambiente.
- [x] Instalação das dependências principais.
- [x] Modelagem e persistência de pagamentos.
- [x] Model `Payment` com validações.
- [x] Histórico de alterações de status dos pagamentos.
- [x] Relacionamento entre pagamentos e histórico.
- [x] Configuração do RSpec.
- [x] Testes automatizados dos models.
- [ ] Criação de pagamentos.
- [ ] Consulta de pagamentos.
- [ ] Integração com Juntos Se Faz.
- [ ] Tratamento de respostas e erros do gateway.
- [ ] Testes automatizados dos endpoints e serviços.
- [ ] Documentação Swagger/OpenAPI.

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

Configure as variáveis de ambiente utilizando o arquivo `.env.example` como referência.

Crie o arquivo `.env` na raiz do projeto e configure os valores necessários.

## 🔧 Variáveis de ambiente

As configurações do projeto são realizadas por variáveis de ambiente.

Principais variáveis:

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

Crie os bancos de dados:

```bash
docker compose exec app bundle exec rails db:create
```

A aplicação ficará disponível em:

```text
http://localhost:3000
```

## ❤️ Health Check

A aplicação Rails disponibiliza inicialmente o endpoint:

```http
GET /up
```

Esse endpoint permite verificar se a aplicação está respondendo.

## 🧪 Testes

Os testes automatizados são desenvolvidos utilizando RSpec e executados dentro do container da aplicação.

Para executar toda a suíte de testes:

```bash
docker compose exec app bundle exec rspec
```

### Cobertura atual

- Model Payment: 17 exemplos.
- Model PaymentStatusHistory: 10 exemplos.
- Total: 27 exemplos.
- Resultado: 27 testes aprovados, sem falhas.

## 🔐 Integração com gateway

O projeto utilizará o gateway Juntos Se Faz em ambiente Sandbox.

A comunicação será realizada por requisições HTTP autenticadas, utilizando token configurado por variável de ambiente.

O fluxo de integração será documentado após sua implementação e validação.

## 📚 Documentação da API

A documentação interativa será disponibilizada utilizando Swagger/OpenAPI.

A URL será informada nesta seção após a configuração da documentação.

## 🧠 Uso de Inteligência Artificial

O ChatGPT foi utilizado como apoio durante o desenvolvimento para:

- Planejamento da arquitetura.
- Orientação na implementação.
- Explicação de conceitos e tecnologias.
- Apoio na documentação.
- Revisão de código e identificação de possíveis melhorias.

As implementações são revisadas e testadas durante o desenvolvimento.

## 👨‍💻 Autor

**Rafael Ribeiro da Costa**

[GitHub](https://github.com/RafaelRibeiro)
