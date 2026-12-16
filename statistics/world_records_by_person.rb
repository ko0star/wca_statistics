require_relative "../core/statistic"

class WorldRecordsByPerson < Statistic
  def initialize
    @title_ko = "선수별 세계 기록 수립 횟수"
    @title = "World records count by person"
    @note_ko = "현재 한국 대표 선수들이 세운 세계 기록을 집계합니다. 단일 기록과 평균 기록은 따로 셉니다."
    @note = "Counts world records set by competitors who currently represent Korea. Singles and averages count separately."
    @table_header = { "WRs" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        wrs_count,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link
      FROM (
        SELECT
          person_id,
          SUM((IF(regional_single_record = 'WR', 1, 0) + IF(regional_average_record = 'WR', 1, 0))) wrs_count
        FROM results
        GROUP BY person_id
        HAVING wrs_count > 0
      ) AS wrs_count_by_person
      JOIN persons person ON person.wca_id = person_id AND sub_id = 1
       AND person.country_id = 'Korea'
      ORDER BY wrs_count DESC, person.name
    SQL
  end
end
