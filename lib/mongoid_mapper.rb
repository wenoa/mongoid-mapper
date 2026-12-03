require "mongoid"

require_relative "mongoid_mapper/duplicate_key"
require_relative "mongoid_mapper/duplicate_key_detection"
require_relative "mongoid_mapper/transaction_aware_collection"
require_relative "mongoid_mapper/tz_normalization"
require_relative "mongoid_mapper/document"
require_relative "mongoid_mapper/identity_map"
require_relative "mongoid_mapper/no_identity_map"
require_relative "mongoid_mapper/no_transaction"
require_relative "mongoid_mapper/transaction_writes"
require_relative "mongoid_mapper/identity_mapped_factory"
require_relative "mongoid_mapper/identity_mapped_document"
require_relative "mongoid_mapper/identity_mapped_context"
require_relative "mongoid_mapper/identity_mapped_transaction"

module MongoidMapper
  class << self
    def with_identity_map(&)
      IdentityMap.current.during(&)
    end
  end
end
