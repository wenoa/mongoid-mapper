module MongoidMapper
  # Outside a transaction every write is final, and a document that failed to be written can read what is stored
  # right away.
  class NoTransaction
    def wrote(_a_document); end

    def failed_to_write(a_document)
      a_document.restore_to_what_is_stored
    end
  end
end
