require_relative "../core/grouped_statistic"

class MostCompletedSolves < GroupedStatistic
  def initialize
    @title_ko = "최다 성공 횟수"
    @title = "Most completed solves"
    @note_ko = "첫 두 표는 한국 선수의 국내외 대회별 실적과 국내 대회 전체 참가자의 실적입니다. 나머지 표는 한국 선수의 국내외 기록을 집계합니다. 시도 횟수에는 성공과 실패(DNF)가 포함됩니다."
    @note = "The first two tables compare Korean competitors worldwide and all competitors at events in Korea, respectively. The other tables cover Korean competitors worldwide. Attempts include successful solves and DNFs."
    @table_header = { "" => :left, "Solves" => :right, "Attempts" => :right }
  end

  def query
    # Start with the union of the two populations before reading individual attempts.
    <<-SQL
      WITH included_results AS (
        SELECT r.id FROM results r
        JOIN persons p ON p.wca_id = r.person_id AND p.sub_id = 1
        WHERE p.country_id = 'Korea'
        UNION
        SELECT r.id FROM results r
        JOIN competitions c ON c.id = r.competition_id
        WHERE c.country_id = 'Korea'
      )
      SELECT STRAIGHT_JOIN
        person.country_id person_country,
        competition.country_id competition_country,
        (SELECT COUNT(*) FROM result_attempts a WHERE a.result_id = result.id AND a.value > 0) completed_count,
        (SELECT COUNT(*) FROM result_attempts a WHERE a.result_id = result.id AND a.value = -1) dnfs_count,
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, ')') competition_link,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        country.name country,
        continent.name continent,
        YEAR(competition.start_date) year,
        event.name event
      FROM included_results
      JOIN results result ON result.id = included_results.id
      JOIN persons person ON person.wca_id = person_id AND sub_id = 1
      JOIN competitions competition ON competition.id = competition_id
      JOIN countries country ON country.id = competition.country_id
      JOIN continents continent ON continent.id = continent_id
      JOIN events event ON event.id = event_id
    SQL
  end

  def transform(query_results)
    korean = query_results.select { |row| row["person_country"] == korea_country_id }
    domestic = query_results.select { |row| row["competition_country"] == korea_country_id }
    [
      ["Korean competitors at any competition", totals(korean, "competition_link")],
      ["All competitors at competitions in Korea", totals(domestic, "competition_link")],
      ["Person", totals(korean, "person_link")],
      ["Country", totals(korean, "country")],
      ["Continent", totals(korean, "continent")],
      ["Year", totals(korean, "year")],
      ["Event", totals(korean, "event")]
    ]
  end

  def totals(rows, field)
    rows.group_by { |row| row[field] }.map do |label, group|
      completed = group.sum { |row| row["completed_count"] }
      attempts = completed + group.sum { |row| row["dnfs_count"] }
      [label, completed, attempts]
    end.sort_by { |label, completed, attempts| [-completed, attempts, label] }
       .first(20)
       .map { |label, completed, attempts| [label, "**#{completed}**", attempts] }
  end
end
