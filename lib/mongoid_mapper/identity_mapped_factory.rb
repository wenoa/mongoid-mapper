module MongoidMapper
  # Every instance Mongoid builds from the database goes through here.
  module IdentityMappedFactory
    # Mongoid always sends the class, the attributes and the criteria of the query, if any.
    def execute_from_db(a_class, some_attributes, a_criteria, *, **)
      id = some_attributes["_id"]
      # An embedded document lives inside its root, whatever its class, a document without an identity cannot have a
      # single instance, and the identity map does not support reading only some of the fields.
      return super if EmbeddedDocumentsBuilt.now? || id.nil?
      return IdentityMap.current.rejecting(Unsupported.only_and_without) { super } if read_with_only_some_fields?(a_criteria)

      IdentityMap
        .current
        .instance_for(a_class, id) { super }
    end

    private

    # An association builds its documents without the criteria of a query.
    def read_with_only_some_fields?(a_criteria)
      a_criteria.is_a?(Mongoid::Criteria) &&
        a_criteria
          .options
          .key?(:fields)
    end
  end

  Mongoid::Factory
    .singleton_class
    .prepend(IdentityMappedFactory)

  # Whether a document is embedded depends on where it is read, not on its class: a class that embeds itself
  # recursively is also stored at the root.
  module EmbeddedDocumentsBuilt
    BUILDING = :mongoid_mapper_embedded_documents_built

    class << self
      def now?
        Thread.current.fetch(BUILDING, 0).positive?
      end

      def during
        Thread.current[BUILDING] = Thread.current.fetch(BUILDING, 0) + 1
        yield
      ensure
        Thread.current[BUILDING] -= 1
      end
    end

    def build(...)
      EmbeddedDocumentsBuilt.during { super }
    end
  end

  Mongoid::Association::Embedded::EmbedsMany::Buildable.prepend(EmbeddedDocumentsBuilt)
  Mongoid::Association::Embedded::EmbedsOne::Buildable.prepend(EmbeddedDocumentsBuilt)

  # Reading in advance what some documents hold, with includes, sets it on them as stored. Inside an identity map, a
  # document reads its children, and the documents it relates to, when the code reads them, as memory has them; only
  # the parent a belongs_to holds, which is an instance of the map, is read in advance. With eager_load, the query
  # builds the documents with what they hold, and a document read earlier is the instance of the map, as it is.
  module AssociationsReadInAdvance
    def run
      return super if @use_lookup || @associations.all?(Mongoid::Association::Referenced::BelongsTo)

      IdentityMap
        .current
        .reading_in_advance_the_children { super }
    end
  end

  Mongoid::Association::Eager.prepend(AssociationsReadInAdvance)
end
