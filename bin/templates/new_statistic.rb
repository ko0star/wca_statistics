require_relative "../core/statistic"

class <<<CLASS_NAME>>> < Statistic
  def initialize
    @title_ko = "한국어 제목"
    @title = "Title"
    @note_ko = "한국어 설명"
    @note = "Optional note"
    @table_header = {  }
  end

  def query
    <<-SQL
      -- SQL query
    SQL
  end

  def transform(query_results)
    # Optional data transformation in ruby
  end
end
