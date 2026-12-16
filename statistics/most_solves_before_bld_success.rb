require_relative "../core/grouped_statistic"

class MostSolvesBeforeBldSuccess < GroupedStatistic
  def initialize
    @title_ko = "블라인드 종목 첫 성공 전 최다 실패 횟수"
    @title = "Most solves before getting a successful BLD attempt"
    @note_ko = "블라인드 종목별로 첫 성공에 앞서 실패한 시도(DNF)를 셉니다. 미시도(DNS)와 아직 성공하지 못한 선수는 제외합니다."
    @note = "Counts DNFs before the first successful attempt in each blindfolded event. DNS attempts and competitors with no success are excluded."
    @table_header = { "Attempts" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        event_id,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        ra.value
      FROM results
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      JOIN competitions competition ON competition.id = competition_id
      JOIN round_types round_type ON round_type.id = round_type_id
      JOIN events event ON event.id = event_id
      JOIN result_attempts ra ON ra.result_id = results.id
      WHERE event_id IN ('333bf', '444bf', '555bf', '333mbf')
      ORDER BY competition.start_date, round_type.rank, ra.attempt_number
    SQL
  end

  def transform(query_results)
    Events::BLD.map do |event_id, event_name|
      attempts_with_people = query_results
        .select { |result| result["event_id"] == event_id }
        .group_by { |result| result["person_link"] }
        .map do |person_link, attempts|
          attempts_before_success = attempts
            .map { |a| a["value"] }
            .select { |time| time == -1 || time > 0 } # Grab times only. Reject DNS solves.
            .find_index { |time| time > 0 }
          [attempts_before_success, person_link]
        end
        .reject { |attempts_before_success, _| attempts_before_success.nil? }
        .sort_by! { |attempts_before_success, _| -attempts_before_success }
        .first(20)
      [event_name, attempts_with_people]
    end
  end
end
