module Importing
  module Adapters
    # What a file needs to be a GitHub board. Other fields are welcome: every board has its own.
    class GitHubBoardContract < Dry::Validation::Contract
      json do
        required(:items).value(:array, min_size?: 1).each do
          hash do
            required(:title).filled(:string, format?: /[^[:space:]]/)
            optional(:status).maybe(:string)
            optional(:kind).maybe(:string)
            optional(:type).maybe(:string)
            optional(:priority).maybe(:string)
            required(:content).hash do
              optional(:type).maybe(:string)
              optional(:body).maybe(:string)
              optional(:url).maybe(:string)
            end
          end
        end
        optional(:totalCount).maybe(:integer)
      end

      # gh brings 30 items unless it is asked for more, and says nothing about the rest.
      rule(:items, :totalCount) do
        key(:totalCount).failure("cut_short") if values[:totalCount].to_i > values[:items].size
      end
    end
  end
end
