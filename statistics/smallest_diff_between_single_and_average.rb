require_relative "../core/grouped_statistic"
require_relative "../core/events"
require_relative "../core/solve_time"

class SmallestDiffBetweenSingleAndAverage < GroupedStatistic
  def initialize
    @title_ko = "단일과 평균 기록의 최소 차이"
    @title = "Smallest difference between a single and an average"
    @note_ko = "같은 라운드의 최고 단일 기록과 평균 기록을 비교합니다. 최소회전수(FMC)는 단일 기록이 정수여서 평균과 같아지기 쉬우므로 제외합니다."
    @note = "Compares the best single and average in the same round. FMC is excluded because whole-move singles often equal the mean."
    @table_header = { "Diff" => :right, "Person" => :left, "Single" => :right, "Average" => :right, "Results" => :left }
  end

  def query
    <<-SQL
      SELECT
        event_id,
        best single,
        average,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, '/results/by_person#', person.wca_id, ')') results_link
      FROM results
      JOIN persons person ON person.wca_id = person_id AND sub_id = 1
       AND person.country_id = 'Korea'
      JOIN competitions competition ON competition.id = competition_id
      WHERE event_id != '333fm' AND average > 0
    SQL
  end

  def transform(query_results)
    Events::ALL.map do |event_id, event_name|
      results = query_results
        .select { |result| result["event_id"] == event_id }
        .each { |result| result["diff"] = result["average"] - result["single"] }
        .sort_by! { |result| [result["diff"], result["average"], result["single"]] }
        .first(20)
        .map do |result|
          diff = "%0.2f" % (result["diff"] / 100.0)
          single_solve_time = SolveTime.new(result["event_id"], :single, result["single"]).clock_format
          average_solve_time = SolveTime.new(result["event_id"], :average, result["average"]).clock_format
          [diff, result["person_link"], single_solve_time, average_solve_time, result["results_link"]]
        end
      [event_name, results]
    end
  end
end
