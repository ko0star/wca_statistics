#!/usr/bin/env ruby

require 'tmpdir'
require 'time'
require_relative "helpers"
require_relative "../core/database"

def split_database_dump(filename, tables_to_import)
  header = +"".b
  table_indices = {}
  table_name = nil
  output = nil
  definition = nil

  File.open(filename, "rb") do |dump|
    # MySQL does not recognize the sandbox directive emitted by mariadb-dump.
    first_line = dump.gets
    header << first_line if first_line && !first_line.match?(%r{\A/\*M?!999999\\- enable the sandbox mode})

    dump.each_line do |line|
      if (table_start = line.match(/\A-- Table structure for table `([^`]+)`/))
        abort "Unfinished CREATE TABLE for #{table_name}" if definition

        output&.close
        output = nil
        table_name = table_start[1]
        if tables_to_import.include?(table_name)
          output = File.open("#{table_name}.sql", "wb")
          output.write(header)
          table_indices[table_name] = []
        end
      end

      if table_name.nil?
        header << line
        next
      end
      next unless output

      # Keep only the table definition in memory. Write INSERT statements directly to disk.
      definition ||= +"".b if line.start_with?("CREATE TABLE ")
      if definition
        definition << line
        next unless line.start_with?(")") || line.chomp.end_with?(";")

        definition.gsub!(/,\s*KEY (.\w+.) (\([^)]*\))/m) do
          table_indices.fetch(table_name) << "CREATE INDEX #{$1} ON #{table_name} #{$2};"
          ""
        end
        line = definition
        definition = nil
      end

      output.write(line)
    end
  end

  abort "Unfinished CREATE TABLE for #{table_name}" if definition
  table_indices
ensure
  output&.close
end

tables_to_import = ARGV.empty? ? Database::REQUIRED_TABLES : ARGV.uniq
unknown_tables = tables_to_import - Database::REQUIRED_TABLES

unless unknown_tables.empty?
  abort "Unknown table(s): #{unknown_tables.join(', ')}\nAvailable tables: #{Database::REQUIRED_TABLES.join(', ')}"
end

partial_update = !ARGV.empty?

Dir.mktmpdir do |temporary_directory|
  Dir.chdir(temporary_directory) do
    database_export_url = "https://www.worldcubeassociation.org/wst/wca-developer-database-dump.zip"
    archive_filename = "wca-developer-database-dump.dump"
    filename = "wca-developer-database-dump.sql"
    config = Database::DATABASE_CONFIG
    database_name = config.fetch("database")
    mysql = ["mysql", "--user=#{config.fetch("username")}", "--password=#{config.fetch("password")}"]
    abort "Could not connect to MySQL" unless system(*mysql, "-e", "SELECT 1", out: File::NULL)

    Helpers.timed_task("Downloading #{database_export_url}") do
      abort "Could not download the WCA database dump" unless system("wget", "--quiet", "-O", archive_filename, database_export_url)
    end
    Helpers.timed_task("Unzipping #{archive_filename}") do
      abort "Could not unzip the WCA database dump" unless system("unzip", "-q", archive_filename, filename)
      File.delete(archive_filename)
    end
    Helpers.timed_task("Importing #{filename} into #{database_name}") do
      table_indices = split_database_dump(filename, tables_to_import)
      missing_tables = tables_to_import - table_indices.keys
      abort "Tables not found in the database dump: #{missing_tables.join(', ')}" unless missing_tables.empty?

      unless partial_update
        database_identifier = "`#{database_name.gsub('`', '``')}`"
        recreate_sql = "DROP DATABASE IF EXISTS #{database_identifier}; CREATE DATABASE #{database_identifier}"
        abort "Could not recreate #{database_name}" unless system(*mysql, "-e", recreate_sql)
      end

      tables_to_import.each do |table_name|
        puts "  - Importing table #{table_name}"
        table_filename = "#{table_name}.sql"
        indices = table_indices.fetch(table_name)
        indices += Database::INDICES if table_name == "results"
        File.open(table_filename, "ab") do |file|
          file.puts "", indices
        end

        abort "Could not import table #{table_name}" unless system(*mysql, "--database=#{database_name}", in: table_filename)
      end
    end

    # A partial import may use a newer dump than the rest of the database, so we
    # record its timestamp separately instead of replacing the global one.
    export_timestamp = File.mtime(filename)
    metadata_fields = if partial_update
                        tables_to_import.map { |table_name| "#{table_name}_export_timestamp" }
                      else
                        ["export_timestamp"]
                      end
    metadata_statements = metadata_fields.flat_map do |field|
      [
        "DELETE FROM wca_statistics_metadata WHERE field = '#{field}'",
        "INSERT INTO wca_statistics_metadata (field, value) VALUES ('#{field}', '#{export_timestamp.iso8601}')",
      ]
    end
    store_metadata_sql = "CREATE TABLE IF NOT EXISTS wca_statistics_metadata (field varchar(255), value varchar(255)); #{metadata_statements.join('; ')}"
    abort "Could not store export metadata" unless system(*mysql, "--database=#{database_name}", "-e", store_metadata_sql)
  end
end
