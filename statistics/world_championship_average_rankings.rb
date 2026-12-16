require_relative "abstract/championship_rankings"

class WorldChampionshipAverageRankings < ChampionshipRankings
  def initialize
    super(championship: "world", type: :average)
  end
end
