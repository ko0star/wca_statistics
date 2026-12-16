require_relative "./abstract/rankings"

class RollingYearRankings < Rankings
  def initialize
    super(
      title_ko: "최근 1년 종목별 기록 순위",
      note_ko: "오늘로부터 365일 전을 포함해 그 이후에 시작한 대회의 기록을 집계합니다.",
      title: "Rolling year rankings",
      note: "Includes competitions starting on or after the date 365 days ago.",
      condition: <<-SQL
        WHERE competition.start_date >= DATE_SUB(CURDATE(), INTERVAL 365 DAY)
      SQL
    )
  end
end
