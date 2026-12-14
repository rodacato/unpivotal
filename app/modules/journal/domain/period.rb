module Journal
  module Domain
    # One day, or one week from Monday to Sunday.
    Period = Data.define(:starts_on, :ends_on) do
      def self.day(date) = new(starts_on: date, ends_on: date)

      def self.week(date)
        monday = Iteration.monday_of(date)
        new(starts_on: monday, ends_on: monday + 6)
      end

      def day? = starts_on == ends_on
      def days = starts_on..ends_on
      def week = Period.week(starts_on)
    end
  end
end
