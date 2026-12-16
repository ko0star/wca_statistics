require_relative "../core/statistic"

class MostDelegatedCompetitions < Statistic
  def initialize
    @title_ko = "담당 대회가 가장 많은 WCA 파견위원"
    @title = "Most delegated competitions"
    @note_ko = "한국 파견위원이 국내외에서 담당한 공개 대회 중 시작일이 지난 대회를 셉니다. 취소된 대회는 제외합니다."
    @note = "Counts non-cancelled public competitions worldwide with a start date before today for each Korean delegate."
    @table_header = { "Delegated" => :right, "Person" => :left, "List on WCA" => :center }
  end

  def query
    <<-SQL
      SELECT
        delegated_count,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        CONCAT('[List](https://www.worldcubeassociation.org/competitions?year=all+years&state=past&delegate=', user.id, ')') list_link
      FROM (
        SELECT
          COUNT(DISTINCT competition_id) delegated_count,
          delegate_id
        FROM competition_delegates
        JOIN competitions competition ON competition.id = competition_id
        WHERE show_at_all = 1 AND cancelled_at IS NULL AND start_date < CURDATE()
        GROUP BY delegate_id
      ) AS delegated_count_by_user
      JOIN users user ON user.id = delegate_id
      JOIN persons person ON person.wca_id = user.wca_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      ORDER BY delegated_count DESC
    SQL
  end
end
