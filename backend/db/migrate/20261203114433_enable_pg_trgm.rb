# Trigram matching, so a GIN index can serve "name contains ..." (ILIKE '%term%')
# searches on employees.full_name without a sequential scan.
class EnablePgTrgm < ActiveRecord::Migration[8.1]
  def change
    enable_extension "pg_trgm"
  end
end
