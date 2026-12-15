module MongoidMapper
  # The values a read gave the fields a stored document lacked, by their defaults, given back to what is stored of
  # it, and of each document it embeds, at any depth: a default may give another value each time. A witness of the
  # reads tells which instance was read from each stored embedded document.
  class ValuesRead
    def initialize(a_document, a_witness_of_the_reads)
      @document = a_document
      @witness_of_the_reads = a_witness_of_the_reads
    end

    def read_from?(some_stored_fields)
      @witness_of_the_reads.read_from?(@document, some_stored_fields)
    end

    def given_to(some_stored_fields)
      @document.give_its_defaults_to(some_stored_fields)
      @document
        .class
        .embedded_relations
        .each_value { |an_association| given_through(an_association, some_stored_fields) }
    end

    private

    # Each stored embedded document gets the values of the instance read from it, paired as a read again pairs them:
    # among equal ones, in their order.
    def given_through(an_association, some_stored_fields)
      values_not_taken = InstancesNotTaken.new(
        embedded_through(an_association).map { |an_instance| self.class.new(an_instance, @witness_of_the_reads) },
      )
      Array
        .wrap(some_stored_fields.fetch(an_association.store_as) { [] })
        .each { |some_stored_embedded_fields|
          values_not_taken
            .take_the_first_that(NoValuesRead.new) { |the_values_read| the_values_read.read_from?(some_stored_embedded_fields) }
            .given_to(some_stored_embedded_fields)
        }
    end

    # An association never touched built no document.
    def embedded_through(an_association)
      return [] unless AssociationsInMemory.touched?(@document, an_association)

      Array.wrap(@document.ivar(an_association.name))
    end
  end
  private_constant :ValuesRead

  # A stored embedded document no instance was read from: it is built with the values its defaults give it.
  class NoValuesRead
    def given_to(_some_stored_fields)
    end
  end
  private_constant :NoValuesRead

  # A document as a read builds it from what is stored, but without the code its class runs when the application
  # reads one: that code may change the instances of the map. A field the stored document lacks has the value the read
  # gave the instance in memory.
  class StoredDocument
    def initialize(a_document, its_stored_fields, a_witness_of_the_reads)
      @document = a_document
      @stored_fields = its_stored_fields.deep_dup
      @witness_of_the_reads = a_witness_of_the_reads
    end

    def built
      fields_stored = @stored_fields.keys
      ValuesRead
        .new(@document, @witness_of_the_reads)
        .given_to(@stored_fields)
      @document
        .class
        .with_callbacks(false) {
          @document
            .class
            .instantiate(@stored_fields)
        }
        .tap { |a_stored_document|
          a_stored_document.apply_defaults
          a_stored_document.given_by_default_beyond(fields_stored)
        }
    end
  end
  private_constant :StoredDocument
end
