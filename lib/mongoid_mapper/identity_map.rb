module MongoidMapper
  # While an identity map is open, every database document has a single instance in memory: reading a document
  # that was already read returns that same instance. The persistence layer then behaves like an in-memory model,
  # where an object never has two copies that change through different paths.
  class IdentityMap
    THREAD_KEY = :mongoid_mapper_identity_map
    private_constant :THREAD_KEY

    class << self
      def current
        Thread.current.fetch(THREAD_KEY) { NoIdentityMap.new }
      end

      def current_during(an_identity_map)
        Thread.current[THREAD_KEY] = an_identity_map
        yield an_identity_map
      ensure
        Thread.current[THREAD_KEY] = NoIdentityMap.new
      end
    end

    def initialize
      @instances_by_collection = Hash.new { |instances, a_collection_name| instances[a_collection_name] = {} }
      @transaction = NoTransaction.new
    end

    def during
      yield
    end

    def instances
      @instances_by_collection
        .values
        .flat_map(&:values)
    end

    def instance_for(a_class, an_id)
      instances_of_the_class = instances_of(a_class)
      instances_of_the_class.fetch(an_id) { instances_of_the_class[an_id] = yield }
    end

    def instances_already_read(a_class, some_ids)
      instances_of(a_class)
        .slice(*some_ids)
        .values
    end

    def forget(a_document)
      instances_of(a_document.class).delete(a_document._id)
    end

    # A failed save leaves the document as it is stored, like a model that validates before changing. A save fails
    # with an error, or without one when the document keeps the changes it could not write.
    def saving(a_document)
      yield.tap { settle a_document }
    rescue StandardError
      @transaction.failed_to_write a_document
      raise
    end

    def deleting(a_document)
      yield.tap { deleted a_document }
    end

    # A delete by query does not go through the instances: the ones it reaches end up deleted in memory too.
    def deleting_the_documents_reached_by(a_context)
      reached_instances = instances_already_read(a_context.klass, a_context.pluck(:_id))
      yield.tap {
        reached_instances.each { |an_instance|
          an_instance.deleted_by_a_query
          deleted an_instance
        }
      }
    end

    def refresh(a_document)
      a_document.reload
    end

    # Associations to other collections keep the session they were read in: when the transaction ends, they are
    # released so that the next read uses the current session.
    def during_a_transaction
      @transaction = TransactionWrites.new
      yield
    ensure
      @transaction.ended
      @transaction = NoTransaction.new
      instances.each(&:release_associations_to_other_collections)
    end

    def during_a_transaction_attempt(&)
      @transaction.attempt(&)
    end

    private

    def instances_of(a_class)
      @instances_by_collection[a_class.collection_name]
    end

    # A save that fails without an error does not reach the database: the transaction can still read.
    def settle(a_document)
      return a_document.restore_to_what_is_stored if a_document.changed?

      register a_document
    end

    def register(a_document)
      root = a_document._root
      instances_of(root.class)[root._id] = root
      @transaction.wrote a_document
    end

    def deleted(a_document)
      a_document.release_from_the_parents_in(self)
      @transaction.wrote a_document
    end
  end
end
