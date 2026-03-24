class HubspotSyncService
  def self.sync_deals
    # 1. Busca apenas o que precisa ser sincronizado (Status e sem ID)
    # Use 'Listing' ou 'Property' conforme o nome que você deu ao Model
    items_to_sync = Property.where(listing_status: "For Sale", hubspot_deal_id: nil)

    access_token = ENV["HUBSPOT_ACCESS_TOKEN"].to_s.strip
    raise ArgumentError, "Missing HUBSPOT_ACCESS_TOKEN" if access_token.empty?

    api_client = Hubspot::Client.new(access_token: access_token)

    items_to_sync.each do |item|
      begin
        # Preparar propriedades conforme exigência do desafio
        properties = {
          "dealname"    => "Listing #{item.listing_number}",
          "amount"      => item.listing_price.to_s,
          "closedate"   => (Time.current + 30.days).iso8601,
          "description" => item.summary
        }

        # Chamada correta da SDK v3
        request_body = { properties: properties }
        created_deal = api_client.crm.deals.basic_api.create(body: request_body)

        # 2. Atualiza o banco local com o ID retornado
        item.update!(hubspot_deal_id: created_deal.id)

      rescue Hubspot::Crm::Deals::ApiError => e
        # Importante para a entrevista: logar o erro adequadamente
        Rails.logger.error "Erro HubSpot (Listing #{item.listing_number}): #{e.message}"
      end
    end
  end
end
