module MongoidMapper
  # An embedded document as it was read, before a write that can still be undone: it was read from the stored one
  # with the fields it had then, or with the ones it has now.
  class EmbeddedDocumentAsRead
    def initialize(an_embedded_document, its_fields_as_read)
      @embedded_document = an_embedded_document
      @fields_as_read = its_fields_as_read
    end

    def read_from?(some_stored_fields)
      @embedded_document.read_from?(some_stored_fields) ||
        @embedded_document.read_with_from?(@fields_as_read, some_stored_fields)
    end
  end
  private_constant :EmbeddedDocumentAsRead
end
