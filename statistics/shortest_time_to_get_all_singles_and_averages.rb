require_relative "abstract/event_completion"

class ShortestTimeToGetAllSinglesAndAverages < EventCompletion
  def initialize
    super(averages: true)
  end
end
