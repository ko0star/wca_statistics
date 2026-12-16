require_relative "../core/statistic"

class LongestStreakOfPodiums < Statistic
  def initialize
    @title_ko = "종목별 최장 연속 입상"
    @title = "Longest streak of podiums"
    @note_ko = "해당 종목에 출전한 대회만 시간순으로 비교합니다. 결승에서 한 번 이상 성공하고 3위 안에 들면 입상으로 셉니다."
    @note = "Counts consecutive podiums among competitions where the person entered the event. A podium requires a top-three finish in the final with at least one successful attempt."
    @table_header = { "Count" => :right, "Person" => :left, "Event" => :left, "Started at" => :left, "Ended at" => :left }
  end

  def query
    <<-SQL
      SELECT
        event.name event_name,
        CONCAT('[', person.name, '](https://www.worldcubeassociation.org/persons/', person.wca_id, ')') person_link,
        CONCAT('[', competition.cell_name, '](https://www.worldcubeassociation.org/competitions/', competition.id, ')') competition_link,
        round_type.final is_final,
        pos place,
        best single
      FROM results
      JOIN events event ON event.id = event_id
      JOIN persons person ON person.wca_id = person_id AND person.sub_id = 1
       AND person.country_id = 'Korea'
      JOIN competitions competition ON competition.id = competition_id
      JOIN round_types round_type ON round_type.id = round_type_id
      ORDER BY competition.start_date, round_type.rank
    SQL
  end

  def transform(query_results)
    query_results
      .group_by { |result| result["person_link"] }
      .map do |person_link, person_results|
        podiums_streaks = []
        current_podiums_streak_by_event = {}
        person_results
          .group_by { |result| [result["competition_link"], result["event_name"]] }
          .each do |(competition_link, event_name), person_competition_event_results|
            current_podiums_streak_by_event[event_name] ||= {
              event_name: event_name, count: 0, person_link: person_link, first_competition: competition_link
            }
            current_podiums_streak = current_podiums_streak_by_event[event_name]
            last_round_result = person_competition_event_results.last
            if last_round_result["is_final"] == 1 && last_round_result["place"] <= 3 && last_round_result["single"] > 0
              current_podiums_streak[:count] += 1
            else
              current_podiums_streak[:last_competition] = competition_link
              podiums_streaks << current_podiums_streak
              current_podiums_streak_by_event.delete(event_name)
            end
          end
        podiums_streaks.concat(current_podiums_streak_by_event.values) # Add remaining, ongoing streaks to the list.
      end
      .flatten
      .sort_by! { |podiums_streak| -podiums_streak[:count] }
      .first(100)
      .map! do |streak|
        [streak[:count], streak[:person_link], streak[:event_name], streak[:first_competition], streak[:last_competition]]
      end
  end
end
