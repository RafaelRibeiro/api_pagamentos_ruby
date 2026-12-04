
# Carrega a configuração principal do RSpec e do Rails.
require_relative "rails_helper"

# Define as configurações utilizadas pelo Rswag para gerar a documentação.
RSpec.configure do |config|
  # Define as especificações OpenAPI que serão geradas.
  config.openapi_specs = {
    "v1/swagger.yaml" => {
      # Define a versão do padrão OpenAPI utilizado.
      openapi: "3.0.1",

      # Apresenta as informações principais da API.
      info: {
        title: "PayFlow Ruby - API de Pagamentos",
        version: "v1",
        description: "API REST para criação, consulta e acompanhamento de pagamentos."
      },

      # Define o endereço-base utilizado para testar os endpoints.
      servers: [
        {
          url: "http://localhost:3000",
          description: "Ambiente local de desenvolvimento"
        }
      ],

      # Define os formatos de conteúdo aceitos pela API.
      components: {
        schemas: {
          # Define a estrutura de um pagamento retornado pela API.
          Payment: {
            type: :object,
            properties: {
              id: {
                type: :integer,
                example: 1
              },
              amount: {
                type: :string,
                example: "39.90"
              },
              currency: {
                type: :string,
                example: "BRL"
              },
              provider: {
                type: :string,
                example: "JUNTOS_SE_FAZ"
              },
              payment_method: {
                type: :string,
                example: "pix"
              },
              status: {
                type: :string,
                enum: %w[pending approved declined failed],
                example: "pending"
              },
              description: {
                type: :string,
                example: "Pagamento do pedido 123"
              },
              customer_email: {
                type: :string,
                example: "cliente@example.com"
              },
              external_reference: {
                type: :string,
                example: "pedido-123"
              },
              provider_payment_id: {
                type: :string,
                nullable: true,
                example: "gateway-payment-123"
              },
              created_at: {
                type: :string,
                format: :date_time
              },
              updated_at: {
                type: :string,
                format: :date_time
              }
            }
          }
        }
      },

      # Define os formatos de conteúdo utilizados nas requisições e respostas.
      consumes: [
        "application/json"
      ],
      produces: [
        "application/json"
      ]
    }
  }

  # Define a pasta onde os arquivos OpenAPI serão gerados.
  config.openapi_root = Rails.root.join("swagger").to_s

  # Define o formato de saída da documentação.
  config.openapi_format = :yaml
end
