module MongoidMapper
  # What a transaction wrote is undone if it does not commit. Every document it wrote, or failed to write, goes back
  # to what is stored before each new attempt and when the transaction ends, once it can read again: a write the
  # database rejects aborts the transaction, and nothing can be read inside it after that. An embedded document it
  # writes is told apart, while it can undo the write, by the values it was read with.
  class TransactionWrites
    def initialize
      @written_documents = Set.new
      @embedded_documents_as_read = {}.compare_by_identity
    end

    # Only its first write of the document finds them as they were read.
    def writing(a_root)
      a_root
        ._descendants
        .reject { |an_embedded_document| @embedded_documents_as_read.key?(an_embedded_document) }
        .each { |an_embedded_document| @embedded_documents_as_read[an_embedded_document] = an_embedded_document.as_read }
    end

    # Inside it, what is stored is what it wrote; once undone, what was stored before.
    def read_from?(an_embedded_document, some_stored_fields)
      @embedded_documents_as_read
        .fetch(an_embedded_document) { an_embedded_document }
        .read_from?(some_stored_fields)
    end

    def wrote(a_document)
      @written_documents << a_document
    end

    def failed_to_write(a_document)
      @written_documents << a_document
    end

    def attempt
      restore_the_written_documents
      yield.tap { @written_documents.clear }
    end

    def ended
      restore_the_written_documents
    end

    # Mongoid.transaction drives the session itself.
    def through_a_session(_a_function)
      yield
    end

    private

    def restore_the_written_documents
      @written_documents.each(&:restore_to_what_is_stored)
    end
  end
end
