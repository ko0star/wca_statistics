require_relative "../core/statistic"

class MostCompetitionsTogether < Statistic
  def initialize
    @title_ko = "가장 많은 대회에 함께 참가한 선수 조합"
    @title = "Most competitions together"
    @note_ko = "한국 선수 두 명이 함께 참가한 국내외 대회를 한 번씩 셉니다. 서로 다른 종목에 출전해도 포함합니다."
    @note = "Each shared competition worldwide counts once, even if the two Korean competitors entered different events."
    @table_header = { "Together" => :right, "Competitor A" => :left, "Competitor B" => :left, "Total A" => :right, "Total B" => :right }
  end

  def query
    <<-SQL
      SELECT DISTINCT r.competition_id, r.person_id,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person
      FROM persons p JOIN results r ON r.person_id = p.wca_id
      WHERE p.sub_id = 1 AND p.country_id = 'Korea'
    SQL
  end

  def transform(query_results)
    entries = query_results.group_by { |row| row["person_id"] }
    attendees = query_results.group_by { |row| row["competition_id"] }
    # Count one person's partners at a time to avoid storing every possible pair.
    leaders = []
    entries.keys.sort_by { |id| [-entries[id].size, id] }.each do |id|
      break if leaders.size == 100 && entries[id].size < leaders.last.first

      counts = Hash.new(0)
      entries[id].each do |entry|
        attendees[entry["competition_id"]].each do |other|
          partner = other["person_id"]
          counts[partner] += 1 if partner > id
        end
      end
      counts.each { |partner, count| leaders << [count, id, partner] }
      leaders = leaders.sort_by { |count, a, b| [-count, a, b] }.first(100)
    end
    leaders.map do |count, a, b|
      [count, entries[a].first["person"], entries[b].first["person"], entries[a].size, entries[b].size]
    end
  end
end
