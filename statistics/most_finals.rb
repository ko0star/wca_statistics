require_relative "../core/grouped_statistic"

class MostFinals < GroupedStatistic
  def initialize
    @title_ko = "결승 출전 횟수가 가장 많은 선수"
    @title = "Most finals"
    @note_ko = "같은 대회·종목에서 결승 전에 다른 라운드가 있었던 경우와 단일 라운드까지 포함한 전체 결승 출전 횟수를 각각 집계합니다."
    @note = "One table counts finals preceded by another round of that event at the same competition. The other includes single-round events as well."
    @table_header = { "Finals" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        COUNT(*) finals_count,
        SUM(EXISTS (
          SELECT 1 FROM results earlier
          JOIN round_types rt ON rt.id = earlier.round_type_id
          WHERE earlier.competition_id = r.competition_id AND earlier.event_id = r.event_id
            AND rt.final = 0
        )) multi_round_count,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person_link
      FROM results r
      JOIN persons p ON p.wca_id = r.person_id AND p.sub_id = 1 AND p.country_id = 'Korea'
      JOIN round_types final_round ON final_round.id = r.round_type_id AND final_round.final = 1
      GROUP BY p.wca_id, p.name
    SQL
  end

  def transform(query_results)
    { "Multi-round events only" => "multi_round_count", "All finals including single-round events" => "finals_count" }.map do |label, field|
      rows = query_results.filter_map do |row|
        [row[field].to_i, row["person_link"]] if row[field].positive?
      end
      [label, rows.sort_by { |count, person| [-count, person] }.first(100)]
    end
  end
end
