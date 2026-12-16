require_relative "../core/grouped_statistic"

class ShortestTimeToReachMilestoneInCompsCount < GroupedStatistic
  def initialize
    @title_ko = "대회 참가 횟수별 최단 달성 기간"
    @title = "Shortest amount of time to reach a milestone in competitions count"
    @note_ko = "첫 대회 시작일부터 목표 횟수에 도달한 대회의 시작일까지 양쪽 날짜를 포함해 일수를 셉니다."
    @note = "Counts days from the first competition to the competition that reached each milestone, including both start dates."
    @table_header = { "Days" => :right, "Person" => :left }
  end

  def query
    <<-SQL
      SELECT
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        start_date
      FROM (
        SELECT DISTINCT
          person_id,
          competition_id,
          start_date
        FROM results
        JOIN competitions competition ON competition.id = competition_id
      ) AS competition_dates_with_people
      JOIN persons person ON person.wca_id = person_id AND sub_id = 1
       AND person.country_id = 'Korea'
      ORDER BY start_date
    SQL
  end

  def transform(query_results)
    [300, 250, 200, 150, 100, 50, 25, 10, 5].map do |competitions_count|
      days_with_people = query_results
        .group_by { |result| result["person_link"] }
        .select { |person_link, results| results.count >= competitions_count }
        .map do |person_link, results|
          first_competition_date = results[0]["start_date"]
          milestone_competition_date = results[competitions_count - 1]["start_date"]
          days = (milestone_competition_date - first_competition_date).to_i + 1
          [days, person_link]
        end
        .sort_by! { |days, person_link| days }
        .first(20)
      ["#{competitions_count} Competitions", days_with_people]
    end
  end
end
