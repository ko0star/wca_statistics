require_relative "../core/grouped_statistic"
require_relative "abstract/competition_locations"

class BestMedalCollectionFromAbroadByPerson < GroupedStatistic
  include CompetitionLocations

  def initialize
    @title_ko = "선수별 해외 대회 메달 순위"
    @title = "Best medal collection from abroad by person"
    @note_ko = "한국 밖에서 획득한 메달을 집계합니다. 여러 나라에서 열린 대회 중 실제 참가 국가를 알 수 없는 경우는 별도 표에 표시합니다."
    @note = "Medals won outside Korea are ranked separately from multi-country competitions where the competitor’s venue is unknown."
    @table_header = { "Person" => :left, "Gold" => :center, "Silver" => :center, "Bronze" => :center, "Total" => :center }
  end

  def query
    <<-SQL
      SELECT
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        (#{multi_country_competition}) unknown_country,
        SUM(result.pos = 1) gold,
        SUM(result.pos = 2) silver,
        SUM(result.pos = 3) bronze,
        COUNT(*) total
      FROM results result
      JOIN competitions competition ON competition.id = result.competition_id
      JOIN persons person ON person.wca_id = result.person_id AND person.sub_id = 1
      WHERE person.country_id = 'Korea' AND competition.country_id <> 'Korea'
        AND result.round_type_id IN ('c', 'f') AND result.best > 0 AND result.pos BETWEEN 1 AND 3
      GROUP BY person.wca_id, person.name, unknown_country
      ORDER BY gold DESC, silver DESC, bronze DESC, person.name, person.wca_id
    SQL
  end

  def transform(query_results)
    groups = query_results.group_by { |row| row["unknown_country"] }
    { 0 => "Outside Korea", 1 => "Unknown venue country" }.map do |key, label|
      rows = groups.fetch(key, []).first(100).map do |row|
        [row["person_link"], "**#{row["gold"].to_i}**", row["silver"].to_i, row["bronze"].to_i, row["total"]]
      end
      [label, rows]
    end
  end
end
