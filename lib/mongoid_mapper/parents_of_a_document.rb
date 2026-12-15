module MongoidMapper
  # The parents a document refers to through its belongs_to, among the instances an identity map already read. They
  # keep the children they read, this document among them, until they are released.
  class ParentsOfADocument
    def initialize(a_document, an_identity_map)
      @document = a_document
      @identity_map = an_identity_map
    end

    def release_after_a_delete
      release_each { |a_field| [@document.attributes[a_field]] }
    end

    # The one it left, the one it moved to, or the one whose children it changed the order or the selection of.
    def release_after_a_save
      release_each { |a_field|
        @document
          .previous_changes
          .fetch(a_field) { [@document.attributes[a_field]] }
      }
    end

    # A write by query changes the document behind its back: the parents it had and the ones it has.
    def release_across
      attributes_before = @document
        .attributes
        .dup
      yield.tap {
        release_each { |a_field|
          [attributes_before[a_field], @document.attributes[a_field]]
        }
      }
    end

    private

    # The values a field of the document had and has, for the key and for the class of each parent.
    def release_each(&some_values_of_a_field)
      @document
        .class
        .relations
        .values
        .grep(Mongoid::Association::Referenced::BelongsTo)
        .each { |a_belongs_to| release_through(a_belongs_to, some_values_of_a_field) }
    end

    def release_through(a_belongs_to, some_values_of_a_field)
      @identity_map
        .instances_already_read_with_a_value_among(
          a_belongs_to.klass,
          :_id,
          some_values_of_a_field.call(a_belongs_to.foreign_key),
        )
        .each { |a_parent|
          AssociationsInMemory
            .new(a_parent, @identity_map)
            .release_the_children
        }
    end
  end
  private_constant :ParentsOfADocument
end
