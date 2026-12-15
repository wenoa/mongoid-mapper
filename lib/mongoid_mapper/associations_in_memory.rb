module MongoidMapper
  # What a document holds in memory through one of its associations. The identity map releases what it holds in
  # other collections, so that the next read goes to the database, and reads again what it embeds, over the instances
  # it already holds. What was never saved cannot be read again: it stays as it is.
  class AssociationInMemory
    def initialize(a_document, an_association, an_identity_map)
      @document = a_document
      @association = an_association
      @identity_map = an_identity_map
    end

    # :nocov:
    def release
      raise NotImplementedError
    end

    def read_again_with(_a_read_again)
      raise NotImplementedError
    end
    # :nocov:
  end
  private_constant :AssociationInMemory

  # The documents a document references in a list, through a has_many or a has_and_belongs_to_many.
  class ReferencedDocumentsInAList < AssociationInMemory
    def release
      never_saved = ListInMemory
        .of(@document.ivar(@association.name))
        .documents
        .select(&:new_record?)
      @document.remove_ivar(@association.name)
      list_first(never_saved)
      read_as_in_memory
    end

    # They live in other collections: the next read finds them as stored.
    def read_again_with(_a_read_again)
      release
    end

    private

    # :nocov:
    def read_as_in_memory
      raise NotImplementedError
    end
    # :nocov:

    # The first read after the release builds a new list, which starts with them.
    def list_first(some_documents_the_database_does_not_list)
      some_documents_the_database_does_not_list.each { |a_document|
        @document
          .public_send(@association.name)
          ._target
          .push(a_document)
      }
    end
  end
  private_constant :ReferencedDocumentsInAList

  # A list read again reflects memory: a child of the map the code changed without saving it is listed if, as it is in
  # memory, the association selects it, whatever its key, its class or its scope, in the order of the association.
  class ChildrenInAList < ReferencedDocumentsInAList
    private

    def read_as_in_memory
      the_list = @document.public_send(@association.name)._target
      selected, left_out = children_changed.partition { |a_child| a_child._matches?(selector) }
      the_list._unloaded = the_list
        ._unloaded
        .or(_id: { "$in" => selected.map(&:_id) })
        .not_in(_id: left_out.map(&:_id))
    end

    def selector
      @association
        .criteria(@document)
        .selector
    end

    def children_changed
      @identity_map
        .instances
        .grep(@association.klass)
        .select(&:changed?)
    end
  end
  private_constant :ChildrenInAList

  # The documents it references keep its ids in its own field: the read lists them as it is in memory.
  class DocumentsReferencedByIdsInAList < ReferencedDocumentsInAList
    private

    def read_as_in_memory
    end
  end
  private_constant :DocumentsReferencedByIdsInAList

  # The document a document references alone, through a has_one or a belongs_to, if there is one.
  class ReferencedDocumentAlone < AssociationInMemory
    def release
      @document.remove_ivar(@association.name) unless holds_a_document_never_saved?
    end

    # It lives in another collection: the next read finds it as stored.
    def read_again_with(_a_read_again)
      release
    end

    private

    def holds_a_document_never_saved?
      AtMostOneDocument
        .new(@document.ivar(@association.name))
        .documents
        .any?(&:new_record?)
    end
  end
  private_constant :ReferencedDocumentAlone

  # The saved instances a document embeds that no stored embedded document was read again over yet.
  class InstancesNotTaken
    def initialize(some_saved_instances)
      @instances = some_saved_instances.dup
    end

    # The first one that satisfies the condition, which is taken, or the alternative when none does.
    def take_the_first_that(an_alternative, &)
      @instances
        .find(-> { an_alternative }, &)
        .tap { |an_instance| @instances.delete_if { |a_saved_instance| a_saved_instance.equal?(an_instance) } }
    end
  end
  private_constant :InstancesNotTaken

  # The documents a document embeds, which travel inside it: there is nothing in another collection to release. Each
  # stored one, in the order of the stored document, is read again over the first saved instance not taken yet that is
  # the same document: the one with its identity, or, without an identity of its own, one that was read with its
  # values. One the instances lack is the stored document itself. The ones never saved stay.
  class EmbeddedDocuments < AssociationInMemory
    def release
    end

    def read_again_with(a_read_again)
      instances = held_in_memory
      instances_not_taken = InstancesNotTaken.new(instances.reject(&:new_record?))
      hold(
        in_the_order_held(
          stored_in(a_read_again).map { |a_stored_embedded_document|
            instance_of(a_stored_embedded_document, instances_not_taken).tap { |an_instance|
              a_read_again.of_the_embedded(an_instance, a_stored_embedded_document)
            }
          },
          instances.select(&:new_record?),
        ),
      )
    end

    # One its document may no longer hold, held again in its stored place: reading the document again keeps a single
    # instance for each stored one.
    def hold_again(an_embedded_document)
      hold(held_in_memory + [an_embedded_document])
      InstanceReadAgain
        .keeping_the_unsaved_changes_of(@document, @identity_map)
        .read_again
    end

    private

    def instance_of(a_stored_embedded_document, the_instances_not_taken)
      the_instances_not_taken.take_the_first_that(a_stored_embedded_document) { |a_saved_instance|
        the_same_document?(a_saved_instance, a_stored_embedded_document)
      }
    end

    # :nocov:
    def the_same_document?(_a_saved_instance, _a_stored_embedded_document)
      raise NotImplementedError
    end
    # :nocov:

    def stored_in(a_read_again)
      documents_in(a_read_again.stored_through(@association.name))
    end

    # Reading what it holds does not build a document.
    def held_in_memory
      @document.send(:without_autobuild) {
        documents_in(@document.public_send(@association.name))
      }
    end

    # Mongoid takes a document it embeds anew as one never saved: one that was saved still is.
    def held_as_they_were_saved(some_embedded_documents)
      never_saved_before = some_embedded_documents.map(&:new_record?)
      yield
      some_embedded_documents
        .zip(never_saved_before)
        .each { |an_embedded_document, never_saved| an_embedded_document.new_record = never_saved }
    end

    # :nocov:
    def documents_in(_what_it_holds)
      raise NotImplementedError
    end

    def in_the_order_held(_the_stored_ones, _the_ones_never_saved)
      raise NotImplementedError
    end

    def hold(_some_embedded_documents)
      raise NotImplementedError
    end
    # :nocov:
  end
  private_constant :EmbeddedDocuments

  # The documents a document embeds in a list, through an embeds_many. The stored ones keep the place they are stored
  # in, whatever the order of the list; the ones never saved go after them.
  class EmbeddedDocumentsInAList < EmbeddedDocuments
    private

    def documents_in(what_it_holds)
      what_it_holds.send(:_unscoped)
    end

    def in_the_order_held(the_stored_ones, the_ones_never_saved)
      the_stored_ones + the_ones_never_saved
    end

    # A query may remove one or add one before others: the one read from the stored one.
    def the_same_document?(a_saved_instance, a_stored_embedded_document)
      @identity_map.read_from?(a_saved_instance, a_stored_embedded_document.attributes)
    end

    # As Mongoid builds the list: each one in its place, all of them in the document, and the list sorted.
    def hold(some_embedded_documents)
      proxy = @document.ivar(@association.name)
      held_as_they_were_saved(some_embedded_documents) {
        some_embedded_documents.each_with_index { |an_embedded_document, a_place|
          proxy.send(:integrate, an_embedded_document)
          an_embedded_document._index = a_place
        }
      }
      proxy.send(:_unscoped).replace(some_embedded_documents)
      proxy._target.replace(some_embedded_documents)
      proxy.send(:update_attributes_hash)
      proxy._target.replace(proxy.send(:scope, some_embedded_documents))
      @document._reset_memoized_descendants!
    end
  end
  private_constant :EmbeddedDocumentsInAList

  # The document a document embeds alone, through an embeds_one, if there is one. One never saved stays in place of
  # the stored one.
  class EmbeddedDocumentAlone < EmbeddedDocuments
    private

    def documents_in(what_it_holds)
      AtMostOneDocument
        .new(what_it_holds)
        .documents
    end

    def in_the_order_held(the_stored_ones, the_ones_never_saved)
      the_ones_never_saved + the_stored_ones
    end

    # There is a single place for it: the one without an identity of its own is the one in it.
    def the_same_document?(a_saved_instance, a_stored_embedded_document)
      a_saved_instance.of_the_identity_in?(a_stored_embedded_document.attributes)
    end

    # The first one is the one held. Assigning it to a stored document saves it, unless Mongoid is building. Mongoid
    # takes no document as none.
    def hold(some_embedded_documents)
      held_as_they_were_saved(some_embedded_documents) {
        @document.send(:_building) {
          @document.public_send("#{@association.name}=", some_embedded_documents.first)
        }
      }
    end
  end
  private_constant :EmbeddedDocumentAlone

  # The document that embeds a document, which is read again with it.
  class DocumentThatEmbedsItInMemory < AssociationInMemory
    def release
    end

    def read_again_with(_a_read_again)
    end
  end
  private_constant :DocumentThatEmbedsItInMemory

  # What a document holds in memory through its associations to other documents. It lives apart from the document, so
  # a model that answers a message with the same name does not change the identity map.
  class AssociationsInMemory
    # A kind without an entry raises a KeyError instead of being left as it is.
    WHAT_EACH_KIND_OF_ASSOCIATION_HOLDS_IN_MEMORY = {
      Mongoid::Association::Referenced::HasMany => ChildrenInAList,
      Mongoid::Association::Referenced::HasAndBelongsToMany => DocumentsReferencedByIdsInAList,
      Mongoid::Association::Referenced::HasOne => ReferencedDocumentAlone,
      Mongoid::Association::Referenced::BelongsTo => ReferencedDocumentAlone,
      Mongoid::Association::Embedded::EmbedsMany => EmbeddedDocumentsInAList,
      Mongoid::Association::Embedded::EmbedsOne => EmbeddedDocumentAlone,
      Mongoid::Association::Embedded::EmbeddedIn => DocumentThatEmbedsItInMemory,
    }.freeze

    class << self
      # Mongoid holds false for an association never touched.
      def touched?(a_document, an_association)
        a_document.ivar(an_association.name) != false
      end
    end

    def initialize(a_document, an_identity_map)
      @document = a_document
      @identity_map = an_identity_map
    end

    # Associations to other collections keep the session they were read in, also in its embedded documents.
    def release_the_ones_to_other_collections
      [@document, *@document._descendants].each { |a_document|
        a_document
          .class
          .relations
          .each_value { |an_association|
            self
              .class
              .new(a_document, @identity_map)
              .release(an_association)
          }
      }
    end

    # Whether or not the belongs_to of the child names them as its inverse: the next read finds the child where it is.
    def release_the_children
      associations_to_children.each { |an_association| release(an_association) }
    end

    # A query on a class may create a document of any class of its hierarchy.
    # A has_and_belongs_to_many may have no inverse: the document finds the deleted one among its own ids.
    def release_the_ones_holding(a_deleted_document)
      associations_of_the_kind(Mongoid::Association::Referenced::HasAndBelongsToMany)
        .select { |an_association|
          a_deleted_document.is_a?(an_association.klass)
        }
        .select { |an_association|
          @document
            .public_send(an_association.foreign_key)
            .include?(
              a_deleted_document._id,
            )
        }
        .each { |an_association| release(an_association) }
    end

    def release_the_has_and_belongs_to_many
      associations_of_the_kind(Mongoid::Association::Referenced::HasAndBelongsToMany)
        .each { |an_association| release(an_association) }
    end

    # An association never touched holds nothing in memory: the next read builds it from what the document holds.
    def read_again_with(a_read_again)
      touched_associations.each { |an_association|
        in_memory(an_association).read_again_with(a_read_again)
      }
    end

    # Deleting an embedded document takes it out of the document; a delete undone puts it back.
    def hold_again(an_embedded_document)
      in_memory(an_embedded_document._association).hold_again(an_embedded_document)
    end

    # An association never touched holds nothing: there is nothing to release.
    def release(an_association)
      return unless self.class.touched?(@document, an_association)

      in_memory(an_association).release
    end

    private

    def in_memory(an_association)
      WHAT_EACH_KIND_OF_ASSOCIATION_HOLDS_IN_MEMORY
        .fetch(an_association.class)
        .new(@document, an_association, @identity_map)
    end

    def touched_associations
      @document
        .class
        .relations
        .values
        .select { |an_association| self.class.touched?(@document, an_association) }
    end

    def associations_to_children
      associations_of_the_kind(Mongoid::Association::Referenced::HasMany)
        .concat(associations_of_the_kind(Mongoid::Association::Referenced::HasOne))
    end

    def associations_of_the_kind(a_kind)
      @document
        .class
        .relations
        .values
        .grep(a_kind)
    end
  end
  private_constant :AssociationsInMemory

  # Removing a document from a has_and_belongs_to_many takes the base out of the key of the removed one, in memory:
  # the documents the removed one read through its has_and_belongs_to_many are released too.
  module HasAndBelongsToManyThatReleasesTheRemoved
    def delete(a_document)
      super.tap {
        AssociationsInMemory
          .new(a_document, IdentityMap.current)
          .release_the_has_and_belongs_to_many
      }
    end
    alias delete_one delete
  end
  Mongoid::Association::Referenced::HasAndBelongsToMany::Proxy.prepend(
    HasAndBelongsToManyThatReleasesTheRemoved,
  )
end
