require_relative "abstract/record_streaks"

class LongestStreakOfNationalRecords < RecordStreaks
  def initialize
    super(region: "national", records: %w(NR AsR WR), scope: "r.country_id = 'Korea'")
  end
end
