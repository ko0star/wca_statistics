require_relative "./abstract/rankings"

class YearlyRankings < Rankings
  def initialize
    super(
      title_ko: "올해의 종목별 기록 순위",
      note_ko: "올해 시작한 대회에서 나온 기록만 집계합니다.",
      title: "Yearly rankings",
      note: "By definition these rankings include only results from the current year.",
      condition: <<-SQL
        WHERE YEAR(competition.start_date) = YEAR(CURDATE())
      SQL
    )
  end
end
