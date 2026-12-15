module MongoidMapper
  # With no identity map open, every read builds its own instance and every write goes its own way.
  class NoIdentityMap
    def during(&)
      IdentityMap.current_during(IdentityMap.new, &)
    end

    def instance_for(_a_class, _an_id)
      yield
    end

    # Mongoid supports every function.
    def rejecting(_an_unsupported_function)
      yield
    end

    def applying(_an_update)
      yield
    end

    def reading_in_advance_the_children
      yield
    end

    def saving(_a_document)
      yield
    end

    def inserted_together(_some_documents)
    end

    def deleting(_a_document)
      yield
    end

    def deleting_the_documents_reached_by(_a_context)
      yield
    end

    def writing_atomically(_a_document)
      yield
    end

    def updating_the_documents_reached_by(_a_context)
      yield
    end

    def updating_the_first_document_reached_by(_a_context)
      yield
    end

    def during_a_transaction
      yield
    end

    def during_a_transaction_attempt
      yield
    end

    def driving_a_transaction_through_a_session(_a_function)
      yield
    end
  end
end
