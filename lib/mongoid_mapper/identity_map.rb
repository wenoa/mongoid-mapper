module MongoidMapper
  # While an identity map is open, every database document has a single instance in memory: reading a document
  # that was already read returns that same instance. The persistence layer then behaves like an in-memory model,
  # where an object never has two copies that change through different paths.
  class IdentityMap
    THREAD_KEY = :mongoid_mapper_identity_map
    private_constant :THREAD_KEY

    class << self
      def current
        Thread
          .current
          .fetch(THREAD_KEY) { NoIdentityMap.new }
      end

      def current_during(an_identity_map)
        previous_identity_map = current
        Thread.current[THREAD_KEY] = an_identity_map
        yield an_identity_map
      ensure
        Thread.current[THREAD_KEY] = previous_identity_map
      end
    end

    def initialize
      @instances_by_identity = {}
      @transaction = NoTransaction.new
      @instances_apart = []
      @functions_of_a_class_not_supported = FunctionsOfAClassNotSupported.new
    end

    def during
      yield
    end

    def instances
      @instances_by_identity.values
    end

    # Other instances of documents of the map, which the code may change and save: one saved over the instance of the
    # map, or one whose stored document became another class.
    attr_reader :instances_apart

    def hold_apart(a_document)
      @instances_apart << a_document
    end

    def instance_for(a_class, an_id)
      supporting(a_class, an_id, a_class.persistence_context)
      the_key = [a_class.collection_name, an_id]
      @instances_by_identity.fetch(the_key) { @instances_by_identity[the_key] = yield }
    end

    def instances_already_read_with_a_value_among(a_class, a_field, some_values)
      instances
        .grep(a_class)
        .select { |an_instance| some_values.include?(an_instance.public_send(a_field)) }
    end

    def forget(a_document)
      @instances_by_identity.delete_if { |_an_identity, an_instance| an_instance.equal?(a_document) }
    end

    # A function of Mongoid the identity map does not support.
    def rejecting(an_unsupported_function)
      raise an_unsupported_function
    end

    # The children of a document, and the documents it relates to, are read when the code reads them, as memory has
    # them: none is read in advance.
    def reading_in_advance_the_children
      []
    end

    def applying(an_update)
      an_update.check_it_is_supported
      yield
    end

    # A failed save leaves the document as it is stored, like a model that validates before changing. A save fails
    # with an error, or without one when the document keeps the changes it could not write. An instance cannot change
    # its class.
    def saving(a_document)
      about_to_write(a_document)
      rejecting(Unsupported.writing_the_class_of_a_document) if a_document.changes_its_class?
      begin
        yield.tap { settle a_document }
      rescue StandardError
        @transaction.failed_to_write a_document
        raise
      end
    end

    def inserted_together(some_documents)
      some_documents.each { |a_document| register a_document }
    end

    # Deleting an embedded document writes the document that embeds it.
    def deleting(a_document)
      about_to_write(a_document)
      yield.tap {
        deleted a_document
        next refresh_the_instances_of(a_document) if a_document.embedded?

        other_instances_of(a_document).each { |an_instance| deleted_by_a_query an_instance }
      }
    end

    # A delete by query does not go through the instances: the ones it reaches end up deleted in memory too.
    def deleting_the_documents_reached_by(a_context)
      supporting_the_query(a_context)
      instances_reached = instances_of_the_documents(a_context.klass, a_context.criteria.pluck(:_id))
      yield.tap {
        instances_reached.each { |an_instance| deleted_by_a_query an_instance }
      }
    end

    # An atomic operation writes the document without saving it: its parents read their children again. Writing an
    # embedded document writes its root, which, read again, finds each embedded document in its stored place.
    def writing_atomically(a_document, &)
      about_to_write(a_document)
      ParentsOfADocument
        .new(a_document, self)
        .release_across(&)
        .tap {
          refresh_the_instances_of(a_document)
          wrote a_document._root
        }
    end

    # An update by query does not go through the instances: the ones it reaches are read again. The parents of a
    # document it reaches, read or not in the map, read their children again.
    def updating_the_documents_reached_by(a_context, &)
      updating_the_documents_of(a_context, a_context.criteria, &)
    end

    # MongoDB writes only the first document the query finds, whatever its sort.
    def updating_the_first_document_reached_by(a_context, &)
      updating_the_documents_of(a_context, a_context.criteria.reorder({}).limit(1), &)
    end

    # Associations to other collections keep the session they were read in: when the transaction ends, they are
    # released so that the next read uses the current session.
    def during_a_transaction
      a_transaction_around = @transaction
      @transaction = TransactionWrites.new
      yield
    ensure
      @transaction.ended
      @transaction = a_transaction_around
      release_the_associations_read_in_a_transaction
    end

    # Only Mongoid.transaction drives the session of a transaction.
    def driving_a_transaction_through_a_session(a_function, &)
      @transaction.through_a_session(a_function, &)
    end

    def during_a_transaction_attempt(&)
      @transaction.attempt(&)
    end

    # An embedded document without an identity of its own is told apart by the values it was read with: the ones it
    # had before a transaction wrote it, while the transaction can undo the write.
    def read_from?(an_embedded_document, some_stored_fields)
      @transaction.read_from?(an_embedded_document, some_stored_fields)
    end

    # What is stored, once no transaction can undo a write: an embedded document without an identity of its own was
    # read from the stored one with its values.
    def witness_of_what_is_stored
      NoTransaction.new
    end

    # Another instance saved whole does not replace the instance of the map, which reads what it saved, as every
    # other instance of the document does.
    def keep_as_the_document(a_root)
      the_instance = instance_for(a_root.class, a_root._id) { a_root }
      hold_apart(a_root) unless the_instance.equal?(a_root)
      refresh_the_instances_of(a_root)
    end

    # An instance read again as stored, after a write failed or was undone, is an instance of the document again, and
    # the parents it had and has read their children again.
    def read_again_as_stored(a_document, &)
      ParentsOfADocument
        .new(a_document, self)
        .release_across(&)
      return if a_document.embedded?

      keep_as_the_document(a_document)
    end

    # Every other instance of the document reads what this one wrote.
    def refresh_the_instances_of(a_root)
      other_instances_of(a_root).each { |an_instance| refresh an_instance }
    end

    private

    def supporting(a_class, an_id, a_persistence_context)
      @functions_of_a_class_not_supported.check(a_class)
      @functions_of_a_class_not_supported.check_the_id(an_id)
      @functions_of_a_class_not_supported.check_where_it_is_stored(a_persistence_context, a_class)
    end

    # Every write of a document, of any kind, goes through here first. Writing an embedded document writes its root,
    # and a transaction keeps, for each document embedded in it, the values it was read with.
    def about_to_write(a_document)
      a_root = a_document._root
      supporting(a_root.class, a_root._id, a_root.persistence_context)
      @transaction.writing(a_root)
    end

    # MongoDB writes and deletes every document a query matches, whatever its limit or skip.
    def supporting_the_query(a_context)
      @functions_of_a_class_not_supported.check(a_context.klass)
      @functions_of_a_class_not_supported.check_where_it_is_stored(a_context.klass.persistence_context, a_context.klass)
      rejecting(Unsupported.limit_and_skip_in_a_write_by_query) if a_context.criteria.options.slice(:limit, :skip).any?
    end

    def release_the_associations_read_in_a_transaction
      instances.each { |an_instance|
        AssociationsInMemory
          .new(an_instance, self)
          .release_the_ones_to_other_collections
      }
    end

    # The instances, of the map or apart, of each document. An embedded document is not one of them, even with the
    # same id.
    def instances_of_the_documents(a_class, some_ids)
      (instances + @instances_apart)
        .reject(&:embedded?)
        .select { |an_instance|
          an_instance.class.collection_name == a_class.collection_name && some_ids.include?(an_instance._id)
        }
    end

    # Writing an embedded document writes the stored document of its root.
    def other_instances_of(a_document)
      a_root = a_document._root
      instances_of_the_documents(a_root.class, [a_root._id])
        .reject { |an_instance| an_instance.equal?(a_root) }
    end

    # What a transaction undoes reaches every instance of the document it wrote.
    def wrote(a_document)
      @transaction.wrote a_document
      other_instances_of(a_document).each { |an_instance| @transaction.wrote an_instance }
    end

    def updating_the_documents_of(a_context, the_documents_written)
      supporting_the_query(a_context)
      copies_of_the_documents_reached = documents_reached_outside_the_map_by(a_context.klass, the_documents_written)
      instances_reached = instances_of_the_documents(a_context.klass, copies_of_the_documents_reached.map(&:_id))
      yield.tap {
        instances_reached.each { |an_instance|
          ParentsOfADocument
            .new(an_instance, self)
            .release_across { refresh an_instance }
          wrote an_instance
        }
        copies_of_the_documents_reached.each { |a_document|
          ParentsOfADocument
            .new(a_document, self)
            .release_across {
              InstanceReadAgain
                .keeping_the_unsaved_changes_of(a_document, self)
                .read_again
            }
        }
      }
    end

    # Copies the code never sees: without the code its class runs when the application reads a document.
    def documents_reached_outside_the_map_by(a_class, a_criteria)
      self.class.current_during(NoIdentityMap.new) {
        a_class.with_callbacks(false) { a_criteria.to_a }
      }
    end

    # An instance cannot change its class: when the stored document is of another class, the next read builds it.
    def refresh(a_document)
      InstanceReadAgain
        .keeping_the_unsaved_changes_of(a_document, self)
        .read_again
      held_apart_from_the_map(a_document) unless a_document.of_the_class_it_names?
    end

    def held_apart_from_the_map(a_document)
      forget a_document
      hold_apart a_document
    end

    # A save that fails without an error does not reach the database: the transaction can still read.
    def settle(a_document)
      return a_document.restore_to_what_is_stored if a_document.changed?

      register a_document
    end

    def register(a_document)
      keep_as_the_document(a_document._root)
      ParentsOfADocument
        .new(a_document, self)
        .release_after_a_save
      wrote a_document
    end

    def deleted_by_a_query(an_instance)
      an_instance.deleted_by_a_query
      deleted an_instance
    end

    # A deleted document is no longer read: a document stored again with its id is another one.
    def deleted(a_document)
      forget a_document
      ParentsOfADocument
        .new(a_document, self)
        .release_after_a_delete
      instances.each { |an_instance|
        AssociationsInMemory
          .new(an_instance, self)
          .release_the_ones_holding(a_document)
      }
      wrote a_document
    end
  end
end
