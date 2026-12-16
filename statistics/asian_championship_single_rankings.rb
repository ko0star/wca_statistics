require_relative "abstract/championship_rankings"

class AsianChampionshipSingleRankings < ChampionshipRankings
  def initialize
    super(championship: "_Asia", type: :single)
  end
end
