require_relative "abstract/championship_rankings"

class WorldChampionshipSingleRankings < ChampionshipRankings
  def initialize
    super(championship: "world", type: :single)
  end
end
