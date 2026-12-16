require_relative "../core/statistic"

class MostPodiumsAtSingleCompetition < Statistic
  def initialize
    @title_ko = "한 대회 최다 입상 종목 수"
    @title = "Most podiums at a single competition"
    @note_ko = "한국 선수가 한 대회에서 세 종목 이상 입상한 경우를 집계합니다."
    @note = "Lists Korean competitors who placed in the top three in at least three event finals at one competition."
    @table_header = { "Podiums" => :right, "Person" => :left, "Competition" => :left }
  end

  def query
    <<-SQL
      SELECT
        podiums_count,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person,
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, '/results/podiums)') competition
      FROM (
        SELECT
          COUNT(*) podiums_count,
          person_id,
          competition_id
        FROM results
        WHERE 1
          AND round_type_id IN ('f', 'c')
          AND best > 0
          AND pos IN (1, 2, 3)
        GROUP BY person_id, competition_id
        HAVING podiums_count >= 3
        ORDER BY podiums_count DESC
      ) AS podiums_count_by_person_by_competition
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      JOIN competitions competition ON competition.id = competition_id
      ORDER BY podiums_count DESC, person.name, competition.start_date
    SQL
  end
end
