require_relative "../core/statistic"

class AsianRecordsByPerson < Statistic
  def initialize
    @title_ko = "선수별 아시아 기록 수립 횟수"
    @title = "Asian records count by person"
    @note_ko = "한국 대표로 세운 아시아 기록과 세계 기록을 합산합니다. 단일과 평균은 따로 셉니다."
    @note = "Counts Asian and world records set while representing Korea. Singles and averages count separately."
    @table_header = { "AsRs" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        asrs_count,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link
      FROM (
        SELECT
          person_id,
          SUM((IF(regional_single_record IN ('AsR', 'WR'), 1, 0) + IF(regional_average_record IN ('AsR', 'WR'), 1, 0))) asrs_count
        FROM results
        WHERE country_id = 'Korea'
        GROUP BY person_id
        HAVING asrs_count > 0
      ) AS records_count_by_person
      JOIN persons person ON person.wca_id = person_id AND sub_id = 1
      ORDER BY asrs_count DESC, person.name
    SQL
  end
end
