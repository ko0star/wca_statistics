require_relative "../core/grouped_statistic"
require_relative "../core/events"
require_relative "../core/solve_time"

class BestResultOffPodium < GroupedStatistic
  def initialize
    @title_ko = "입상을 놓친 최고 기록"
    @title = "Best result not providing a podium"
    @note_ko = "결승에서 4위 이하를 기록한 한국 선수의 성적을 종목별로 비교합니다."
    @note = "Compares results by Korean competitors who finished fourth or lower in a final."
    @table_header = { "Person" => :left, "Single" => :right, "Average" => :right, "Competition" => :left, "Place" => :center }
  end

  def query
    <<-SQL
      SELECT
        format.sort_by,
        format.sort_by_second,
        results.id result_id,
        results.event_id,
        best single,
        average,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, '/results/all#e', results.event_id, '_', round_type_id, ')') podium_link,
        pos place
      FROM results
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      JOIN competitions competition ON competition.id = competition_id
      JOIN preferred_formats preferred_format ON preferred_format.event_id = results.event_id AND ranking = 1
      JOIN formats format ON format.id = preferred_format.format_id
      WHERE round_type_id IN ('c', 'f') AND pos > 3
    SQL
  end

  def transform(query_results)
    Events::ALL.map do |event_id, event_name|
      results = query_results
        .select { |result| result["event_id"] == event_id }
        .each do |result|
          result["single"] = SolveTime.new(event_id, :single, result["single"])
          result["average"] = SolveTime.new(event_id, :average, result["average"])
        end
        .sort_by! do |result|
          [result[result["sort_by"]], result[result["sort_by_second"]]]
        end
        .uniq { |result| result["result_id"] }
        .first(20)
        .map! do |result|
          result[result["sort_by"]] = "**#{result[result["sort_by"]].clock_format}**"
          result[result["sort_by_second"]] = result[result["sort_by_second"]].clock_format
          [result["person_link"], result["single"], result["average"], result["podium_link"], result["place"]]
        end
      [event_name, results]
    end
  end
end
