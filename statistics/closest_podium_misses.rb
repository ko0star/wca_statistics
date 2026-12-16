require_relative "../core/grouped_statistic"
require_relative "../core/events"
require_relative "../core/solve_time"

class ClosestPodiumMisses < GroupedStatistic
  def initialize
    @title_ko = "가장 근소한 차이로 놓친 입상"
    @title = "Closest podium misses"
    @note_ko = "국내외 결승에서 한국인 4위 선수와 마지막 입상자의 기록 차이를 비교합니다. 동률을 가른 기록은 괄호 안에 표시합니다. 일대일 맞대결과 순위 기준 기록이 무효인 경우는 제외합니다. 멀티 블라인드는 점수, 시간, 실패 개수 순으로 비교합니다."
    @note = "Korean fourth-place finishers compared with the last medalist in the same final worldwide. For tied results the deciding marks are shown in parentheses. Head-to-head finals and invalid ranking results are excluded. Multi-Blind gaps use points, then time and misses."
    @table_header = { "Gap" => :right, "Fourth" => :left, "Result" => :right, "Last medalist" => :left, "Medal result" => :right, "Competition" => :left }
  end

  def query
    <<-SQL
      SELECT r.event_id, r.best single, r.average, f.sort_by, f.sort_by_second, r.competition_id,
        medal.best medal_single, medal.average medal_average, medal.pos medal_place,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person,
        CONCAT('[', medal.person_name, '](https://www.worldcubeassociation.org/persons/', medal.person_id, ')') medalist,
        CONCAT('[', c.cell_name, '](https://www.worldcubeassociation.org/competitions/', c.id,
               '/results/all#e', r.event_id, '_', r.round_type_id, ')') competition
      FROM persons p
      JOIN results r ON r.person_id = p.wca_id
      JOIN round_types rt ON rt.id = r.round_type_id
      JOIN formats f ON f.id = r.format_id
      JOIN competitions c ON c.id = r.competition_id
      JOIN results medal ON medal.competition_id = r.competition_id AND medal.event_id = r.event_id
        AND medal.round_type_id = r.round_type_id AND medal.pos BETWEEN 1 AND 3 AND medal.best > 0
      WHERE p.sub_id = 1 AND p.country_id = 'Korea' AND rt.final = 1
        AND r.pos = 4 AND r.best > 0 AND r.format_id <> 'h'
      ORDER BY r.competition_id, r.event_id, r.person_id, medal.pos DESC, medal.person_id
    SQL
  end

  def transform(query_results)
    finals = query_results.group_by { |r| r.values_at("event_id", "sort_by") }
    Events::ALL.flat_map do |event, name|
      %w(average single).map do |type|
        rows = finals.fetch([event, type], []).group_by { |r| r.values_at("competition_id", "person") }
          .values.filter_map { |results| comparison(event, type, results) }
          .sort_by { |key, row| [key, row.last, row[1]] }.first(20).map(&:last)
        ["#{name} - #{type.capitalize}", rows]
      end
    end
  end

  def comparison(event, type, results)
    row = results.first
    return unless row[type].positive? && row["medal_#{type}"].positive?

    medalists = results.take_while { |r| r["medal_place"] == row["medal_place"] }
    fourth = SolveTime.new(event, type, row[type])
    medal = SolveTime.new(event, type, row["medal_#{type}"])
    fourth_mark = fourth.clock_format
    medal_mark = medal.clock_format
    if event == "333mbf"
      points = medal.points - fourth.points
      seconds = fourth.time_seconds && medal.time_seconds && fourth.time_seconds - medal.time_seconds
      misses = fourth.missed - medal.missed
      return if points.zero? && seconds.nil?

      key = [points, seconds || Float::INFINITY, misses]
      gap = if points.positive?
        "#{points} pt"
      elsif seconds.positive?
        "#{seconds.to_i} s"
      else
        "#{misses} missed"
      end
    else
      difference = row[type] - row["medal_#{type}"]
      key = [difference]
      gap = if difference.zero?
        other = row["sort_by_second"]
        fourth_mark += " (#{other} #{SolveTime.new(event, other, row[other]).clock_format})"
        medal_mark += " (#{other} #{SolveTime.new(event, other, row["medal_#{other}"]).clock_format})"
        "0 (tiebreak)"
      elsif event == "333fm"
        type == "average" ? "%.2f moves" % (difference / 100.0) : "#{difference} moves"
      else
        "%.2f s" % (difference / 100.0)
      end
    end
    names = medalists.map { |r| r["medalist"] }.join(", ")
    [key, [gap, row["person"], fourth_mark, names, medal_mark, row["competition"]]]
  end
end
