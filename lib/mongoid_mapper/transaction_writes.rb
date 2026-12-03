module MongoidMapper
  # What a transaction wrote is undone if it does not commit. Every document it wrote, or failed to write, goes back
  # to what is stored before each new attempt and when the transaction ends, once it can read again: a write the
  # database rejects aborts the transaction, and nothing can be read inside it after that.
  class TransactionWrites
    def initialize
      @written_documents = Set.new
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

    private

    def restore_the_written_documents
      @written_documents.each(&:restore_to_what_is_stored)
    end
  end
end
