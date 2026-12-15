module MongoidMapper
  class << self
    def comparison_with_what_is_stored(an_identity_map)
      ComparisonWithWhatIsStored.of(an_identity_map)
    end
  end

  # Compares every instance of an identity map, and every document it reaches through an association, with its
  # stored document. With a single instance per document, a test no longer reads back from the database what it
  # already holds: this comparison is what guarantees that what the test sees in memory is what was stored. Both
  # sides hold only the documents that differ, so a test compares them with eq and its failure shows the diff.
  class ComparisonWithWhatIsStored
    class << self
      def of(an_identity_map)
        instances = an_identity_map.instances
        documents = DocumentInTheComparison.each_of(
          instances.reject(&:destroyed?),
          every_document_reached_from(instances + an_identity_map.instances_apart).reject(&:destroyed?),
          an_identity_map.witness_of_what_is_stored,
        )
        new(in_memory_of(documents), stored_of(documents))
      end

      private

      # A document that was never saved is not in the identity map, only in the associations that reach it, and it
      # reaches others in turn: the search goes on until it finds no new one, so that a missing save shows up.
      # Another instance of a document in the map is another document to compare.
      def every_document_reached_from(some_documents)
        documents_reached = (some_documents + WhatADocumentHolds.documents_reached_from(some_documents))
          .uniq(&:__id__)
        return documents_reached if documents_reached.size == some_documents.size

        every_document_reached_from(documents_reached)
      end

      def in_memory_of(some_documents)
        some_documents.to_h { |a_document|
          [a_document.name, a_document.as_compared]
        }
      end

      # A query for the documents of each collection.
      # Mongoid answers a new instance of the collection each time, which is not equal to the others: the documents
      # are grouped by its name.
      def stored_of(some_documents)
        some_documents
          .group_by { |a_document| a_document.collection.namespace }
          .values
          .flat_map { |the_documents_of_a_collection| stored_documents_of(the_documents_of_a_collection) }
          .to_h
      end

      # Inside a transaction, what is stored is what the transaction sees.
      def stored_documents_of(some_documents_of_a_collection)
        documents_by_id = some_documents_of_a_collection.group_by(&:_id)
        collection = some_documents_of_a_collection.first.collection
        collection
          .find(
            { _id: { "$in" => some_documents_of_a_collection.map(&:_id) } },
            session: Mongoid::Threaded.get_session(client: collection.client),
          )
          .flat_map { |a_stored_document|
            documents_by_id
              .fetch(a_stored_document["_id"])
              .map { |a_document|
                [a_document.name, a_document.stored_as_compared(a_stored_document)]
              }
          }
      end
    end

    def initialize(some_documents_in_memory, some_stored_documents)
      @everything_in_memory = some_documents_in_memory
      @everything_stored = some_stored_documents
    end

    def in_memory
      @everything_in_memory.slice(*names_of_the_documents_that_differ)
    end

    def stored
      @everything_stored.slice(*names_of_the_documents_that_differ)
    end

    private

    def names_of_the_documents_that_differ
      @everything_in_memory
        .keys
        .reject { |a_name|
          @everything_in_memory.slice(a_name) == @everything_stored.slice(a_name)
        }
    end
  end
  private_constant :ComparisonWithWhatIsStored

  # What a document holds in memory through one of its associations, as the comparison sees it: what it adds to the
  # document in memory and as stored, the documents it reaches and the fields of the document it leaves out. Each
  # kind of association of Mongoid answers what it holds; an association answers nothing for what it does not hold.
  class WhatAnAssociationHolds
    def initialize(an_association, a_document)
      @association = an_association
      @document = a_document
    end

    def in_memory
      []
    end

    def stored
      []
    end

    def documents_reached
      []
    end

    # The fields of the document in memory, without the ones it leaves out.
    def fields_kept_of(some_fields)
      some_fields
    end

    # Autobuild builds a document only for an association that holds one alone.
    def documents_held_alone
      []
    end

    private

    def what_it_holds
      @document.ivar(@association.name)
    end

    # The field the comparison shows what it holds in.
    def its_field
      @association
        .name
        .to_s
    end
  end
  private_constant :WhatAnAssociationHolds

  # The documents a document holds in a list, through a has_many or a has_and_belongs_to_many. Once read, the whole
  # list is compared, in memory and as stored. Mongoid adds a document created for the list without reading the
  # rest: a list not read is not compared.
  class DocumentsHeldInAList < WhatAnAssociationHolds
    def in_memory
      return [] unless the_list.loaded?

      [[its_field, as_read(the_list.documents.map(&:_id))]]
    end

    def stored
      return [] unless the_list.loaded?

      [[its_field, as_read(stored_ids)]]
    end

    def documents_reached
      the_list.documents
    end

    private

    def the_list
      ListInMemory.of(what_it_holds)
    end

    def stored_ids
      @association
        .criteria(@document)
        .pluck(:_id)
    end

    # The ids of the documents of the list, as the comparison sees them.
    # :nocov:
    def as_read(_some_ids)
      raise NotImplementedError
    end
    # :nocov:
  end
  private_constant :DocumentsHeldInAList

  # The children a document holds through a has_many.
  class ChildrenThroughAHasMany < DocumentsHeldInAList
    private

    # The order of the association is the order of the list.
    def as_read(some_ids)
      some_ids
    end
  end
  private_constant :ChildrenThroughAHasMany

  # The document a document holds alone, through a has_one, a belongs_to or an embeds_one, if there is one. One that
  # autobuild built on a read and nobody changed is not a document of the domain yet.
  class DocumentHeldAlone < WhatAnAssociationHolds
    def documents_held_alone
      AtMostOneDocument
        .new(what_it_holds)
        .documents
    end

    private

    def built_on_a_read?(a_document)
      DocumentBuiltOnARead
        .new(a_document, fields_the_association_sets, @document)
        .untouched?
    end

    def fields_the_association_sets
      []
    end
  end
  private_constant :DocumentHeldAlone

  # The child a document holds through a has_one, if there is one. Once read, with a child or without one, it is
  # compared as a list, since the database may hold more than one.
  class ChildThroughAHasOne < DocumentHeldAlone
    def in_memory
      [[its_field, documents_reached.map(&:_id)]]
    end

    def stored
      [[its_field, stored_ids]]
    end

    def documents_reached
      documents_held_alone.reject { |a_child| built_on_a_read?(a_child) }
    end

    private

    # The key to its parent.
    def fields_the_association_sets
      [@association.foreign_key]
    end

    # The query Mongoid reads the child with, its scope and its key included. A has_many exposes it as criteria; a
    # has_one keeps it private.
    def stored_ids
      @association
        .send(:query_criteria, @document._id, @document)
        .pluck(:_id)
    end
  end
  private_constant :ChildThroughAHasOne

  # The parent a document holds through a belongs_to, if there is one. Its id is a field of the document.
  class ParentThroughABelongsTo < DocumentHeldAlone
    def documents_reached
      documents_held_alone.reject { |a_parent| built_on_a_read?(a_parent) }
    end

    # The key to a parent built on a read is not a value of the domain either.
    def fields_kept_of(some_fields)
      some_fields.except(
        *documents_held_alone
          .select { |a_parent| built_on_a_read?(a_parent) }
          .map { @association.foreign_key },
      )
    end
  end
  private_constant :ParentThroughABelongsTo

  # The documents a document holds through a has_and_belongs_to_many. Their ids are a field of the document; once
  # read, the documents themselves are compared too, since one of them may no longer be stored.
  class DocumentsThroughAHasAndBelongsToMany < DocumentsHeldInAList
    private

    # What is stored is which documents it relates to, in its own field: the order a read lists them in is not.
    def as_read(some_ids)
      some_ids.sort
    end
  end
  private_constant :DocumentsThroughAHasAndBelongsToMany

  # The documents a document embeds through an embeds_many. They travel inside it, but the documents they reach
  # through their own associations do not.
  class DocumentsEmbeddedThroughAnEmbedsMany < WhatAnAssociationHolds
    def documents_reached
      WhatADocumentHolds.documents_reached_from(what_it_holds)
    end

    # Each of them leaves out its own fields. The document lists them in the order Mongoid keeps them in.
    def fields_kept_of(some_fields)
      some_fields.merge(
        some_fields
          .slice(@association.store_as)
          .transform_values { |the_fields_of_each_one|
            the_fields_of_each_one
              .zip(what_it_holds.send(:_unscoped))
              .map { |the_fields, an_embedded_document|
                WhatADocumentHolds
                  .new(an_embedded_document)
                  .fields_kept_of(the_fields)
              }
          },
      )
    end
  end
  private_constant :DocumentsEmbeddedThroughAnEmbedsMany

  # The document a document embeds through an embeds_one, if there is one. It travels inside it, but the documents
  # it reaches through its own associations do not.
  class DocumentEmbeddedThroughAnEmbedsOne < DocumentHeldAlone
    def documents_reached
      WhatADocumentHolds.documents_reached_from(documents_held_alone)
    end

    # One built on a read is left out whole; any other leaves out its own fields.
    def fields_kept_of(some_fields)
      documents_held_alone.reduce(some_fields) { |the_fields, an_embedded_document|
        next the_fields.except(@association.store_as) if built_on_a_read?(an_embedded_document)

        the_fields.merge(
          the_fields
            .slice(@association.store_as)
            .transform_values { |its_fields|
              WhatADocumentHolds
                .new(an_embedded_document)
                .fields_kept_of(its_fields)
            },
        )
      }
    end
  end
  private_constant :DocumentEmbeddedThroughAnEmbedsOne

  # The document that embeds an embedded document is the one compared. The root of a class that embeds documents of
  # its own class has this association too, though nothing embeds it.
  class DocumentThatEmbedsIt < WhatAnAssociationHolds; end
  private_constant :DocumentThatEmbedsIt

  # What autobuild builds when the association of a document is read, and nobody changed since, is not a document of
  # the domain yet: the comparison leaves it out of what that document holds. Its id is new, and the association may
  # set the key to its parent. Once it holds another document, besides the one that built it, it leads the comparison
  # to that one. For any other document that holds it, it is a document never saved.
  class DocumentBuiltOnARead
    def initialize(a_document, some_fields_the_association_sets, the_document_holding_it)
      @document = a_document
      @fields_the_association_sets = some_fields_the_association_sets
      @document_holding_it = the_document_holding_it
    end

    def untouched?
      @document.__built_on_a_read_by__?(@document_holding_it) &&
        @document.new_record? &&
        changed_by_nobody_but_the_association? &&
        holds_none_but_the_document_holding_it? &&
        embeds_none_but_the_ones_built_on_a_read?
    end

    private

    # A document embedded in it travels inside it: building one, or changing one, changes it.
    def embeds_none_but_the_ones_built_on_a_read?
      @document._children.all? { |an_embedded_document|
        DocumentBuiltOnARead
          .new(an_embedded_document, [], @document)
          .untouched?
      }
    end

    def holds_none_but_the_document_holding_it?
      WhatADocumentHolds
        .new(@document)
        .documents_reached
        .all? { |a_document_reached| a_document_reached.equal?(@document_holding_it) }
    end

    # Mongoid counts a value given by default as a change: it still is the one given, even one computed on each build.
    def changed_by_nobody_but_the_association?
      (@document.changed - @fields_the_association_sets)
        .all? { |a_field| still_given_by_default?(a_field) }
    end

    def still_given_by_default?(a_field)
      values_given_by_default = @document.__values_given_by_default__
      values_given_by_default.key?(a_field) &&
        values_given_by_default.fetch(a_field) == value_now_of(a_field)
    end

    def value_now_of(a_field)
      @document
        .attributes
        .fetch(a_field)
    end
  end
  private_constant :DocumentBuiltOnARead

  # The getter of an association reads it outside without_autobuild and, when it holds nothing, autobuild builds its
  # document right after, through the setter. A document the code creates and assigns is not built on a read.
  module AutobuildThatMarksWhatItBuilds
    def __built_on_a_read_by__?(a_document)
      @__built_on_a_read__ == true && @__document_that_built_it_on_a_read__.equal?(a_document)
    end

    def __built_on_a_read_by__!(a_document)
      @__built_on_a_read__ = true
      @__document_that_built_it_on_a_read__ = a_document
    end

    def __built_by_the_code__!
      @__built_on_a_read__ = false
    end

    # Public, as in Mongoid: includes builds what each document holds through it.
    def __build__(a_name, an_object, an_association, *)
      super.tap {
        WhatADocumentHolds
          .through(an_association, self)
          .documents_held_alone
          .each { |a_document_held| mark_how_it_was_built(a_document_held, a_name) }
        @__autobuilding__ = false
      }
    end

    private

    def get_relation(a_name, an_association, *)
      super.tap { |what_it_holds|
        @__autobuilding__ = a_name if about_to_autobuild?(an_association, what_it_holds)
      }
    end

    # Mongoid binds the other side of an association that builds its document, and the code assigns it on its own.
    def mark_how_it_was_built(a_document_held, a_name)
      return a_document_held.__built_on_a_read_by__!(self) if @__autobuilding__ == a_name

      a_document_held.__built_by_the_code__! unless _binding?
    end

    def about_to_autobuild?(an_association, what_it_holds)
      !without_autobuild? &&
        an_association.autobuilding? &&
        AtMostOneDocument
          .new(what_it_holds)
          .documents
          .empty?
    end
  end
  Mongoid::Document.prepend(AutobuildThatMarksWhatItBuilds)

  # The values a document got from the defaults of its fields, so that the comparison tells them from a change.
  module ValuesGivenByDefault
    def __values_given_by_default__
      @__values_given_by_default__ ||= {}
    end

    private

    def apply_default(a_name)
      super
      __values_given_by_default__[a_name] = attributes[a_name]
    end
  end
  Mongoid::Document.prepend(ValuesGivenByDefault)

  # A number that is not a number. Ruby does not take it as equal to itself; the comparison does, since it is the
  # same value in memory and as stored.
  class NotANumber
    def ==(another_value)
      another_value.is_a?(self.class)
    end
  end
  private_constant :NotANumber

  # The value of a field as the comparison sees it.
  class ValueAsCompared
    # A value of the database is a value of BSON: a list and a hash hold other values.
    def what_is_compared(a_value)
      return NotANumber.new if a_value.is_a?(Float) && a_value.nan?

      case a_value
      when Array
        a_value.map { |an_element| what_is_compared(an_element) }
      when Hash
        a_value.transform_values { |an_element| what_is_compared(an_element) }
      else
        a_value
      end
    end
  end
  private_constant :ValueAsCompared

  # The value of an embeds_one as the comparison sees it: the document it embeds.
  class DocumentEmbeddedAloneAsCompared
    def initialize(an_embedded_class)
      @embedded_class = an_embedded_class
    end

    def what_is_compared(a_value)
      DocumentAsCompared
        .new(a_value, @embedded_class)
        .to_h
    end
  end
  private_constant :DocumentEmbeddedAloneAsCompared

  # The value of an embeds_many as the comparison sees it: the list of the documents it embeds.
  class DocumentsEmbeddedInAListAsCompared
    def initialize(an_embedded_class)
      @embedded_class = an_embedded_class
    end

    def what_is_compared(a_value)
      a_value.map { |an_embedded_document|
        DocumentAsCompared
          .new(an_embedded_document, @embedded_class)
          .to_h
      }
    end
  end
  private_constant :DocumentsEmbeddedInAListAsCompared

  # A document as the comparison sees it, its embedded documents included. An association left empty is stored as
  # [] and has no key in memory, and a field without value in memory may have no key as stored: both count as
  # absent. A list field stored empty is a value.
  class DocumentAsCompared
    HOW_EACH_KIND_OF_EMBEDDED_DOCUMENT_IS_COMPARED = {
      Mongoid::Association::Embedded::EmbedsOne => DocumentEmbeddedAloneAsCompared,
      Mongoid::Association::Embedded::EmbedsMany => DocumentsEmbeddedInAListAsCompared,
    }.freeze

    def initialize(some_fields, a_document_class)
      @fields = some_fields
      @document_class = a_document_class
    end

    def to_h
      @fields
        .to_h
        .compact
        .reject { |a_field, a_value|
          a_value == [] && of_an_association?(a_field)
        }
        .to_h { |a_field, a_value| [a_field, as_compared(a_field, a_value)] }
    end

    private

    def of_an_association?(a_field)
      @document_class
        .relations
        .key?(a_field) ||
        embedded_associations_by_the_field_they_are_stored_in.key?(a_field)
    end

    # The value of an embedded association is a document, alone or in the list of an embeds_many; the value of a
    # field stays as it is.
    def as_compared(a_field, a_value)
      how_each_field_is_compared
        .fetch(a_field) { ValueAsCompared.new }
        .what_is_compared(a_value)
    end

    def how_each_field_is_compared
      embedded_associations_by_the_field_they_are_stored_in.transform_values { |an_association|
        HOW_EACH_KIND_OF_EMBEDDED_DOCUMENT_IS_COMPARED
          .fetch(an_association.class)
          .new(an_association.klass)
      }
    end

    def embedded_associations_by_the_field_they_are_stored_in
      @document_class
        .embedded_relations
        .values
        .to_h { |an_association| [an_association.store_as, an_association] }
    end
  end
  private_constant :DocumentAsCompared

  # What a document holds in memory through its associations. It lives apart from the document, so a model that
  # answers a message with the same name does not change the comparison.
  class WhatADocumentHolds
    # What a document holds through each kind of association of Mongoid. A kind without an entry raises a KeyError
    # instead of leaving what it holds out of the comparison.
    WHAT_EACH_KIND_OF_ASSOCIATION_HOLDS = {
      Mongoid::Association::Referenced::HasMany => ChildrenThroughAHasMany,
      Mongoid::Association::Referenced::HasOne => ChildThroughAHasOne,
      Mongoid::Association::Referenced::BelongsTo => ParentThroughABelongsTo,
      Mongoid::Association::Referenced::HasAndBelongsToMany => DocumentsThroughAHasAndBelongsToMany,
      Mongoid::Association::Embedded::EmbedsMany => DocumentsEmbeddedThroughAnEmbedsMany,
      Mongoid::Association::Embedded::EmbedsOne => DocumentEmbeddedThroughAnEmbedsOne,
      Mongoid::Association::Embedded::EmbeddedIn => DocumentThatEmbedsIt,
    }.freeze

    class << self
      def documents_reached_from(some_documents)
        some_documents.flat_map { |a_document|
          new(a_document).documents_reached
        }
      end

      def through(an_association, a_document)
        WHAT_EACH_KIND_OF_ASSOCIATION_HOLDS
          .fetch(an_association.class)
          .new(an_association, a_document)
      end
    end

    def initialize(a_document)
      @document = a_document
    end

    def documents_reached
      through_each_association.flat_map(&:documents_reached)
    end

    def in_memory
      through_each_association.flat_map(&:in_memory)
    end

    def stored
      through_each_association.flat_map(&:stored)
    end

    def fields_kept_of(some_fields)
      through_each_association.reduce(some_fields) { |the_fields, what_an_association_holds|
        what_an_association_holds.fields_kept_of(the_fields)
      }
    end

    private

    # An association never touched holds nothing in memory.
    def through_each_association
      @document
        .class
        .relations
        .values
        .select { |an_association| AssociationsInMemory.touched?(@document, an_association) }
        .map { |an_association| self.class.through(an_association, @document) }
    end
  end
  private_constant :WhatADocumentHolds

  # A document as it takes part in the comparison, with its name in it. The children read are not part of the
  # document: a write to a child through another path leaves them as they were read.
  class DocumentInTheComparison
    class << self
      # The instance of the identity map is the document; without one, the first instance reached is. Another instance
      # of the same document, reached through an association, is numbered apart.
      def each_of(some_instances_of_the_map, some_documents_reached, a_witness_of_the_reads)
        some_documents_reached
          .reject { |a_document_reached|
            some_instances_of_the_map.any? { |an_instance| an_instance.equal?(a_document_reached) }
          }
          .then { |the_others| some_instances_of_the_map + the_others }
          .group_by { |a_document| name_of(a_document) }
          .flat_map { |a_name, some_instances|
            [
              new(some_instances.first, a_name, a_witness_of_the_reads),
              *numbered_apart(a_name, some_instances.drop(1), a_witness_of_the_reads),
            ]
          }
      end

      private

      def name_of(a_document)
        "#{a_document.class} #{a_document._id}"
      end

      def numbered_apart(a_name, some_instances, a_witness_of_the_reads)
        some_instances
          .map
          .with_index(1) { |an_instance, a_number|
            new(an_instance, "#{a_name}, another instance #{a_number}", a_witness_of_the_reads)
          }
      end
    end

    def initialize(a_document, a_name, a_witness_of_the_reads)
      @document = a_document
      @name = a_name
      @witness_of_the_reads = a_witness_of_the_reads
    end

    attr_reader :name

    def _id
      @document._id
    end

    def collection
      @document.collection
    end

    def as_compared
      compared(
        what_it_holds.fields_kept_of(fields_of(@document)),
        what_it_holds.in_memory,
      )
    end

    def stored_as_compared(a_stored_document)
      compared(
        fields_of(as_read(a_stored_document)),
        what_it_holds.stored,
      )
    end

    private

    def compared(some_fields, what_the_associations_add)
      DocumentAsCompared
        .new(
          some_fields.merge(what_the_associations_add.to_h),
          @document.class,
        )
        .to_h
    end

    # The stored document as the read of this instance would build it.
    def as_read(a_stored_document)
      StoredDocument
        .new(@document, a_stored_document, @witness_of_the_reads)
        .built
    end

    # Going through BSON leaves every value as the database returns it: a Time, with milliseconds.
    def fields_of(a_document)
      BSON::Document
        .from_bson(
          BSON::ByteBuffer.new(
            a_document
              .as_document
              .to_bson
              .to_s,
          ),
        )
        .to_h
    end

    def what_it_holds
      WhatADocumentHolds.new(@document)
    end
  end
  private_constant :DocumentInTheComparison
end
