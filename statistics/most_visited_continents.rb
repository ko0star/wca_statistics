require_relative "../core/statistic"
require_relative "abstract/competition_locations"

class MostVisitedContinents < Statistic
  include CompetitionLocations

  def initialize
    @title_ko = "가장 많은 대륙에서 출전한 선수"
    @title = "Most visited continents"
    @note_ko = "개최 국가가 확인되는 대회만 집계합니다. 여러 국가에서 열린 대회는 제외합니다."
    @note = "Only competitions with a known host country are counted. Multi-country competitions are excluded."
    @table_header = { "Continents" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        visited_continents,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link
      FROM (
        SELECT
          person_id,
          COUNT(DISTINCT continent_id) visited_continents
        FROM results
        JOIN competitions competition ON competition.id = competition_id
        JOIN countries country ON country.id = competition.country_id
        WHERE NOT (#{multi_country_competition})
        GROUP BY person_id
        HAVING visited_continents >= 2
      ) AS people_with_visited_continents
      JOIN persons person ON person.wca_id = person_id AND sub_id = 1
       AND person.country_id = 'Korea'
      ORDER BY visited_continents DESC, person.name, person.wca_id
    SQL
  end
end
