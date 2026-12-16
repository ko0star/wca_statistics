require_relative "../core/grouped_statistic"
require_relative "../core/events"
require_relative "../core/solve_time"

class MostFrequentResults < GroupedStatistic
  def initialize
    @title_ko = "종목별로 가장 자주 나온 기록"
    @title = "Most frequent results"
    @note_ko = "한국 선수의 성공한 시도 중 같은 기록이 몇 번 나왔는지 종목별로 집계합니다."
    @note = "Counts how often each result occurred among successful attempts by Korean competitors in each event."
    @table_header = { "Count" => :right, "Result" => :right }
  end

  def query
    <<-SQL
      SELECT
        event_id,
        ra.value
      FROM results
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      JOIN result_attempts ra ON ra.result_id = results.id
      WHERE event_id != '333mbo'
    SQL
  end

  def transform(query_results)
    Events::ALL.map do |event_id, event_name|
      counts_with_results = query_results
        .select { |result| result["event_id"] == event_id }
        .select { |result| result["value"] > 0 }
        .group_by { |result| result["value"] }
        .map { |value, results| [value, results.length] }
        .sort_by { |value, count| -count }
        .first(20)
        .map { |value, count| [count, SolveTime.new(event_id, :single, value).clock_format] }
      [event_name, counts_with_results]
    end
  end
end
