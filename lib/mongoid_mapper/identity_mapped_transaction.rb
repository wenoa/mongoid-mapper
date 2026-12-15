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

  # Only Mongoid.transaction drives the session of a transaction: the identity map rejects one the code drives.
  module IdentityMappedSession
    def with_transaction(...)
      IdentityMap
        .current
        .driving_a_transaction_through_a_session("with_transaction") { super }
    end

    def start_transaction(...)
      IdentityMap
        .current
        .driving_a_transaction_through_a_session("start_transaction") { super }
    end

    def abort_transaction(...)
      IdentityMap
        .current
        .driving_a_transaction_through_a_session("abort_transaction") { super }
    end

    def commit_transaction(...)
      IdentityMap
        .current
        .driving_a_transaction_through_a_session("commit_transaction") { super }
    end
  end

  Mongo::Session.prepend(IdentityMappedSession)
end
