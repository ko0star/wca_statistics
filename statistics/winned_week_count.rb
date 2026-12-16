require_relative "../core/grouped_statistic"
require_relative "../core/events"

class WinnedWeekCount < GroupedStatistic
  def initialize
    @title_ko = "한국 선수의 주간 단일 기록 1위 횟수"
    @title = "Weekly single wins by Korean competitors"
    @note_ko = "세계 전체와 한국 선수 중에서 주간 1위에 오른 횟수를 따로 셉니다. 대회 시작일을 기준으로 월요일부터 일요일까지를 한 주로 보며, 공동 1위는 모두 인정합니다."
    @note = "World and Korean weekly wins are counted separately. Weeks run Monday to Sunday by competition start date. All competitors tied for the best single receive a win."
    @table_header = { "Person" => :left, "Weeks won" => :right }
  end

  def query
    <<-SQL
      WITH world AS (
        SELECT r.event_id, DATE_SUB(c.start_date, INTERVAL WEEKDAY(c.start_date) DAY) week_start,
          MIN(r.best) world_best
        FROM competitions c JOIN results r ON r.competition_id = c.id
        WHERE r.best > 0
        GROUP BY r.event_id, week_start
      ), korean AS (
        SELECT r.event_id, DATE_SUB(c.start_date, INTERVAL WEEKDAY(c.start_date) DAY) week_start,
          r.person_id, MIN(r.best) personal_best
        FROM results r
        JOIN persons p ON p.wca_id = r.person_id AND p.sub_id = 1 AND p.country_id = 'Korea'
        JOIN competitions c ON c.id = r.competition_id
        WHERE r.best > 0
        GROUP BY r.event_id, week_start, r.person_id
      ), weekly AS (
        SELECT korean.*, MIN(personal_best) OVER (PARTITION BY event_id, week_start) korea_best
        FROM korean
      )
      SELECT weekly.event_id,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person_link,
        SUM(weekly.personal_best = world.world_best) world_wins,
        COUNT(*) korea_wins
      FROM weekly
      JOIN world USING (event_id, week_start)
      JOIN persons p ON p.wca_id = weekly.person_id AND p.sub_id = 1
      WHERE weekly.personal_best = weekly.korea_best
      GROUP BY weekly.event_id, p.wca_id, p.name
    SQL
  end

  def transform(query_results)
    events = query_results.group_by { |row| row["event_id"] }
    Events::ALL.flat_map do |event_id, name|
      { "World" => "world_wins", "Korean competitors" => "korea_wins" }.map do |label, field|
        rows = events.fetch(event_id, []).filter_map do |result|
          [result["person_link"], result[field].to_i] if result[field].positive?
        end
        ["#{name} - #{label}", rows.sort_by { |person, wins| [-wins, person] }.first(20)]
      end
    end
  end
end
