require_relative "../core/statistic"

class CompetitionsPerYearByPerson < Statistic
  def initialize
    @title_ko = "선수별 연평균 대회 참가 횟수"
    @title = "Competitions per year by person"
    @note_ko = "첫 대회부터 현재까지 1년 이상 지난 한국 선수를 대상으로, 전체 대회 참가 횟수를 첫 출전 후 경과 연수로 나눕니다."
    @note = "For Korean competitors who debuted at least a year ago, total competitions are divided by the years since their debut."
    @table_header = { "Competitions per year" => :right, "Competitions" => :right, "Years" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        (competitions / years) competitions_per_year,
        competitions,
        years,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link
      FROM (
          SELECT
            COUNT(DISTINCT competition_id) competitions,
            (DATEDIFF(CURDATE(), MIN(start_date)) / 365.25) years,
            person_id wca_id
          FROM results result
          JOIN competitions competition ON competition.id = competition_id
          JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
           AND person.country_id = 'Korea'
          GROUP BY person_id
          HAVING years >= 1
      ) AS data_by_person
      JOIN persons person ON person.wca_id = data_by_person.wca_id AND person.sub_id = 1
      ORDER BY competitions_per_year DESC
      LIMIT 100
    SQL
  end

  def transform(query_results)
    query_results.map do |result|
      ["%0.2f" % result["competitions_per_year"], result["competitions"], "%0.2f" % result["years"], result["person_link"]]
    end
  end
end
