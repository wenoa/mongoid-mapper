module MongoidMapper
  # With no identity map open, every read builds its own instance and every write goes its own way.
  class NoIdentityMap
    def during(&)
      IdentityMap.current_during(IdentityMap.new, &)
    end

    def instance_for(_a_class, _an_id)
      yield
    end

    def saving(_a_document)
      yield
    end

    def deleting(_a_document)
      yield
    end

    def deleting_the_documents_reached_by(_a_context)
      yield
    end

    def refresh(_a_document); end

    def during_a_transaction
      yield
    end

    def during_a_transaction_attempt
      yield
    end
  end
end
