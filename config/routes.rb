# Define as rotas HTTP disponíveis na aplicação.
Rails.application.routes.draw do
  mount Rswag::Ui::Engine => '/api-docs'
  mount Rswag::Api::Engine => '/api-docs'
  # Verifica se a aplicação está funcionando.
  get "up" => "rails/health#show", as: :rails_health_check

  # Define a versão 1 da API.
  namespace :api do
    namespace :v1 do
      # Permite criar, listar e consultar pagamentos.
      resources :payments, only: [:create, :index, :show]
    end
  end
end
