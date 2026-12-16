require_relative "../../core/grouped_statistic"
require_relative "../../core/solve_time"
require_relative "../../core/events"

class ChampionshipRankings < GroupedStatistic
  def initialize(championship:, type:)
    @championship = championship
    @type = type
    name = { "_Asia" => "Asian", "KR" => "Korean", "world" => "World" }.fetch(championship)
    name_ko = { "_Asia" => "아시아", "KR" => "한국", "world" => "세계" }.fetch(championship)
    @title_ko = "#{name_ko} 선수권대회 #{type == :single ? '단일' : '평균'} 기록 순위"
    @title = "#{name} Championship #{type} rankings"
    @note_ko = "대회 당시 한국을 대표한 선수의 기록만 집계합니다. 종목별로 개인 최고 기록 기준 상위 20명과 라운드별 상위 20개 기록을 따로 보여 줍니다. 라운드별 기록에는 같은 선수가 여러 번 나올 수 있습니다."
    @note = "Only results earned while representing Korea count. Each event lists the top 20 competitors by their best round and the top 20 round performances. A competitor can appear more than once in the performance table."
    @table_header = { "Result" => :right, "Person" => :left, "Competition" => :left, "Round" => :left }
  end

  def query
    field = @type == :single ? "best" : "average"
    <<-SQL
      SELECT r.event_id, r.person_id, r.#{field} score, rt.name round_name,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person_link,
        CONCAT('[', c.cell_name, '](https://www.worldcubeassociation.org/competitions/', c.id, ')') competition_link
      FROM results r
      JOIN persons p ON p.wca_id = r.person_id AND p.sub_id = 1
      JOIN competitions c ON c.id = r.competition_id
      JOIN championships ch ON ch.competition_id = r.competition_id
      JOIN round_types rt ON rt.id = r.round_type_id
      WHERE ch.championship_type = '#{@championship}' AND r.country_id = 'Korea' AND r.#{field} > 0
      ORDER BY r.event_id, score, c.start_date, c.id, rt.rank, r.person_id
    SQL
  end

  def transform(query_results)
    events = query_results.group_by { |result| result["event_id"] }
    Events::OFFICIAL.flat_map do |event_id, name|
      rounds = events.fetch(event_id, [])
      competitors = rounds.uniq { |round| round["person_id"] }
      { "Competitors" => competitors, "Round performances" => rounds }.map do |label, results|
        rows = results.first(20).map do |result|
          score = SolveTime.new(event_id, @type, result["score"])
          [score.clock_format, result["person_link"], result["competition_link"], result["round_name"]]
        end
        ["#{name} - #{label}", rows]
      end
    end
  end
end
