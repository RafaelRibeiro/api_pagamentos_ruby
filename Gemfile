
source "https://rubygems.org"

ruby "3.4.13" # Fixa a versão do Ruby utilizada no projeto.

gem "rails", "8.1.4.1" # Framework principal da API.
gem "pg", "~> 1.7" # Adaptador de conexão com PostgreSQL.
gem "puma", "~> 6.0" # Servidor HTTP da aplicação.

gem "faraday", "~> 2.12" # Cliente HTTP para integrar com o gateway.
gem "rswag-api", "~> 2.16" # Disponibiliza a especificação OpenAPI.
gem "rswag-ui", "~> 2.16" # Interface visual do Swagger.

group :development, :test do
  gem "rspec-rails", "~> 7.1" # Testes automatizados da aplicação.
  gem "rswag-specs", "~> 2.16" # Geração da documentação a partir dos testes.
end

gem "bootsnap", require: false # Acelera a inicialização do Rails.
