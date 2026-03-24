# EF Challenge – Listings Sync (Rails)

This app integrates three sync flows:
- Empire Flippers → Database: fetch and store listings
- Database → HubSpot: create Deals for “For Sale” listings
- Database → Google Sheets: daily export of basic listing data

## Features

- Empire Flippers ingestion
  - Service: `EmpireFlippersApi.fetch_and_save_listings`
  - Endpoint: https://api.empireflippers.com/api/v1/listings/list
  - Persists to `properties` table: `listing_number`, `public_title`, `listing_price`, `listing_status`, `summary`, `hubspot_deal_id`

- HubSpot sync
  - Service: `HubspotSyncService.sync_deals`
  - Creates Deals only for `listing_status: "For Sale"` and `hubspot_deal_id: nil`
  - Properties:
    - dealname: `Listing #{listing_number}`
    - amount: `listing_price`
    - closedate: `30.days.from_now.iso8601`
    - description: `summary`
  - Uses `hubspot-api-client` with Bearer token

- Google Sheets export (daily)
  - Service: `GoogleSheetsSyncService.sync_listings`
  - Clears the sheet range and writes:
    - Header: `Listing # | Listing Price | Summary`
    - One row per `Property` ordered by `listing_number`
  - Auth via service account keyfile
  - A1 notation is validated and sheet names are safely quoted

- Background execution
  - Job: `DailyListingsSyncJob` runs:
    1) Empire Flippers fetch
    2) HubSpot sync
    3) Google Sheets export
  - Scheduled via `config/sidekiq.yml` (midnight daily)

## Prerequisites

- Ruby 3.3.x
- PostgreSQL
- Bundler
- Sidekiq + Redis
- Valid HubSpot token (Private App recommended)
- Google service account with Sheets API enabled

## Setup

```bash
bundle install
bin/rails db:setup
```

Set environment variables (e.g., in `.env` or your process manager). Minimum required:

```bash
# HubSpot
HUBSPOT_ACCESS_TOKEN=pat-xxxx # Private App token with:
#   crm.objects.deals.read
#   crm.objects.deals.write

# Google Sheets
GOOGLE_SHEETS_SPREADSHEET_ID=<spreadsheet_id_from_url>
GOOGLE_SHEETS_SHEET_NAME=Página1   # or your tab name
GOOGLE_SERVICE_ACCOUNT_KEYFILE=/absolute/path/to/service_account.json
```

Share the spreadsheet with the service account’s `client_email` as Editor.

## Running

- Rails server:

```bash
bin/rails server
```

- Manual syncs:

```bash
# Empire Flippers → DB
bin/rails runner "EmpireFlippersApi.fetch_and_save_listings"

# DB → HubSpot
bin/rails runner "HubspotSyncService.sync_deals"

# DB → Google Sheets
bin/rails runner "GoogleSheetsSyncService.sync_listings"
```

- Sidekiq (loads scheduler from config/sidekiq.yml):

```bash
bundle exec sidekiq -r ./config/environment -C config/sidekiq.yml
```

- Trigger the full pipeline asynchronously:

```bash
bin/rails runner "DailyListingsSyncJob.perform_async"
```

## Testing

- RSpec:

```bash
bundle exec rspec
```

- Service tests included:
  - `spec/services/empire_flippers_api_spec.rb` stubs the external API and asserts DB persistence
  - You can add `spec/services/google_sheets_sync_service_spec.rb` to stub `clear_values` and `update_spreadsheet_value` for write verification

## Troubleshooting

- HubSpot 401/403:
  - Ensure `HUBSPOT_ACCESS_TOKEN` is a Private App token with required scopes
  - Verify the Sidekiq process receives the same env vars as your shell

- Google Sheets 400 range errors:
  - Ensure `GOOGLE_SHEETS_SHEET_NAME` matches the tab exactly (accents/spaces)
  - Clear uses a bounded range: `'Sheet'!A1:Z5000`
  - Quoting is automatic for special names

- Google Sheets 403:
  - Share the sheet with the service account `client_email` (Editor)

## Code Map

- Services
  - `app/services/empire_flippers_api.rb`
  - `app/services/hubspot_sync_service.rb`
  - `app/services/google_sheets_sync_service.rb`
- Job
  - `app/jobs/daily_listings_sync_job.rb`
- Scheduling
  - `config/sidekiq.yml`
- Model
  - `app/models/property.rb` + `db/migrate/*create_properties*.rb`

## Security

- Never commit tokens or keyfiles
- `.env` is gitignored
- Rotate any credential that may have been exposed