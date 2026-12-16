require_relative "../core/statistic"
require_relative "abstract/competition_locations"

class MostVisitedCountries < Statistic
  include CompetitionLocations

  def initialize
    @title_ko = "가장 많은 국가에서 출전한 선수"
    @title = "Most visited countries"
    @note_ko = "세 나라 이상에서 대회에 참가한 선수만 표시합니다. 여러 국가에서 동시에 열린 대회는 제외합니다."
    @note = "Includes competitors who have competed in at least three countries. Multi-country competitions are excluded."
    @table_header = { "Countries" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        visited_countries,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link
      FROM (
        SELECT
          person_id,
          COUNT(DISTINCT competition.country_id) visited_countries
        FROM results result
        JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
         AND person.country_id = 'Korea'
        JOIN competitions competition ON competition.id = competition_id
        WHERE NOT (#{multi_country_competition})
        GROUP BY person_id
        HAVING visited_countries >= 3
      ) AS visited_countries_by_person
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
      ORDER BY visited_countries DESC, person.name, person.wca_id
    SQL
  end
end
