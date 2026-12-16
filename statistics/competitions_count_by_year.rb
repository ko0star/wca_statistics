require_relative "../core/statistic"

class CompetitionsCountByYear < Statistic
  def initialize
    @title_ko = "연도별 국내 대회 수"
    @title = "Competitions count by year"
    @note_ko = "종료 후 결과가 등록된 국내 대회를 시작 연도별로 집계합니다."
    @note = "Counts completed competitions in Korea with published results, grouped by the year they started."
    @table_header = { "Competitions" => :center, "Year" => :right, "List on WCA" => :center }
  end

  def query
    <<-SQL
      SELECT
        COUNT(*) competitions_count,
        YEAR(start_date) year,
        CONCAT('[List](https://www.worldcubeassociation.org/competitions?state=custom&region=KR&from_date=', MIN(start_date), '&to_date=', MAX(end_date), ')') list_link
      FROM competitions
      WHERE show_at_all = 1 AND cancelled_at IS NULL
        AND country_id = 'Korea'
        AND end_date <= CURDATE()
        AND EXISTS (SELECT 1 FROM results WHERE results.competition_id = competitions.id)
      GROUP BY year
      ORDER BY competitions_count DESC, year DESC
    SQL
  end
end
