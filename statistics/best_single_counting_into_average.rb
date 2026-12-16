require_relative "../core/grouped_statistic"
require_relative "../core/events"
require_relative "../core/solve_time"

class BestSingleCountingIntoAverage < GroupedStatistic
  def initialize
    @title_ko = "5회 평균에 반영된 최고 단일 기록"
    @title = "Best single counting into an average of 5"
    @note_ko = "유효한 5회 평균에서 가장 좋은 시도와 가장 나쁜 시도를 하나씩 제외한 뒤, 평균에 반영된 세 기록을 비교합니다."
    @note = "For each valid average of five, the best and worst attempts are dropped. The remaining three attempts are ranked individually."
    @table_header = { "Counting" => :right, "Person" => :left, "Competition" => :left }
  end

  def query
    <<-SQL
      SELECT
        event_id,
        (SELECT GROUP_CONCAT(ra.value ORDER BY ra.attempt_number)
         FROM result_attempts ra WHERE ra.result_id = results.id) attempts,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, '/results/by_person#', person.wca_id, ')') results_link
      FROM results
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      JOIN competitions competition ON competition.id = competition_id
      WHERE format_id = 'a' AND results.average > 0
    SQL
  end

  def transform(query_results)
    Events::ALL.map do |event_id, event_name|
      results = query_results
        .select { |result| result["event_id"] == event_id }
        .flat_map do |result|
          counting_solves = result["attempts"].split(",").map(&:to_i).sort_by! { |value| [value > 0 ? 0 : 1, value] }[1...-1]
          counting_solves
            .select { |solve| solve > 0 }
            .map { |solve| [solve, result["person_link"], result["results_link"]] }
        end
        .sort_by! { |solve, person_link, results_link| solve }
        .first(20)
        .map! do |solve, person_link, results_link|
          solve_time = SolveTime.new(event_id, :single, solve)
          [solve_time.clock_format, person_link, results_link]
        end
      [event_name, results]
    end
  end
end
