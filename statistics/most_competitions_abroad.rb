require_relative "../core/statistic"
require_relative "abstract/competition_locations"

class MostCompetitionsAbroad < Statistic
  include CompetitionLocations

  def initialize
    @title_ko = "해외 대회 참가 횟수가 가장 많은 선수"
    @title = "Most competitions abroad"
    @note_ko = "개최 국가를 확인할 수 있는 대회 중 한국 밖에서 열린 대회만 집계합니다."
    @note = "Counts competitions outside Korea with a known host country."
    @table_header = { "Competitions" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        competitions_abroad,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_name
      FROM (
        SELECT
          person_id,
          COUNT(DISTINCT competition_id) competitions_abroad
        FROM results result
        JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
         AND person.country_id = 'Korea'
        JOIN competitions competition ON competition.id = competition_id
        WHERE competition.country_id <> 'Korea'
          AND NOT (#{multi_country_competition})
        GROUP BY person_id
        ORDER BY competitions_abroad DESC
        LIMIT 100
      ) AS person_ids_with_competitions_abroad
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
      ORDER BY competitions_abroad DESC
    SQL
  end
end
