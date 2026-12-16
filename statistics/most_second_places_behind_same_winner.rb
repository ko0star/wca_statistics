require_relative "../core/grouped_statistic"
require_relative "../core/events"

class MostSecondPlacesBehindSameWinner < GroupedStatistic
  def initialize
    @title_ko = "같은 선수에 이어 가장 많이 준우승한 선수"
    @title = "Most second places behind the same winner"
    @note_ko = "국내외 대회의 같은 종목 결승에서 실제로 1위와 2위를 차지한 한국 선수 조합별로 횟수를 셉니다."
    @note = "Korean pairs in finals worldwide. Each runner-up is paired with the actual winner of the same event and round."
    @table_header = { "Times" => :right, "Runner-up" => :left, "Winner" => :left }
  end

  def query
    <<-SQL
      SELECT r.event_id, r.competition_id, r.round_type_id, r.pos,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person
      FROM persons p
      JOIN results r ON r.person_id = p.wca_id
      JOIN round_types rt ON rt.id = r.round_type_id
      WHERE p.sub_id = 1 AND p.country_id = 'Korea'
        AND rt.final = 1 AND r.pos IN (1, 2) AND r.best > 0
    SQL
  end

  def transform(query_results)
    pairs = query_results.group_by { |r| r.values_at("event_id", "competition_id", "round_type_id") }
      .flat_map do |(event, _, _), results|
        winner = results.find { |r| r["pos"] == 1 }
        next [] unless winner

        results.filter_map { |r| [event, r["person"], winner["person"]] if r["pos"] == 2 }
      end
    groups = pairs.group_by(&:first)
    [["All events", leaderboard(pairs)]] + Events::ALL.map do |event, name|
      [name, leaderboard(groups.fetch(event, []))]
    end
  end

  def leaderboard(pairs)
    pairs.map { |_, second, first| [second, first] }.tally
      .map { |(second, first), count| [count, second, first] }
      .sort_by { |count, second, first| [-count, second, first] }.first(20)
  end
end
