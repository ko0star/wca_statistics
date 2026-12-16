require_relative "abstract/record_streaks"

class LongestStreakOfAsianRecords < RecordStreaks
  def initialize
    super(region: "Asian", records: %w(AsR WR), scope: "country.continent_id = '_Asia'")
  end
end
