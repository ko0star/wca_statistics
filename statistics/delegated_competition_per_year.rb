require_relative "../core/statistic"

class DelegatedCompetitionPerYear < Statistic
  def initialize
    @title_ko = "WCA 파견위원별 연평균 담당 대회 수"
    @title = "Delegated competitions per year"
    @note_ko = "대회를 5회 이상 담당한 파견위원을 대상으로 첫 담당 대회부터 마지막 담당 대회까지의 기간을 기준으로 연평균을 계산합니다."
    @note = "For delegates with at least five competitions, the annual rate is based on the period from their first delegated competition to their last."
    @table_header = { "Delegated per year" => :right, "Delegated" => :right, "Years" => :right, "Person" => :left, "List on WCA" => :center }
  end

  def query
    <<-SQL
      SELECT
        (delegated_count / years) delegated_per_year,
        delegated_count,
        years,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        CONCAT('[List](https://www.worldcubeassociation.org/competitions?year=all+years&state=past&delegate=', user.id, ')') list_link
      FROM (
        SELECT
          COUNT(DISTINCT competition_id) delegated_count,
          (DATEDIFF(MAX(end_date), MIN(start_date)) / 365.25) years,
          delegate_id
        FROM competition_delegates
        JOIN competitions competition ON competition.id = competition_id
        WHERE show_at_all = 1 AND cancelled_at IS NULL AND start_date < CURDATE()
        GROUP BY delegate_id
      ) AS delegated_count_by_user
      JOIN users user ON user.id = delegate_id
      JOIN persons person ON person.wca_id = user.wca_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      WHERE delegated_count >= 5
      ORDER BY delegated_per_year DESC
    SQL
  end

  def transform(query_results)
    query_results.map do |result|
      ["%0.2f" % result["delegated_per_year"], result["delegated_count"], "%0.2f" % result["years"], result["person_link"], result["list_link"]]
    end
  end
end
