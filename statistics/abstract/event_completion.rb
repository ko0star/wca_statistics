require_relative "../../core/statistic"
require_relative "../../core/events"

class EventCompletion < Statistic
  SINGLE_EVENTS = Events::OFFICIAL.keys.freeze
  AVERAGE_EVENTS = (SINGLE_EVENTS - %w(333mbf)).freeze

  def initialize(averages:)
    @averages = averages
    @title_ko = averages ? "전 종목 단일·평균 기록 달성 최단 기간" : "전 종목 단일 기록 달성 최단 기간"
    @title = averages ? "Shortest time to get all singles and averages" : "Shortest time to get all singles"
    @note_ko = "첫 대회부터 FTO를 제외한 17개 종목에서 모두 유효한 단일 기록을 내기까지 걸린 기간입니다."
    @note = "Days from debut to a valid single in all 17 events, excluding FTO."
    if averages
      @note_ko = "첫 대회부터 FTO를 제외한 17개 종목의 단일 기록과 멀티 블라인드를 제외한 16개 종목의 평균 기록을 모두 달성하기까지 걸린 기간입니다."
      @note = "Days from debut to valid singles in all 17 events and averages in the 16 events with averages. FTO is excluded. Multi-Blind only requires a single."
    end
    @table_header = { "Days" => :right, "Person" => :left }
  end

  def query
    # The debut date includes all events. Only the requested event sets
    # contribute to completion, even if the database adds another event.
    finish = @averages ? "GREATEST(MAX(first_single), MAX(first_average))" : "MAX(first_single)"
    <<-SQL
      WITH first_results AS (
        SELECT r.person_id, r.event_id, MIN(c.start_date) debut,
          MIN(CASE WHEN r.best > 0 AND r.event_id IN ('#{SINGLE_EVENTS.join("', '")}')
                   THEN c.start_date END) first_single,
          MIN(CASE WHEN r.average > 0 AND r.event_id IN ('#{AVERAGE_EVENTS.join("', '")}')
                   THEN c.start_date END) first_average
        FROM persons p
        JOIN results r ON r.person_id = p.wca_id
        JOIN competitions c ON c.id = r.competition_id
        WHERE p.sub_id = 1 AND p.country_id = 'Korea'
        GROUP BY r.person_id, r.event_id
      )
      SELECT DATEDIFF(#{finish}, MIN(debut)) AS days,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person_link
      FROM first_results
      JOIN persons p ON p.wca_id = first_results.person_id AND p.sub_id = 1
      GROUP BY p.wca_id, p.name
      HAVING COUNT(first_single) = #{SINGLE_EVENTS.size}
        #{@averages ? "AND COUNT(first_average) = #{AVERAGE_EVENTS.size}" : ""}
      ORDER BY days, p.name, p.wca_id
    SQL
  end
end
