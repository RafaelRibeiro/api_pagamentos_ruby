# Responsável por realizar as requisições HTTP ao gateway Juntos Se Faz.
module JuntosSeFaz
  class Client
    # Define o endereço-base da API do gateway.
    BASE_URL = ENV.fetch(
      "JUNTOS_SE_FAZ_BASE_URL",
      "https://www.juntosefaz.com.br/gateway/api/v1"
    ).freeze

    # Inicializa o cliente HTTP e configura a autenticação.
    def initialize
      # Recupera o token configurado no ambiente, sem armazená-lo no código.
      @api_token = ENV.fetch("JUNTOS_SE_FAZ_API_TOKEN", "")

      # Cria a conexão HTTP utilizando a biblioteca Faraday.
      @connection = Faraday.new(url: BASE_URL) do |faraday|
        # Define o formato JSON para envio e recebimento de dados.
        faraday.headers["Content-Type"] = "application/json"
        faraday.headers["Accept"] = "application/json"

        # Configura o token de autenticação Bearer.
        faraday.headers["Authorization"] = "Bearer #{@api_token}" if @api_token.present?

        # Define limites de tempo para evitar requisições bloqueadas indefinidamente.
        faraday.options.open_timeout = 5
        faraday.options.timeout = 15
      end
    end

    # Envia uma solicitação de criação de pagamento ao gateway.
    def create_payment(payload)
      # Usa caminho relativo para preservar o prefixo /gateway/api/v1 da URL-base.
      response = @connection.post("payments") do |request|
        # Converte o conteúdo Ruby para JSON.
        request.body = payload.to_json
      end

      # Devolve a resposta HTTP para a camada responsável pelo processamento.
      response
    end
  end
end