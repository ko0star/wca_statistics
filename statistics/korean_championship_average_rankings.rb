require_relative "abstract/championship_rankings"

class KoreanChampionshipAverageRankings < ChampionshipRankings
  def initialize
    super(championship: "KR", type: :average)
  end
end
