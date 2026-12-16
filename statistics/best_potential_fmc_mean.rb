require_relative "../core/statistic"

class BestPotentialFmcMean < Statistic
  def initialize
    @title_ko = "최소회전수 종목의 가상 최고 평균"
    @title = "Best potential FMC mean"
    @note_ko = "국내 대회의 같은 라운드에서 1·2·3차 시도별로 가장 적은 회전 수를 뽑아 평균을 냅니다. 각 시도의 선수는 달라도 됩니다."
    @note = "For each FMC round in Korea, the mean combines the best first, second and third attempts, which may come from different competitors."
    @table_header = { "Mean" => :center, "Attempt 1" => :center, "Attempt 2" => :center, "Attempt 3" => :center, "Competition" => :left }
  end

  def query
    <<-SQL
      SELECT
        (best1 + best2 + best3) / 3 mean,
        best1, best2, best3,
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, '/results/all#e333fm', '_', round_type_id, ')') round_link
      FROM (
        SELECT
          MIN(CASE WHEN ra.attempt_number = 1 AND ra.value > 0 THEN ra.value END) best1,
          MIN(CASE WHEN ra.attempt_number = 2 AND ra.value > 0 THEN ra.value END) best2,
          MIN(CASE WHEN ra.attempt_number = 3 AND ra.value > 0 THEN ra.value END) best3,
          competition_id,
          round_type_id
        FROM results
        JOIN result_attempts ra ON ra.result_id = results.id
        WHERE event_id = '333fm'
        GROUP BY competition_id, round_type_id
      ) AS best_attempts_by_competition_and_round
      JOIN competitions competition ON competition.id = competition_id
       AND competition.country_id = 'Korea'
      WHERE LEAST(best1, best2, best3) IS NOT NULL
      ORDER BY mean
      LIMIT 100
    SQL
  end

  def transform(query_results)
    query_results.map do |result|
      ["%0.2f" % result["mean"], result["best1"], result["best2"], result["best3"], result["round_link"]]
    end
  end
end
