require_relative "../core/statistic"

class CompetitionsCountByMonth < Statistic
  def initialize
    @title_ko = "월별 국내 대회 수"
    @title = "Competitions count by month"
    @note_ko = "종료 후 결과가 등록된 국내 대회를 시작일의 연도와 월에 따라 집계합니다."
    @note = "Counts completed competitions in Korea with published results, grouped by the year and month of their start date."
    @table_header = { "Competitions" => :center, "Month" => :right, "List on WCA" => :center }
  end

  def query
    <<-SQL
      SELECT
        COUNT(*) competitions_count,
        DATE_FORMAT(start_date, '%Y-%m') month,
        CONCAT('[List](https://www.worldcubeassociation.org/competitions?state=custom&region=KR&from_date=', MIN(start_date), '&to_date=', MAX(end_date), ')') list_link
      FROM competitions
      WHERE show_at_all = 1 AND cancelled_at IS NULL
        AND country_id = 'Korea'
        AND end_date <= CURDATE()
        AND EXISTS (SELECT 1 FROM results WHERE results.competition_id = competitions.id)
      GROUP BY month
      ORDER BY competitions_count DESC, month DESC
    SQL
  end
end
