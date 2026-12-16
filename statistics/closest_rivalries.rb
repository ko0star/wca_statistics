require_relative "../core/grouped_statistic"
require_relative "../core/events"

class ClosestRivalries < GroupedStatistic
  MIN_DECISIONS = 20

  def initialize
    @title_ko = "상대 전적이 가장 팽팽한 라이벌"
    @title = "Closest rivalries"
    @note_ko = "같은 종목의 같은 라운드에서 두 선수 모두 한 번 이상 성공하고 승패가 갈린 경우가 20회 이상인 조합입니다. 무승부는 따로 표시하며, 승률이 50%에 가까울수록, 50%와의 차이가 같으면 승패가 갈린 횟수가 많을수록 앞섭니다."
    @note = "At least 20 decisive rounds together in one event. Both competitors need a successful solve. Ties are shown separately. Pairs closest to 50% come first, then pairs with more decisions."
    @table_header = { "Competitor A" => :left, "Competitor B" => :left, "Wins A" => :right, "Wins B" => :right, "Ties" => :right, "Win rate A" => :right }
  end

  def query
    <<-SQL
      SELECT r.event_id, r.competition_id, r.round_type_id, r.pos, r.person_id,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person
      FROM persons p JOIN results r ON r.person_id = p.wca_id
      WHERE p.sub_id = 1 AND p.country_id = 'Korea' AND r.best > 0 AND r.pos > 0
    SQL
  end

  def transform(query_results)
    events = query_results.group_by { |r| r["event_id"] }
    Events::ALL.map do |event, name|
      [name, rivalries(events.fetch(event, []))]
    end
  end

  def rivalries(results)
    # Players with fewer than 20 rounds cannot qualify in any pairing.
    players = results.group_by { |r| r["person_id"] }
      .select { |_, rounds| rounds.size >= MIN_DECISIONS }
    rounds = players.values.flatten.group_by { |r| r.values_at("competition_id", "round_type_id") }
    scores = Hash.new { |h, pair| h[pair] = [0, 0, 0] }
    rounds.each_value do |rows|
      rows.sort_by { |r| r["person_id"] }.combination(2) do |a, b|
        score = scores[[a["person_id"], b["person_id"]]]
        case a["pos"] <=> b["pos"]
        when -1 then score[0] += 1
        when 1 then score[1] += 1
        else score[2] += 1
        end
      end
    end
    scores.select { |_, (a, b, _)| a + b >= MIN_DECISIONS }
      .sort_by { |pair, (a, b, _)| [Rational((a - b).abs, a + b), -(a + b), pair] }
      .first(20).map do |(a, b), (wins_a, wins_b, ties)|
        rate = 100.0 * wins_a / (wins_a + wins_b)
        [players[a].first["person"], players[b].first["person"], wins_a, wins_b, ties, "%.2f%%" % rate]
      end
  end
end
