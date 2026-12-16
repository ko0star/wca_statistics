require_relative "../../core/statistic"
require_relative "../../core/events"

class RecordStreaks < Statistic
  def initialize(region:, records:, scope:)
    @records = records
    @scope = scope
    region_ko = { "national" => "한국", "Asian" => "아시아", "world" => "세계" }.fetch(region)
    @title_ko = "종목별 #{region_ko} 기록 최다 연속 수립 횟수"
    @title = "Longest streak of #{region} records of the same type in the given event"
    @note_ko = "한국 대표 선수가 같은 종목에서 연속으로 세운 #{region_ko} 기록을 단일과 평균으로 나눠 셉니다. 종료 대회는 연속 기록이 처음 끊긴 대회입니다. 기간은 대회 시작일 기준이며, 진행 중인 기록은 데이터 추출일까지, 폐지된 종목은 마지막 대회까지 계산합니다."
    @note = "Streaks by competitors representing Korea. Ended at shows the first interruption. Durations use competition start dates and stop at the export date or the last competition for a discontinued event."
    @table_header = { "Records" => :right, "Event" => :left, "Type" => :left, "Person" => :left, "Started at" => :left, "Ended at" => :left, "Years" => :right }
  end

  def query
    ids = @records.map { |id| "'#{id}'" }.join(", ")
    <<-SQL
      SELECT r.event_id, r.person_id, r.country_id, r.regional_single_record, r.regional_average_record,
        r.best single, r.average, c.start_date competition_date,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person_link,
        CONCAT('[', c.cell_name, '](https://www.worldcubeassociation.org/competitions/', c.id, ')') competition_link
      FROM results r
      JOIN persons p ON p.wca_id = r.person_id AND p.sub_id = 1
      JOIN competitions c ON c.id = r.competition_id
      JOIN countries country ON country.id = r.country_id
      WHERE (r.regional_single_record IN (#{ids}) OR r.regional_average_record IN (#{ids}))
        AND #{@scope}
      ORDER BY c.start_date, c.id, r.id
    SQL
  end

  def discontinued_event_dates
    retired = Events::ALL.keys - Events::OFFICIAL.keys
    Database.client.query(<<-SQL).each(as: :array).to_h
      SELECT r.event_id, MAX(c.end_date)
      FROM results r JOIN competitions c ON c.id = r.competition_id
      WHERE r.event_id IN ('#{retired.join("', '")}')
      GROUP BY r.event_id
    SQL
  end

  def transform(query_results)
    export_date = Time.parse(Database.metadata.fetch("export_timestamp")).to_date
    last_dates = discontinued_event_dates
    events = query_results.group_by { |row| row["event_id"] }
    rows = Events::ALL.flat_map do |event_id, name|
      %w(single average).flat_map do |type|
        records = events.fetch(event_id, []).select { |row| @records.include?(row["regional_#{type}_record"]) }
        # A later improvement at the same competition follows the slower record.
        records.sort_by! { |row| [row["competition_date"], -row[type], row["competition_link"], row["person_id"]] }
        streak_rows(records, name, type, last_dates[event_id], export_date)
      end
    end
    rows.sort_by { |count, event, type, person, start| [-count, event, type, person, start] }
  end

  def streak_rows(records, name, type, retired_date, export_date)
    # Keep other competitors in the timeline until each streak has an end.
    runs = records.chunk { |row| [row["person_id"], row["country_id"]] }.map(&:last)
    runs.each_with_index.filter_map do |run, index|
      first = run.first
      next unless first["country_id"] == korea_country_id && run.length > 1

      interruption = runs[index + 1]&.first
      end_date = interruption&.fetch("competition_date") || retired_date || export_date
      ended_at = interruption&.fetch("competition_link") || (retired_date && "Discontinued (#{retired_date})")
      years = (end_date - first["competition_date"]).to_i / 365.25
      [run.length, name, type.capitalize, first["person_link"], first["competition_link"], ended_at, "%.2f" % years]
    end
  end
end
