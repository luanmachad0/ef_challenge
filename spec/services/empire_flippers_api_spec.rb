require 'rails_helper'

RSpec.describe EmpireFlippersApi, type: :service do
  describe '.fetch_and_save_listings' do
    it 'fetches and saves listings from the API' do
      # Stub the API request
      stub_request(:get, "https://api.empireflippers.com/api/v1/listings/list").
        to_return(status: 200, body: {
          "data": {
            "listings": [
              {
                "listing_number": 12345,
                "public_title": "Test Listing",
                "listing_price": 100000,
                "listing_status": "For Sale",
                "summary": "This is a test listing."
              }
            ]
          }
        }.to_json)

      # Run the service
      EmpireFlippersApi.fetch_and_save_listings

      # Check that the listing was saved to the database
      expect(Property.count).to eq(1)
      property = Property.first
      expect(property.listing_number).to eq(12345)
      expect(property.public_title).to eq("Test Listing")
      expect(property.listing_price).to eq(100000)
      expect(property.listing_status).to eq("For Sale")
      expect(property.summary).to eq("This is a test listing.")
    end
  end
end
