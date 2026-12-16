require "time"
require_relative "database"

class Statistic
  KOREA_COUNTRY_ID = "Korea"

  def title
    [@title_ko, @title].compact.join(" / ")
  end

  def query
    raise "Must implement #query"
  end

  def query_results
    Database.client.query(query)
  end

  def transform(query_results)
    query_results.each(as: :array)
  end

  def data
    @data ||= transform(query_results)
  end

  def heading
    paragraphs = ["## #{title}", @note_ko]
    paragraphs << "*#{@note.split.join(' ')}*" if @note
    paragraphs.compact.join("\n\n") + "\n\n"
  end

  def top
    timestamp = Time.parse(Database.metadata["export_timestamp"])
    heading + timestamp.strftime("*Updated on %e %B %Y*\n\n")
  end

  def markdown
    top + markdown_table(@table_header, data)
  end

  def markdown_table(header, data)
    numbered_header = { "#" => :right }.merge(header)
    table = "| #{numbered_header.keys.join(' | ')} |\n"
    alignments = { left: ":---", center: ":--:", right: "---:" }
    table += "| #{numbered_header.values.map { |alignment| alignments[alignment] }.join(' | ')} |\n"
    data.each_with_index do |row, index|
      table += "| #{([index + 1] + row).join(' | ')} |\n"
    end
    table
  end

  def korea_country_id
    KOREA_COUNTRY_ID
  end

  def korean_person_filter(person_alias = "person")
    "#{person_alias}.country_id = '#{korea_country_id}'"
  end

  def korean_competition_filter(competition_alias = "competition")
    "#{competition_alias}.country_id = '#{korea_country_id}'"
  end

  def korean_country_filter(country_alias = "country")
    "#{country_alias}.id = '#{korea_country_id}'"
  end
end
