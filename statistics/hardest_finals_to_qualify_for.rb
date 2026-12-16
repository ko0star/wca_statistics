require_relative "../core/grouped_statistic"
require_relative "../core/events"
require_relative "../core/solve_time"

class HardestFinalsToQualifyFor < GroupedStatistic
  def initialize
    @title_ko = "결승 진출이 가장 어려웠던 국내 대회"
    @title = "Hardest finals to qualify for in Korea"
    @note_ko = "외국 선수를 포함한 실제 결승 진출자 중 직전 라운드 순위가 가장 낮았던 선수의 기록을 비교합니다. 탈락자가 있었던 라운드만 포함하며, 기권에 따라 실제 진출선이 달라질 수 있습니다."
    @note = "The cutoff is the lowest placed actual finalist in the preceding round, including overseas competitors. Only rounds that eliminated competitors are included. Withdrawals can change this observed cutoff."
    @table_header = { "Cutoff" => :right, "Place" => :right, "Competitor" => :left, "Finalists" => :right, "Previous round" => :right, "Competition" => :left }
  end

  def query
    <<-SQL
      SELECT r.event_id, r.person_id, r.pos, r.best single, r.average, f.sort_by, f.sort_by_second,
        rt.final, rt.rank round_rank, r.competition_id,
        CONCAT('[', r.person_name, '](https://www.worldcubeassociation.org/persons/', r.person_id, ')') person,
        CONCAT('[', c.cell_name, '](https://www.worldcubeassociation.org/competitions/', c.id,
               '/results/all#e', r.event_id, '_', r.round_type_id, ')') competition
      FROM competitions c
      JOIN results r ON r.competition_id = c.id
      JOIN round_types rt ON rt.id = r.round_type_id
      JOIN formats f ON f.id = r.format_id
      WHERE c.country_id = 'Korea' AND r.round_type_id <> 'b'
    SQL
  end

  def transform(query_results)
    cutoffs = query_results.group_by { |r| r.values_at("competition_id", "event_id") }
      .values.filter_map { |results| cutoff(results) }
      .group_by { |r| r.values_at("event_id", "sort_by") }
    Events::ALL.flat_map do |event, name|
      %w(average single).map do |type|
        rows = cutoffs.fetch([event, type], []).sort_by do |r|
          secondary = r[r["sort_by_second"]]
          [r[type], secondary.positive? ? secondary : Float::INFINITY, r["competition_id"]]
        end.first(20).map do |r|
          score = SolveTime.new(event, type, r[type]).clock_format
          [score, r["pos"], r["person"], r["finalists"], r["field_size"], r["competition"]]
        end
        ["#{name} - #{type.capitalize}", rows]
      end
    end
  end

  def cutoff(results)
    finals, earlier = results.partition { |r| r["final"] == 1 }
    return if finals.empty? || earlier.empty?

    rank = earlier.map { |r| r["round_rank"] }.max
    previous = earlier.select { |r| r["round_rank"] == rank }
    finalist_ids = finals.map { |r| r["person_id"] }
    advanced = previous.select { |r| finalist_ids.include?(r["person_id"]) }
    return if advanced.size != finalist_ids.size || advanced.size == previous.size

    last = advanced.max_by { |r| [r["pos"], r["person_id"]] }
    return unless last[last["sort_by"]].positive?

    last.merge("finalists" => finals.size, "field_size" => previous.size)
  end
end
