require_relative "../core/statistic"
require "date"

class MostDistinctDatesCompetedOn < Statistic
  def initialize
    @title_ko = "참가 대회가 걸친 달력 날짜 수"
    @title = "Most distinct calendar dates covered by attended competitions"
    @note_ko = "연도와 관계없이 같은 월·일은 한 번만 셉니다. 참가한 대회의 시작일부터 종료일까지 모두 포함하므로 실제 경기에 나서지 않은 날도 포함됩니다."
    @note = "Each month and day counts once across years. All days of an attended competition count, even days when the competitor did not compete."
    @table_header = { "Dates" => :right, "Person" => :left, "List" => :left }
  end

  def query
    <<-SQL
      SELECT DISTINCT c.start_date, c.end_date,
        CONCAT('[', p.name, '](https://www.worldcubeassociation.org/persons/', p.wca_id, ')') person_link
      FROM results r
      JOIN persons p ON p.wca_id = r.person_id AND p.sub_id = 1 AND p.country_id = 'Korea'
      JOIN competitions c ON c.id = r.competition_id
    SQL
  end

  def transform(query_results)
    query_results.group_by { |row| row["person_link"] }.filter_map do |person, competitions|
      dates = competitions.flat_map do |competition|
        (competition["start_date"]..competition["end_date"]).map { |date| [date.month, date.day] }
      end.uniq.sort
      next if dates.size < 100

      [dates.size, person, transform_dates(dates)]
    end.sort_by { |count, person| [-count, person] }
  end

  def transform_dates(dates)
    dates
      .group_by { |month, _| month }
      .sort_by { |month, _| month }
      .map do |month, dates|
        month_days = Date.new(2000, month, -1).day
        percentage = 100 * dates.size / month_days
        days = dates.map { |_, day| day }
        "#{Date::MONTHNAMES[month]}: (#{percentage.round}%) #{days.join(", ")}"
      end
      .join("<br />")
  end
end
