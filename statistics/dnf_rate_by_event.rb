require_relative "../core/statistic"
require_relative "../core/events"

class DnfRateByEvent < Statistic
  def initialize
    @title_ko = "종목별 실패율(DNF)"
    @title = "DNF rate by event"
    @note_ko = "한국 선수의 전체 시도에서 미시도(DNS)를 제외한 뒤, 실패(DNF)가 차지하는 비율을 계산합니다."
    @note = "The percentage of Korean competitors’ attempts that ended in DNF, excluding DNS attempts."
    @table_header = { "DNF rate" => :right, "Event" => :left, "DNFs" => :right, "Attempts" => :right }
  end

  def query
    <<-SQL
      SELECT
        event_id,
        SUM(CASE WHEN ra.value = -1 THEN 1 ELSE 0 END) dnfs,
        SUM(CASE WHEN ra.value != -2 THEN 1 ELSE 0 END) attempts
      FROM results result
      JOIN persons person ON person.wca_id = result.person_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      JOIN result_attempts ra ON ra.result_id = result.id
      GROUP BY event_id
    SQL
  end

  def transform(query_results)
    query_results
      .each { |result| result["dnf_rate"] = 100.0 * result["dnfs"] / result["attempts"] }
      .sort_by! { |result| -result["dnf_rate"] }
      .map! do |result|
        ["%0.2f %%" % result["dnf_rate"], Events::ALL[result["event_id"]], result["dnfs"], result["attempts"]]
      end
  end
end
