# A week that the owner does not work, in every project (rule 12). It is kept by its Monday.
class CreateWeeksOff < ActiveRecord::Migration[8.1]
  def change
    create_table :weeks_off do |t|
      t.date :starts_on, null: false, index: { unique: true }
      t.timestamps
    end
    add_check_constraint :weeks_off, "extract(isodow from starts_on) = 1", name: "weeks_off_start_on_monday"
  end
end
