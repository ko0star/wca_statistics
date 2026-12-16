require_relative "../core/statistic"
require_relative "../core/events"
require_relative "../core/solve_time"

class LongestBreakBeforeAPersonalRecord < Statistic
  def initialize
    @title_ko = "가장 긴 공백 끝에 복귀전에서 개인 기록을 경신한 선수"
    @title = "Longest break before a personal record"
    @note_ko = "직전 대회 종료일부터 복귀 대회 시작일까지의 공백 중 복귀와 함께 단일 또는 평균을 경신한 최장 기간을 선수별로 표시합니다. 첫 기록과 동률은 제외하고, 같은 날 시작한 대회는 묶어서 비교합니다."
    @note = "Longest gap per Korean competitor from the end of any competition to a return with a strictly improved single or average. First results and ties do not count. Competitions starting on the same day are evaluated together."
    @table_header = { "Days" => :right, "Person" => :left, "Before break" => :left, "Return" => :left, "Personal records" => :left }
  end

  def query
    <<-SQL
      SELECT c.start_date, c.end_date, r.event_id, r.best single, r.average,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person,
        CONCAT('[', c.cell_name, '](https://www.worldcubeassociation.org/competitions/', c.id, ')') competition
      FROM persons p JOIN results r ON r.person_id = p.wca_id
      JOIN competitions c ON c.id = r.competition_id
      WHERE p.sub_id = 1 AND p.country_id = 'Korea'
      ORDER BY c.start_date, c.id, r.event_id
    SQL
  end

  def transform(query_results)
    query_results.group_by { |r| r["person"] }.filter_map do |person, results|
      longest_return(person, results)
    end.sort_by { |days, person| [-days, person] }.first(100)
  end

  def longest_return(person, results)
    best = {}
    previous = nil
    longest = nil
    results.group_by { |r| r["start_date"] }.each do |date, rounds|
      improvements = Hash.new { |h, competition| h[competition] = [] }
      rounds.group_by { |r| r["event_id"] }.each do |event, entries|
        %w(single average).each do |type|
          row = entries.select { |r| r[type].positive? }.min_by { |r| r[type] }
          next unless row

          old = best[[event, type]]
          next if old && row[type] >= old

          best[[event, type]] = row[type]
          next unless old

          times = [old, row[type]].map { |value| SolveTime.new(event, type, value).clock_format }
          improvements[row["competition"]] << "#{Events::ALL.fetch(event, event)} #{type} #{times.join(' → ')}"
        end
      end
      if previous && improvements.any?
        gap = (date - previous["end_date"]).to_i
        if gap > (longest&.first || 0)
          longest = [gap, person, previous["competition"], improvements.keys.join("<br>"), improvements.values.flatten.join("<br>")]
        end
      end
      last = rounds.max_by { |r| r["end_date"] }
      previous = last if !previous || last["end_date"] > previous["end_date"]
    end
    longest
  end
end
