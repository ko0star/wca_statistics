require_relative "../core/grouped_statistic"
require_relative "../core/events"
require_relative "../core/solve_time"

class BestFirstSingle < GroupedStatistic
  def initialize
    @title_ko = "종목별 첫 시도 단일 기록 순위"
    @title = "Best first single"
    @note_ko = "해당 종목에 처음 출전한 첫 라운드의 첫 번째 시도가 유효한 경우만 비교합니다."
    @note = "Ranks successful first attempts from each competitor’s first round in the event."
    @table_header = { "First single" => :right, "Person": :left }
  end

  def query
    <<-SQL
      SELECT
        event_id,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        ra.value single
      FROM results
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      JOIN competitions competition ON competition.id = competition_id
      JOIN round_types round_type ON round_type.id = round_type_id
      JOIN result_attempts ra ON ra.result_id = results.id AND ra.attempt_number = 1
      ORDER BY competition.start_date, round_type.rank
    SQL
  end

  def transform(query_results)
    Events::ALL.map do |event_id, event_name|
      results = query_results
        .select { |result| result["event_id"] == event_id }
        .group_by { |result| result["person_link"] }
        .map { |person_link, results| results.first }
        .select { |result| result["single"] > 0 }
        .sort_by! { |result| result["single"] }
        .first(20)
        .map! do |result|
          single_solve_time = SolveTime.new(event_id, :single, result["single"]).clock_format
          [single_solve_time, result["person_link"]]
        end
      [event_name, results]
    end
  end
end
