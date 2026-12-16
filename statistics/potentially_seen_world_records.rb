require_relative "../core/statistic"

class PotentiallySeenWorldRecords < Statistic
  def initialize
    @title_ko = "참가한 대회에서 나온 세계 기록 수"
    @title = "Potentially seen world records"
    @note_ko = "선수가 참가한 대회에서 세워진 세계 기록을 셉니다. 실제로 현장에서 목격했는지는 확인할 수 없습니다."
    @note = "Counts world records set at competitions the person attended. Attendance alone does not confirm that the person saw the record."
    @table_header = { "WRs" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        potentially_seen_wrs_count,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_name
      FROM (
        SELECT
          person_id,
          SUM(wrs_count) potentially_seen_wrs_count
        FROM (SELECT DISTINCT person_id, competition_id FROM results) AS person_with_competition
        JOIN (
          SELECT
            competition_id,
            SUM((IF(regional_single_record = 'WR', 1, 0) + IF(regional_average_record = 'WR', 1, 0))) wrs_count
          FROM results
          GROUP BY competition_id
          HAVING wrs_count > 0
        ) AS wrs_count_by_competition ON person_with_competition.competition_id = wrs_count_by_competition.competition_id
        GROUP BY person_id
      ) AS potentially_seen_wrs_count_by_person
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      ORDER BY potentially_seen_wrs_count DESC
      LIMIT 100
    SQL
  end
end
