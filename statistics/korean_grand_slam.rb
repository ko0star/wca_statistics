require_relative "../core/grouped_statistic"
require_relative "../core/events"

class KoreanGrandSlam < GroupedStatistic
  def initialize
    @title_ko = "한국 선수 그랜드슬램"
    @title = "Korean Grand Slam"
    @note_ko = "FTO를 제외한 17개 종목에서 국내외 우승과 입상 현황을 따로 집계합니다. 같은 종목은 한 번만 세고, 입상에는 우승도 포함합니다. 각 표에 상위 20명과 마지막 순위의 동률자를 모두 표시합니다."
    @note = "Progress across 17 events, excluding FTO. Each event counts once per competitor, worldwide. Podiums include wins. The top 20 and anyone tied at the cutoff are shown."
    @table_header = { "Events" => :right, "Person" => :left, "Still needed" => :left }
  end

  def query
    <<-SQL
      SELECT r.event_id, MIN(r.pos) best_place,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person
      FROM persons p
      JOIN results r ON r.person_id = p.wca_id
      JOIN round_types rt ON rt.id = r.round_type_id
      WHERE p.sub_id = 1 AND p.country_id = 'Korea'
        AND rt.final = 1 AND r.pos BETWEEN 1 AND 3 AND r.best > 0
        AND r.event_id IN ('#{Events::OFFICIAL.keys.join("', '")}')
      GROUP BY p.wca_id, p.name, r.event_id
    SQL
  end

  def transform(query_results)
    { "Wins" => 1, "Podiums" => 3 }.map do |label, threshold|
      rows = query_results.select { |r| r["best_place"] <= threshold }
        .group_by { |r| r["person"] }.map do |person, results|
          missing = Events::OFFICIAL.keys - results.map { |r| r["event_id"] }
          [missing.size, person, missing]
        end.sort_by { |count, person, _| [count, person] }
      complete = rows.count { |count, _, _| count.zero? }
      cutoff = rows[19]&.first || Events::OFFICIAL.size
      table = rows.take_while { |count, _, _| count <= cutoff }.map do |count, person, missing|
        remaining = missing.empty? ? "**Complete**" : Events::OFFICIAL.values_at(*missing).join(", ")
        ["#{Events::OFFICIAL.size - count}/#{Events::OFFICIAL.size}", person, remaining]
      end
      ["#{label} (#{complete} completed)", table]
    end
  end
end
