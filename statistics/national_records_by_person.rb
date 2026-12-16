require_relative "../core/statistic"

class NationalRecordsByPerson < Statistic
  def initialize
    @title_ko = "선수별 한국 기록 수립 횟수"
    @title = "National records count by person"
    @note_ko = "한국 대표로 세운 한국 기록은 단일과 평균을 각각 한 건으로 셉니다. 아시아 기록과 세계 기록도 포함합니다."
    @note = "Counts national records set while representing Korea, including Asian and world records. Singles and averages count separately."
    @table_header = { "NRs" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        nrs_count,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link
      FROM (
        SELECT
          person_id,
          SUM((IF(regional_single_record IN ('NR', 'AsR', 'WR'), 1, 0) + IF(regional_average_record IN ('NR', 'AsR', 'WR'), 1, 0))) nrs_count
        FROM results
        WHERE country_id = 'Korea'
        GROUP BY person_id
        HAVING nrs_count > 0
      ) AS records_count_by_person
      JOIN persons person ON person.wca_id = person_id AND sub_id = 1
      ORDER BY nrs_count DESC, person.name
    SQL
  end
end
