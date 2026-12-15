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
require_relative "mongoid_mapper/embedded_document_as_read"
require_relative "mongoid_mapper/at_most_one_document"
require_relative "mongoid_mapper/unsupported"
require_relative "mongoid_mapper/update"
require_relative "mongoid_mapper/list_in_memory"
require_relative "mongoid_mapper/stored_document"
require_relative "mongoid_mapper/associations_in_memory"
require_relative "mongoid_mapper/parents_of_a_document"
require_relative "mongoid_mapper/instance_read_again"
require_relative "mongoid_mapper/identity_mapped_factory"
require_relative "mongoid_mapper/identity_mapped_document"
require_relative "mongoid_mapper/identity_mapped_context"
require_relative "mongoid_mapper/identity_mapped_transaction"

module MongoidMapper
  class << self
    def with_identity_map(&)
      IdentityMap
        .current
        .during(&)
    end

    def without_identity_map(&)
      IdentityMap.current_during(NoIdentityMap.new, &)
    end
  end
end
