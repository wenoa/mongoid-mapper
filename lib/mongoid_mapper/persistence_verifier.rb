module MongoidMapper
  class << self
    def differences_with_what_is_stored(an_identity_map)
      PersistenceVerifier.new(an_identity_map).differences
    end
  end

  # Compares every instance of an identity map with its stored document. With a single instance per document, a
  # test no longer reads back from the database what it already holds: this comparison is what guarantees that
  # what the test sees in memory is what was stored.
  class PersistenceVerifier
    def initialize(an_identity_map)
      @identity_map = an_identity_map
    end

    def differences
      @identity_map
        .instances
        .group_by { |an_instance| an_instance.class.collection }
        .flat_map { |a_collection, some_instances| differences_in(a_collection, some_instances) }
    end

    private

    def differences_in(a_collection, some_instances)
      stored_documents = stored_documents_in(a_collection, some_instances)
      some_instances.flat_map { |an_instance|
        next an_instance.differences_when_absent unless stored_documents.key?(an_instance._id)

        an_instance.differences_with(stored_documents[an_instance._id])
      }
    end

    def stored_documents_in(a_collection, some_instances)
      a_collection
        .find(_id: { "$in" => some_instances.map(&:_id) })
        .to_h { |a_stored_document| [a_stored_document["_id"], a_stored_document] }
    end
  end
  private_constant :PersistenceVerifier

  # Each instance tells how it differs from what is stored.
  module IdentityMappedDocument
    def differences_with(a_stored_document)
      fields = fields_that_differ_from(a_stored_document)
      return [] if fields.empty?

      ["#{self.class} #{_id}: in memory differs from what is stored in #{fields.join(', ')}"]
    end

    def differences_when_absent
      return [] if destroyed?

      ["#{self.class} #{_id}: is not in the database"]
    end

    private

    def fields_that_differ_from(a_stored_document)
      document_in_memory = as_it_would_be_stored
      (document_in_memory.keys | a_stored_document.keys).reject { |a_field|
        document_in_memory[a_field] == a_stored_document[a_field] ||
          (without_value?(document_in_memory[a_field]) && without_value?(a_stored_document[a_field]))
      }
    end

    # Going through BSON leaves every value as the database returns it: a Time, with milliseconds.
    def as_it_would_be_stored
      BSON::Document.from_bson(BSON::ByteBuffer.new(as_document.to_bson.to_s))
    end

    # An empty embedded association is stored as [] and has no key in memory.
    def without_value?(a_value)
      a_value.nil? || a_value == []
    end
  end
end
