require_relative "../core/grouped_statistic"
require_relative "../core/events"
require_relative "../core/solve_time"

class MovingAverage < GroupedStatistic
  def initialize
    @title_ko = "평균 기록의 지수이동평균"
    @title = "Moving average"
    @note_ko = "최근 대회의 평균 기록에 더 큰 가중치를 둡니다. 한 라운드씩 거슬러 올라갈 때마다 가중치가 0.8배가 되어 최근 5개 기록의 영향이 큽니다. 유효한 평균이 5개 이상인 선수만 포함합니다."
    @note = "This exponential moving average gives more weight to recent round averages. Each older result receives 0.8 times the weight of the next one, emphasizing the latest five results. At least five valid averages are required."
    @table_header = { "Moving average" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        event_id,
        average
      FROM results result
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      JOIN competitions competition ON competition.id = competition_id
      JOIN round_types round_type ON round_type.id = round_type_id
      WHERE average > 0 AND event_id NOT IN ('333bf', '333mbf', '333mbo', '444bf', '555bf')
      ORDER BY competition.start_date, round_type.rank
    SQL
  end

  def transform(query_results)
    Events::ALL.map do |event_id, event_name|
      results = query_results
        .select { |result| result["event_id"] == event_id }
        .group_by { |result| result["person_link"] }
        .select { |person_link, results| results.length >= 5 } # Arbitrarily remove people with less than 5 averages, as there is not enough data to base on.
        .map do |person_link, results|
          average = moving_average(results.map { |result| result["average"] })
          [average, person_link]
        end
        .sort_by! { |average, person_link| average }
        .first(50)
        .map do |average, person_link|
          solve_time = SolveTime.new(event_id, :average, average)
          [solve_time.clock_format, person_link]
        end
      [event_name, results]
    end
  end

  # Exponentially weighted average with bias correction.
  def moving_average(numbers)
    alpha = 0.8
    average = numbers.reduce(0) do |average, number|
      average * alpha + (1 - alpha) * number
    end
    corrected = average / (1 - alpha ** numbers.length) # Apply bias correction.
    corrected.round
  end
end
