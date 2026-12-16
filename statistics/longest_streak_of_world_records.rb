require_relative "abstract/record_streaks"

class LongestStreakOfWorldRecords < RecordStreaks
  def initialize
    super(region: "world", records: %w(WR), scope: "TRUE")
  end
end
