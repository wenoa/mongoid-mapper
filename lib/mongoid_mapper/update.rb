module MongoidMapper
  # The fields a write stores, by their names in the database, and the fields that name the class of a document it
  # writes. An instance cannot change its class.
  class Update
    class << self
      # The operations as MongoDB receives them: a rename also writes the field it renames to.
      def as_sent(some_operations, the_fields_of_the_classes)
        new(fields_in(some_operations), the_fields_of_the_classes)
      end

      private

      def fields_in(some_operations)
        some_operations
          .values
          .flat_map(&:keys)
          .concat(some_operations.fetch("$rename") { {} }.values)
      end
    end

    def initialize(some_fields, the_fields_of_the_classes)
      @fields = some_fields
      @fields_of_the_classes = the_fields_of_the_classes
    end

    def check_it_is_supported
      raise Unsupported.writing_the_class_of_a_document if @fields.intersect?(@fields_of_the_classes)
    end
  end
  private_constant :Update

  # An update by query of the documents of a class. It does not go through the instances of the embedded documents:
  # it cannot write a field of one in a list, which only its position in the stored list tells apart. The class of the
  # document it embeds alone is named in its own field.
  class UpdateByQuery < Update
    class << self
      # Prepared as Mongoid prepares an update.
      def of(some_operations, a_class)
        of_the_fields(fields_in(Mongoid::AtomicUpdatePreparer.prepare(some_operations, a_class)), a_class)
      end

      # By the names the code gives them.
      def of_the_fields(some_field_names, a_class)
        new(
          some_field_names.map { |a_field_name| a_class.database_field_name(a_field_name) },
          [a_class.discriminator_key, *fields_of_the_classes_embedded_alone_in(a_class)],
          embedded_through(a_class, Mongoid::Association::Embedded::EmbedsMany).map(&:store_as),
        )
      end

      private

      def fields_of_the_classes_embedded_alone_in(a_class)
        embedded_through(a_class, Mongoid::Association::Embedded::EmbedsOne).map { |an_association|
          "#{an_association.store_as}.#{an_association.klass.discriminator_key}"
        }
      end

      def embedded_through(a_class, a_kind_of_association)
        a_class
          .embedded_relations
          .values
          .grep(a_kind_of_association)
      end
    end

    def initialize(some_fields, the_fields_of_the_classes, the_fields_of_the_lists_of_embedded_documents)
      super(some_fields, the_fields_of_the_classes)
      @fields_of_the_lists_of_embedded_documents = the_fields_of_the_lists_of_embedded_documents
    end

    def check_it_is_supported
      super
      raise Unsupported.writing_by_query_a_field_of_a_document_embedded_in_a_list if writes_a_field_of_a_document_embedded_in_a_list?
    end

    private

    def writes_a_field_of_a_document_embedded_in_a_list?
      @fields
        .map { |a_field| a_field.split(".") }
        .any? { |a_path| a_path.size > 1 && @fields_of_the_lists_of_embedded_documents.include?(a_path.first) }
    end
  end
  private_constant :UpdateByQuery
end
