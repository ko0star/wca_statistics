require_relative "../core/statistic"

class AverageEventCountByCompetition < Statistic
  def initialize
    @title_ko = "국내 대회별 1인당 평균 출전 종목 수"
    @title = "Average event count by competition"
    @note_ko = "국내 대회 참가자 한 명이 평균 몇 종목에 출전했는지 보여 줍니다. 같은 종목의 여러 라운드는 한 번만 셉니다."
    @note = "The average number of distinct events entered per competitor at each competition in Korea. Multiple rounds of the same event count once."
    @table_header = { "Competition" => :left, "Average event count" => :right, "Competitors" => :right, "Country" => :left }
  end

  def query
    <<-SQL
      SELECT
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, ')') competition_link,
        AVG(event_count) average_event_count,
        COUNT(*) competitors,
        country.name country
      FROM (
        SELECT
          competition_id,
          person_id,
          COUNT(DISTINCT event_id) event_count
        FROM results
        GROUP BY competition_id, person_id
      ) AS competitors_with_event_count
      JOIN competitions competition ON competition.id = competition_id
       AND competition.country_id = 'Korea'
      JOIN countries country ON country.id = competition.country_id
      GROUP BY competition_id
      ORDER BY average_event_count DESC
      LIMIT 100
    SQL
  end

  def transform(query_results)
    query_results
      .map do |result|
        [result["competition_link"], "%0.2f" % result["average_event_count"], result["competitors"], result["country"]]
      end
  end
end
