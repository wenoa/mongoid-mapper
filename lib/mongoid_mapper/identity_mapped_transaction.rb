module MongoidMapper
  # The driver runs the block of a transaction again after a transient error: the current identity map is told about
  # every attempt.
  module IdentityMappedTransaction
    def transaction(&)
      identity_map = IdentityMap.current
      identity_map.during_a_transaction {
        super() {
          identity_map.during_a_transaction_attempt(&)
        }
      }
    end
  end

  Mongoid::Clients::Sessions::ClassMethods.prepend(IdentityMappedTransaction)
end
