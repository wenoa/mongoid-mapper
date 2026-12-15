module MongoidMapper
  # Outside a transaction every write is final, and a document that failed to be written can read what is stored
  # right away.
  class NoTransaction
    def wrote(_a_document)
    end

    def failed_to_write(a_document)
      a_document.restore_to_what_is_stored
    end

    def writing(_a_root)
    end

    def read_from?(an_embedded_document, some_stored_fields)
      an_embedded_document.read_from?(some_stored_fields)
    end

    # The code drives a transaction through a session, without Mongoid.transaction.
    def through_a_session(a_function)
      raise Unsupported.driving_a_transaction_through(a_function)
    end
  end
end
