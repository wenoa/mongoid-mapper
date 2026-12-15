module MongoidMapper
  # Writes made through a query do not go through the instances: the current identity map is told about them. Each
  # method of the query that writes is here, one by one; Mongoid writes the other side of an association with them
  # too: `update_all` for `dependent: :nullify`, `add_to_set` and `pull` for a has_and_belongs_to_many.
  module IdentityMappedContext
    def delete
      IdentityMap
        .current
        .deleting_the_documents_reached_by(self) { super }
    end
    alias delete_all delete

    def set(...)
      updating_through_the_identity_map { super }
    end

    def unset(...)
      updating_through_the_identity_map { super }
    end

    def inc(...)
      updating_through_the_identity_map { super }
    end

    def mul(...)
      updating_through_the_identity_map { super }
    end

    def set_max(...)
      updating_through_the_identity_map { super }
    end
    alias clamp_lower_bound set_max

    def set_min(...)
      updating_through_the_identity_map { super }
    end
    alias clamp_upper_bound set_min

    def bit(...)
      updating_through_the_identity_map { super }
    end

    def push(...)
      updating_through_the_identity_map { super }
    end

    def push_all(...)
      updating_through_the_identity_map { super }
    end

    def pull(...)
      updating_through_the_identity_map { super }
    end

    def pull_all(...)
      updating_through_the_identity_map { super }
    end

    def add_to_set(...)
      updating_through_the_identity_map { super }
    end

    def add_each_to_set(...)
      updating_through_the_identity_map { super }
    end

    def pop(...)
      updating_through_the_identity_map { super }
    end

    # It also writes the fields it renames to.
    def rename(some_renames)
      applying(UpdateByQuery.of_the_fields(some_renames.values, klass)) { updating_through_the_identity_map { super } }
    end

    def find_one_and_update(...)
      IdentityMap
        .current
        .rejecting(Unsupported.find_one_and_update) { super }
    end

    def find_one_and_replace(...)
      IdentityMap
        .current
        .rejecting(Unsupported.find_one_and_replace) { super }
    end

    def find_one_and_delete(...)
      IdentityMap
        .current
        .rejecting(Unsupported.find_one_and_delete) { super }
    end

    private

    # `update` and `update_all` write through it. With upsert, the write may create a document.
    def update_documents(an_update, a_method = :update_one, some_options = {})
      return IdentityMap.current.rejecting(Unsupported.upsert) { super } if some_options[:upsert] == true
      return applying(UpdateByQuery.of(an_update, klass)) { updating_the_first_document_through_the_identity_map { super } } if a_method == :update_one

      applying(UpdateByQuery.of(an_update, klass)) { updating_through_the_identity_map { super } }
    end

    def updating_through_the_identity_map(&)
      IdentityMap
        .current
        .updating_the_documents_reached_by(self, &)
    end

    def updating_the_first_document_through_the_identity_map(&)
      IdentityMap
        .current
        .updating_the_first_document_reached_by(self, &)
    end

    # The identity map sees the update before MongoDB applies it.
    def applying(an_update, &)
      IdentityMap
        .current
        .applying(an_update, &)
    end
  end

  Mongoid::Contextual::Mongo.prepend(IdentityMappedContext)

  # Every atomic write by query, such as set, inc or push, collects through these the fields it writes: the current
  # identity map sees them before MongoDB applies the write.
  module FieldsCollectedByAWriteByQuery
    private

    def collect_operations(...)
      applying_the_fields_collected { super }
    end

    def collect_each_operations(...)
      applying_the_fields_collected { super }
    end

    def collect_unset_operations(...)
      applying_the_fields_collected { super }
    end

    def applying_the_fields_collected
      some_fields = yield
      IdentityMap
        .current
        .applying(UpdateByQuery.of_the_fields(some_fields.keys, klass)) { some_fields }
    end
  end

  Mongoid::Contextual::Mongo.prepend(FieldsCollectedByAWriteByQuery)

  # A query of embedded documents writes the document that embeds them by their position in the stored list.
  module WritesByQueryOfEmbeddedDocuments
    def update(...)
      rejecting { super }
    end

    def update_all(...)
      rejecting { super }
    end

    def delete(...)
      rejecting { super }
    end
    alias delete_all delete

    private

    def rejecting(&)
      IdentityMap
        .current
        .rejecting(Unsupported.writing_embedded_documents_by_query, &)
    end
  end

  Mongoid::Contextual::Memory.prepend(WritesByQueryOfEmbeddedDocuments)
end
