require_relative "../core/statistic"

class LongestStreakOfCompetitionsInOwnCountry < Statistic
  def initialize
    @title_ko = "국내 대회 최장 연속 참가"
    @title = "Longest streak of competitions in own country"
    @note_ko = "같은 시리즈의 대회 중 하나라도 참가하면 해당 시리즈를 한 번으로 셉니다. 시작일이 같은 시리즈와 개별 대회는 시리즈 ID와 대회 ID 순으로 정렬합니다."
    @note = "Each Korean series counts once. Attending any member counts as attendance. Separate series and standalone competitions are ordered by start date, then series or competition ID."
    @table_header = { "Competitions or series" => :right, "Person" => :left, "Started at" => :left, "Missed" => :left }
  end

  def query
    <<-SQL
      SELECT DISTINCT c.start_date, c.id, c.competition_series_id,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person_link,
        CONCAT('[', c.cell_name, '](https://www.worldcubeassociation.org/competitions/', c.id, ')') competition_link
      FROM competitions c
      JOIN results r ON r.competition_id = c.id
      LEFT JOIN persons p ON p.wca_id = r.person_id AND p.sub_id = 1 AND p.country_id = 'Korea'
      WHERE c.country_id = 'Korea'
      ORDER BY c.start_date, c.competition_series_id, c.id
    SQL
  end

  def transform(query_results)
    groups = query_results.group_by { |row| row["competition_series_id"] || row["id"] }
    labels = []
    appearances = Hash.new { |hash, person| hash[person] = [] }
    groups.each_value.with_index do |rows, index|
      labels << rows.map { |row| row["competition_link"] }.uniq.join(", ")
      rows.filter_map { |row| row["person_link"] }.uniq.each { |person| appearances[person] << index }
    end
    appearances.map do |person, indices|
      best = indices.slice_when { |a, b| b > a + 1 }.max_by(&:size)
      [best.size, person, labels[best.first], labels[best.last + 1]]
    end.sort_by { |count, person| [-count, person] }.first(100)
  end
end
