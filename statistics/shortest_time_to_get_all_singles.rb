require_relative "abstract/event_completion"

class ShortestTimeToGetAllSingles < EventCompletion
  def initialize
    super(averages: false)
  end
end
