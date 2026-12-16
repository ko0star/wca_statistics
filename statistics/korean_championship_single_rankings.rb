require_relative "abstract/championship_rankings"

class KoreanChampionshipSingleRankings < ChampionshipRankings
  def initialize
    super(championship: "KR", type: :single)
  end
end
