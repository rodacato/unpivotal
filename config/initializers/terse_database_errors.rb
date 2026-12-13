# PostgreSQL puts the refused row in its error, and the error goes to the log with the owner's text.
# Terse errors say which rule was broken and leave the row out.
module TerseDatabaseErrors
  def configure_connection
    super
    @raw_connection.set_error_verbosity(PG::PQERRORS_TERSE)
  end
end

ActiveSupport.on_load(:active_record_postgresqladapter) { prepend TerseDatabaseErrors }
