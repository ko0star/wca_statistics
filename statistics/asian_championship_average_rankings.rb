require_relative "abstract/championship_rankings"

class AsianChampionshipAverageRankings < ChampionshipRankings
  def initialize
    super(championship: "_Asia", type: :average)
  end
end
