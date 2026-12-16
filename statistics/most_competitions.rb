require_relative "../core/statistic"

class MostCompetitions < Statistic
  def initialize
    @title_ko = "대회 참가 횟수가 가장 많은 선수"
    @title = "Most competitions"
    @note_ko = "한국 선수가 참가한 국내외 대회 수를 합산합니다. 같은 대회에서 여러 종목이나 라운드에 출전해도 한 번만 셉니다."
    @note = "Counts each competition attended by a Korean competitor worldwide once, regardless of the number of events or rounds entered."
    @table_header = { "Competitions" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        competitions,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link
      FROM (
        SELECT
          person_id,
          COUNT(DISTINCT competition_id) competitions
        FROM results result
        JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
         AND person.country_id = 'Korea'
        GROUP BY person_id
        ORDER BY competitions DESC
        LIMIT 100
      ) AS competitions_by_person
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
      ORDER BY competitions DESC, person.name
    SQL
  end
end
