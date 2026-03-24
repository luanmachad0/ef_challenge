class DailyListingsSyncJob
  include Sidekiq::Job

  def perform
    EmpireFlippersApi.fetch_and_save_listings
    HubspotSyncService.sync_deals
    GoogleSheetsSyncService.sync_listings
  end
end
