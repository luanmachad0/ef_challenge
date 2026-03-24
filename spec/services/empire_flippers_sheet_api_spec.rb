require 'rails_helper'

RSpec.describe GoogleSheetsSyncService, type: :service do
  describe '.sync_listings' do
    around do |example|
      old_spreadsheet_id = ENV['GOOGLE_SHEETS_SPREADSHEET_ID']
      old_sheet_name = ENV['GOOGLE_SHEETS_SHEET_NAME']
      old_keyfile = ENV['GOOGLE_SERVICE_ACCOUNT_KEYFILE']

      ENV['GOOGLE_SHEETS_SPREADSHEET_ID'] = 'spreadsheet_123'
      ENV['GOOGLE_SHEETS_SHEET_NAME'] = 'Sheet1'
      ENV['GOOGLE_SERVICE_ACCOUNT_KEYFILE'] = '/tmp/fake-service-account.json'

      example.run
    ensure
      ENV['GOOGLE_SHEETS_SPREADSHEET_ID'] = old_spreadsheet_id
      ENV['GOOGLE_SHEETS_SHEET_NAME'] = old_sheet_name
      ENV['GOOGLE_SERVICE_ACCOUNT_KEYFILE'] = old_keyfile
    end

    it 'clears the sheet and writes header + one row per listing' do
      Property.create!(listing_number: 2, listing_price: 200_000, summary: 'Second')
      Property.create!(listing_number: 1, listing_price: 100_000, summary: 'First')

      expected_rows = Property.order(:listing_number).pluck(:listing_number, :listing_price, :summary)
      expected_values = [ [ 'Listing #', 'Listing Price', 'Summary' ] ] + expected_rows

      sheets_service = double('Google::Apis::SheetsV4::SheetsService')
      allow(sheets_service).to receive(:clear_spreadsheet_value)
      allow(sheets_service).to receive(:update_spreadsheet_value)

      allow_any_instance_of(described_class).to receive(:sheets_service).and_return(sheets_service)

      described_class.sync_listings

      expect(sheets_service).to have_received(:clear_spreadsheet_value).with('spreadsheet_123', 'Sheet1!A:Z')

      expected_range = "Sheet1!A1:C#{expected_values.length}"
      expect(sheets_service).to have_received(:update_spreadsheet_value).with(
        'spreadsheet_123',
        expected_range,
        satisfy { |value_range| value_range.respond_to?(:values) && value_range.values == expected_values },
        hash_including(value_input_option: 'RAW')
      )
    end
  end
end
