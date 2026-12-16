require_relative "../core/grouped_statistic"

class PodiumsByPerson < GroupedStatistic
  def initialize
    @title_ko = "선수별 입상 횟수"
    @title = "Podiums by person"
    @note_ko = "한국 선수가 국내외 대회 결승에서 획득한 금·은·동메달과 전체 입상 횟수를 집계합니다."
    @note = "Counts gold, silver and bronze medals and total podium finishes by Korean competitors in finals worldwide."
    @table_header = { "Person" => :left, "Gold" => :center, "Silver" => :center, "Bronze" => :center, "Total" => :center }
  end

  def query
    <<-SQL
      SELECT
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        gold_medals,
        silver_medals,
        bronze_medals,
        gold_medals + silver_medals + bronze_medals total
      FROM (
        SELECT
          person_id,
          SUM(IF(pos = 1, 1, 0)) gold_medals,
          SUM(IF(pos = 2, 1, 0)) silver_medals,
          SUM(IF(pos = 3, 1, 0)) bronze_medals
        FROM results result
        WHERE round_type_id IN ('c', 'f')
          AND best > 0
        GROUP BY person_id
      ) AS medals_by_person
      JOIN persons person ON person.wca_id = person_id AND sub_id = 1
       AND person.country_id = 'Korea'
      WHERE gold_medals + silver_medals + bronze_medals > 0
    SQL
  end

  def transform(query_results)
    {
      "By medals" => sort_by_medals(query_results),
      "By total podiums" => sort_by_total_podiums(query_results)
    }
  end

  def sort_by_medals(results)
    format_rows(results.sort_by { |result| [-result["gold_medals"], -result["silver_medals"], -result["bronze_medals"], result["person_link"]] })
  end

  def sort_by_total_podiums(results)
    format_rows(results.sort_by { |result| [-result["total"], -result["gold_medals"], -result["silver_medals"], -result["bronze_medals"], result["person_link"]] })
  end

  def format_rows(results)
    results.map do |result|
      [
        result["person_link"],
        "**#{result["gold_medals"]}**",
        result["silver_medals"],
        result["bronze_medals"],
        result["total"]
      ]
    end
  end
end
