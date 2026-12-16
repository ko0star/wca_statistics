require_relative "../core/statistic"
require_relative "../core/events"

class MostSimultaneousNationalRecords < Statistic
  def initialize
    @title_ko = "한국 기록 최다 동시 보유"
    @title = "Most simultaneous national records"
    @note_ko = "같은 날 시작한 대회의 결과를 모두 반영한 뒤, 선수별로 한국 기록을 가장 많이 보유한 시점을 찾습니다. 17개 종목의 단일과 평균은 따로 셉니다. 동률인 선수는 기록이 깨질 때까지 공동 보유자로 인정합니다. 한국 대표로 세운 아시아 기록과 세계 기록도 포함합니다."
    @note = "Personal peak at the end of a competition start date across the 17 events. Singles and averages count separately. Tied holders share the record until it is beaten. Includes AsRs and WRs set while representing Korea."
    @table_header = { "NRs" => :right, "Person" => :left, "First reached" => :left, "Singles" => :left, "Averages" => :left }
  end

  def query
    <<-SQL
      SELECT c.start_date, r.event_id, r.best single, r.average,
        r.regional_single_record, r.regional_average_record,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person
      FROM results r
      JOIN persons p ON p.wca_id = r.person_id AND p.sub_id = 1
      JOIN competitions c ON c.id = r.competition_id
      WHERE r.country_id = 'Korea' AND r.event_id IN ('#{Events::OFFICIAL.keys.join("', '")}')
        AND (r.regional_single_record IN ('NR', 'AsR', 'WR') OR r.regional_average_record IN ('NR', 'AsR', 'WR'))
      ORDER BY c.start_date
    SQL
  end

  def transform(query_results)
    best = {}
    holders = {}
    peaks = {}
    query_results.group_by { |r| r["start_date"] }.each do |date, results|
      results.each do |r|
        %w(single average).each do |type|
          next unless %w(NR AsR WR).include?(r["regional_#{type}_record"])
          key = [r["event_id"], type]
          value = r[type]
          next unless value.positive?
          next if best[key] && best[key] < value

          if best[key] != value
            best[key] = value
            holders[key] = []
          end
          holders[key] |= [r["person"]]
        end
      end

      current = Hash.new { |h, person| h[person] = [] }
      holders.each { |key, people| people.each { |person| current[person] << key } }
      current.each do |person, keys|
        next if peaks.key?(person) && peaks[person].first >= keys.size

        lists = %w(single average).map do |type|
          Events::OFFICIAL.filter_map { |event, name| name if keys.include?([event, type]) }.join(", ")
        end
        peaks[person] = [keys.size, person, date, *lists]
      end
    end
    peaks.values.sort_by { |count, person, date| [-count, date, person] }
  end
end
