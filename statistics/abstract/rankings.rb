require_relative "../../core/grouped_statistic"
require_relative "../../core/events"
require_relative "../../core/solve_time"

class Rankings < GroupedStatistic
  def initialize(title:, title_ko:, note:, note_ko:, condition:)
    @condition = condition

    @title_ko = title_ko
    @title = title
    @note_ko = "#{note_ko} 단일 순위에는 해당 라운드의 모든 시도를 표시하고, 평균 순위에서는 일대일 맞대결 라운드를 제외합니다."
    @note = "#{note} Single results show all attempts. Head-to-head rounds are excluded from averages."
    @table_header = { "Person" => :left, "Result" => :right, "Country" => :left, "Competition" => :left, "Details" => :left }
  end

  def query
    <<-SQL
      SELECT
        event_id,
        best single,
        average,
        results.format_id,
        (SELECT GROUP_CONCAT(ra.value ORDER BY ra.attempt_number)
         FROM result_attempts ra WHERE ra.result_id = results.id) attempts,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, ')') competition_link,
        country.name country
      FROM results
      JOIN persons person ON person.wca_id = person_id
       AND person.sub_id = 1
       AND person.country_id = 'Korea'
      JOIN countries country ON country.id = person.country_id
      JOIN competitions competition ON competition.id = competition_id
      #{@condition}
    SQL
  end

  def transform(query_results)
    Events::ALL.flat_map do |event_id, event_name|
      %w(single average).map do |type|
        results = query_results
          .select do |result|
            result["event_id"] == event_id && result[type] > 0 &&
              !(type == "average" && result["format_id"] == "h")
          end
          .each { |result| result[type] = SolveTime.new(event_id, type, result[type]) }
          .sort_by! { |result| result[type] }
          .uniq { |result| result["person_link"] }
          .first(30)
          .map! do |result|
            result_details = result["attempts"].to_s.split(",").map do |value|
              SolveTime.new(event_id, :single, value.to_i).clock_format
            end.reject(&:empty?).join(", ")
            [result["person_link"], "**#{result[type].clock_format}**", result["country"], result["competition_link"], result_details]
          end
        ["#{event_name} - #{type.capitalize}", results]
      end
    end
  end
end
