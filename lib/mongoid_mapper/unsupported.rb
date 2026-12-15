module MongoidMapper
  # A function of Mongoid the identity map does not support, used while one is open.
  class Unsupported < StandardError
    class << self
      def upsert
        new("upsert")
      end

      def becomes
        new("becomes")
      end

      def only_and_without
        new("only and without")
      end

      def find_one_and_update
        new("find_one_and_update")
      end

      def find_one_and_replace
        new("find_one_and_replace")
      end

      def find_one_and_delete
        new("find_one_and_delete")
      end

      def limit_and_skip_in_a_write_by_query
        new("limit and skip in a write by query")
      end

      def writing_the_class_of_a_document
        new("writing the class of a document")
      end

      def writing_by_query_a_field_of_a_document_embedded_in_a_list
        new("writing by query a field of a document embedded in a list")
      end

      def recursive_embedding
        new("recursively_embeds_many and recursively_embeds_one")
      end

      def touch
        new("touch")
      end

      def atomically
        new("atomically")
      end

      def writing_embedded_documents_by_query
        new("update, update_all, delete and delete_all of a query of embedded documents")
      end

      def another_persistence_context
        new("with, or another client, database or collection than the ones of the class")
      end

      def default_scope_of_embedded_documents
        new("a default_scope in the class of embedded documents")
      end

      def polymorphic_associations
        new("polymorphic associations")
      end

      def an_own_primary_key
        new("an own primary_key")
      end

      def two_classes_without_inheritance_in_one_collection
        new("two classes without inheritance in one collection")
      end

      def ids_that_are_a_hash
        new("ids that are a Hash")
      end

      # A function of a session that drives a transaction, such as start_transaction.
      def driving_a_transaction_through(a_function_of_a_session)
        new(a_function_of_a_session)
      end
    end

    def initialize(a_function)
      super("The identity map does not support #{a_function}")
    end
  end

  # The functions of Mongoid the identity map does not support that depend on how a class is declared or on the id of
  # a document. A collection holds the documents of a single class and its subclasses.
  class FunctionsOfAClassNotSupported
    def initialize
      @root_classes_by_collection = {}
    end

    def check(a_class)
      check_how_it_is_declared(a_class)
      raise Unsupported.two_classes_without_inheritance_in_one_collection unless root_class_of(a_class.collection_name) { a_class.root_class } == a_class.root_class
    end

    def check_the_id(an_id)
      raise Unsupported.ids_that_are_a_hash if an_id.is_a?(Hash)
    end

    # A document is told apart by the collection of its class and its id: it is stored where its class stores it.
    def check_where_it_is_stored(a_persistence_context, a_class)
      raise Unsupported.another_persistence_context unless place_of(a_persistence_context) == place_of(Mongoid::PersistenceContext.new(a_class))
    end

    private

    # The classes of the documents it embeds are declared with it.
    def check_how_it_is_declared(a_class)
      raise Unsupported.recursive_embedding if a_class.cyclic
      raise Unsupported.polymorphic_associations if a_class.relations.values.any?(&:polymorphic?)
      raise Unsupported.an_own_primary_key if a_class.relations.values.any? { |an_association| an_association.options.key?(:primary_key) }

      a_class
        .embedded_relations
        .each_value { |an_association| check_how_an_embedded_class_is_declared(an_association.klass) }
    end

    # The documents a scope hides are still stored in the list.
    def check_how_an_embedded_class_is_declared(an_embedded_class)
      raise Unsupported.default_scope_of_embedded_documents if an_embedded_class.default_scoping?

      check_how_it_is_declared(an_embedded_class)
    end

    def place_of(a_persistence_context)
      [a_persistence_context.client_name, a_persistence_context.database_name, a_persistence_context.collection_name]
    end

    def root_class_of(a_collection_name)
      @root_classes_by_collection.fetch(a_collection_name) {
        @root_classes_by_collection[a_collection_name] = yield
      }
    end
  end
  private_constant :FunctionsOfAClassNotSupported
end
