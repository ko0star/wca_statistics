require_relative "../core/statistic"

class MostAttendedCompetitionsInSingleMonth < Statistic
  def initialize
    @title_ko = "한 달 최다 대회 참가"
    @title = "Most attended competitions in a single month"
    @note_ko = "같은 해 같은 달에 시작한 대회에 세 번 이상 참가한 경우를 집계합니다. 한 대회에서 여러 종목에 출전해도 한 번만 셉니다."
    @note = "Counts distinct competitions starting in the same calendar month. Only months with at least three competitions for that person are shown."
    @table_header = { "Competitions" => :right, "Person" => :left, "Month" => :left, "Year" => :left, "List" => :left }
  end

  def query
    <<-SQL
      SELECT
        attended_within_month,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        month_name,
        competitions_year,
        competition_links
      FROM (
        SELECT
          COUNT(*) attended_within_month,
          person_id,
          MONTHNAME(competition.start_date) month_name,
          YEAR(competition.start_date) competitions_year,
          GROUP_CONCAT(
            CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, ')')
            ORDER BY competition.start_date ASC
            SEPARATOR ', '
          ) competition_links
        FROM (
          SELECT DISTINCT competition_id, person_id
          FROM results
        ) AS results
        JOIN competitions competition ON competition.id = competition_id
        GROUP BY person_id, YEAR(competition.start_date), month_name
        HAVING attended_within_month >= 3
      ) AS comps_within_single_month_by_person
      JOIN persons person ON person.wca_id = person_id AND sub_id = 1
       AND person.country_id = 'Korea'
      ORDER BY attended_within_month DESC, person.name
    SQL
  end
end
