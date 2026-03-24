require "net/http"

class EmpireFlippersApi
  def self.fetch_and_save_listings
    uri = URI("https://api.empireflippers.com/api/v1/listings/list")
    response = Net::HTTP.get(uri)
    data = JSON.parse(response)

    data["data"]["listings"].each do |listing_data|
      property = Property.find_or_initialize_by(listing_number: listing_data["listing_number"])
      property.update(
        public_title: listing_data["public_title"],
        listing_price: listing_data["listing_price"],
        listing_status: listing_data["listing_status"],
        summary: listing_data["summary"]
      )
    end
  end
end
