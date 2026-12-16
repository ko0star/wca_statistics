require_relative "../core/statistic"

class CompleteCompetitionWinners < Statistic
  def initialize
    @title_ko = "한 대회 전 종목 우승자"
    @title = "Complete competition winners"
    @note_ko = "두 종목 이상 열린 대회에서 모든 종목의 우승자가 한 명인 경우만 집계합니다."
    @note = "Includes competitions with at least two events where the same competitor was the sole winner across all events."
    @table_header = { "Events count" => :right, "Person" => :left, "Citizen of" => :left, "Competition" => :left }
  end

  def query
    <<-SQL
      SELECT
        events_count,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        country.name,
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, ')') competition_link
      FROM (
        SELECT
          competition_id,
          GROUP_CONCAT(DISTINCT person_id) person_id,
          COUNT(DISTINCT event_id) events_count
        FROM results
        WHERE round_type_id IN ('c', 'f') AND pos = 1 AND best > 0
        GROUP BY competition_id
        HAVING COUNT(DISTINCT person_id) = 1 AND events_count >= 2
      ) AS competitions_with_complete_winners
      JOIN persons person ON person.wca_id = person_id AND sub_id = 1
       AND person.country_id = 'Korea'
      JOIN competitions competition ON competition.id = competition_id
      JOIN countries country ON country.id = person.country_id
      ORDER BY events_count DESC, person.name
    SQL
  end
end
