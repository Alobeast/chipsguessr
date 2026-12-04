module DatabaseHelpers
  private
    # Rows in every table of the database: playing a game must not write any.
    def database_row_count
      connection = ActiveRecord::Base.connection
      connection.tables.sum do |table|
        connection.select_value("SELECT count(*) FROM #{connection.quote_table_name(table)}")
      end
    end
end
