require_relative "../core/grouped_statistic"
require_relative "../core/events"

class MostPodiumsWithoutAWin < GroupedStatistic
  def initialize
    @title_ko = "우승 없이 가장 많이 입상한 선수"
    @title = "Most podiums without a win"
    @note_ko = "전체 표에서는 우승 경험이 한 번이라도 있는 선수를 제외합니다. 종목별 표에서는 해당 종목 우승자만 제외합니다. 국내외 대회를 모두 집계합니다."
    @note = "The overall table excludes anyone with a win in any event. Each event table excludes only winners of that event. All competitions worldwide count."
    @table_header = { "Podiums" => :right, "Person" => :left, "Silver" => :right, "Bronze" => :right }
  end

  def query
    <<-SQL
      SELECT r.event_id, r.pos,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person
      FROM persons p
      JOIN results r ON r.person_id = p.wca_id
      JOIN round_types rt ON rt.id = r.round_type_id
      WHERE p.sub_id = 1 AND p.country_id = 'Korea'
        AND rt.final = 1 AND r.pos BETWEEN 1 AND 3 AND r.best > 0
    SQL
  end

  def transform(query_results)
    events = query_results.group_by { |r| r["event_id"] }
    [["All events", leaderboard(query_results)]] + Events::ALL.map do |event, name|
      [name, leaderboard(events.fetch(event, []))]
    end
  end

  def leaderboard(results)
    results.group_by { |r| r["person"] }.filter_map do |person, medals|
      places = medals.map { |r| r["pos"] }.tally
      next if places.key?(1)

      [medals.size, person, places.fetch(2, 0), places.fetch(3, 0)]
    end.sort_by { |count, person, silvers| [-count, -silvers, person] }.first(20)
  end
end
