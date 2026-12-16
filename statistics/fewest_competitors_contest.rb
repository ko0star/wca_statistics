require_relative "../core/statistic"

class FewestCompetitorsContest < Statistic
  def initialize
    @title_ko = "참가자가 가장 적은 국내 대회"
    @title = "Fewest competitors contest"
    @note_ko = "실제 경기 결과가 있는 선수가 100명 이하인 국내 대회를 참가자 수가 적은 순서로 보여 줍니다."
    @note = "Lists competitions in Korea with at most 100 distinct competitors in the results, starting with the smallest."
    @table_header = { "Competitors" => :right, "Competition" => :left }
  end

  def query
    <<-SQL
      SELECT
        competitors_count,
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, ')') competition
      FROM (
        SELECT
          COUNT(DISTINCT person_id) competitors_count,
          competition_id
        FROM results
        GROUP BY competition_id
        HAVING competitors_count <= 100
      ) AS competitors_count_by_competition
      JOIN competitions competition ON competition.id = competition_id
       AND competition.country_id = 'Korea'
      ORDER BY competitors_count
    SQL
  end
end
