require "google/apis/sheets_v4"
require "googleauth"

class GoogleSheetsSyncService
  SHEETS_SCOPE = "https://www.googleapis.com/auth/spreadsheets"

  def self.sync_listings
    new.sync_listings
  end

  def initialize(
    spreadsheet_id: ENV.fetch("GOOGLE_SHEETS_SPREADSHEET_ID"),
    sheet_name: ENV.fetch("GOOGLE_SHEETS_SHEET_NAME", "Sheet1"),
    service_account_keyfile: ENV.fetch("GOOGLE_SERVICE_ACCOUNT_KEYFILE")
  )
    @spreadsheet_id = spreadsheet_id
    @sheet_name = sheet_name.to_s.strip
    @service_account_keyfile = service_account_keyfile.to_s.strip
  end

  def sync_listings
    rows = Property.order(:listing_number).pluck(:listing_number, :listing_price, :summary)

    values = [ [ "Listing #", "Listing Price", "Summary" ] ]
    rows.each do |listing_number, listing_price, summary|
      values << [ listing_number, listing_price, summary ]
    end

    sheets_service.clear_values(@spreadsheet_id, "#{a1_sheet_name}!A1:Z5000")

    range = "#{a1_sheet_name}!A1:C#{values.length}"
    value_range = Google::Apis::SheetsV4::ValueRange.new(values: values)
    sheets_service.update_spreadsheet_value(
      @spreadsheet_id,
      range,
      value_range,
      value_input_option: "RAW"
    )
  end

  private

  def a1_sheet_name
    escaped = @sheet_name.to_s.gsub("'", "''")
    "'#{escaped}'"
  end

  def sheets_service
    @sheets_service ||= begin
      service = Google::Apis::SheetsV4::SheetsService.new
      service.authorization = google_authorization
      service
    end
  end

  def google_authorization
    keyfile = @service_account_keyfile.to_s.strip
    raise ArgumentError, "Missing GOOGLE_SERVICE_ACCOUNT_KEYFILE" if keyfile.empty?
    raise ArgumentError, "Google service account keyfile not found: #{keyfile}" unless File.file?(keyfile)

    File.open(keyfile, "r") do |io|
      Google::Auth::ServiceAccountCredentials.make_creds(
        json_key_io: io,
        scope: SHEETS_SCOPE
      )
    end
  end
end
