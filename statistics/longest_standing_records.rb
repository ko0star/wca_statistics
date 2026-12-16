require_relative "../core/grouped_statistic"
require_relative "../core/events"
require_relative "../core/solve_time"

class LongestStandingRecords < GroupedStatistic
  def initialize
    @title_ko = "가장 오래 유지된 한국 기록"
    @title = "Longest standing national records"
    @note_ko = "대회 시작일부터 더 좋은 한국 기록이 나온 대회의 시작일 또는 데이터 추출일까지의 일수를 셉니다. 동률은 유지 기간을 끊지 않습니다."
    @note = "Days from the competition start until the next strictly better Korean record or the database export date. Ties do not end a record."
    @table_header = { "Event" => :left, "Type" => :left, "Days" => :right, "Result" => :right, "Person" => :left, "Competition" => :left }
  end

  def query
    <<-SQL
      SELECT
        regional_single_record,
        regional_average_record,
        best single,
        average,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, '/results/by_person#', person.wca_id, ')') results_link,
        competition.start_date competition_date,
        event_id
      FROM results result
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
       AND result.country_id = 'Korea'
      JOIN competitions competition ON competition.id = competition_id
      WHERE regional_single_record IN ('NR', 'AsR', 'WR')
         OR regional_average_record IN ('NR', 'AsR', 'WR')
      ORDER BY competition_date
    SQL
  end

  def transform(query_results)
    export_date = Time.parse(Database.metadata.fetch("export_timestamp")).to_date
    {
      "National" => %w(NR AsR WR)
    }.map do |region, record_ids|
      results = %w(single average).flat_map do |type|
        query_results
          .select do |result|
            record_ids.include?(result["regional_#{type}_record"]) &&
            Events::OFFICIAL.has_key?(result["event_id"])
          end
          .group_by { |result| result["event_id"] }
          .flat_map do |event_id, results|
            results.each do |result_1|
              better_result = results.find do |result_2|
                result_2["competition_date"] >= result_1["competition_date"] && result_2[type] < result_1[type]
              end
              better_date = better_result ? better_result["competition_date"] : export_date
              result_1["days"] = better_date - result_1["competition_date"]
            end
            results
          end
          .map! do |result|
            event_name = Events::ALL[result["event_id"]]
            solve_time = SolveTime.new(result["event_id"], type, result[type])
            [event_name, type.capitalize, result["days"].to_i, solve_time.clock_format, result["person_link"], result["results_link"]]
          end
        end
        .sort_by! { |event, type, days, *rest| -days }
        .map! { |event, type, days, *rest| [event, type, "**#{days}**", *rest] }
      [region, results]
    end
  end
end
