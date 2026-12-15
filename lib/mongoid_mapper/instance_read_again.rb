module MongoidMapper
  # A write by query leaves on the instance the changes it has not saved yet, so that a missing save still shows up.
  # What is stored becomes what they change.
  class UnsavedChangesKept
    def fields_read_again_among(some_fields, a_document)
      some_fields - a_document.changed
    end

    def read_again_the_changes_of(a_document, a_stored_document)
      a_document.changed.each { |a_field|
        a_document.changed_attributes[a_field] = a_stored_document.attributes[a_field]
      }
    end
  end
  private_constant :UnsavedChangesKept

  # A failed write leaves the instance as stored, like a model that validates before changing.
  class UnsavedChangesDropped
    def fields_read_again_among(some_fields, _a_document)
      some_fields
    end

    def read_again_the_changes_of(a_document, _a_stored_document)
      a_document.changed_attributes.clear
    end
  end
  private_constant :UnsavedChangesDropped

  # What is stored of a document, written over its instance and over the instances of its embedded documents, at any
  # depth: whoever holds one of them sees what is stored. What was never saved stays as it is.
  class InstanceReadAgain
    class << self
      def keeping_the_unsaved_changes_of(a_document, an_identity_map)
        of(a_document, stored_of(a_document, an_identity_map), UnsavedChangesKept.new, an_identity_map)
      end

      def dropping_the_unsaved_changes_of(a_document, an_identity_map)
        of(a_document, stored_of(a_document, an_identity_map), UnsavedChangesDropped.new, an_identity_map)
      end

      def of(a_document, its_stored_document, the_unsaved_changes, an_identity_map)
        new(a_document, its_stored_document, the_unsaved_changes, an_identity_map)
      end

      private

      # The document as a read builds it, with the value the read gave a field the stored one lacks.
      def stored_of(a_document, an_identity_map)
        stored_attributes = a_document.send(:_reload)
        a_document.send(:check_for_deleted_document!, stored_attributes)
        StoredDocument
          .new(a_document, stored_attributes, an_identity_map)
          .built
      end
    end

    def initialize(a_document, its_stored_document, the_unsaved_changes, an_identity_map)
      @document = a_document
      @stored_document = its_stored_document
      @unsaved_changes = the_unsaved_changes
      @identity_map = an_identity_map
    end

    def read_again
      read_again_the_fields
      AssociationsInMemory
        .new(@document, @identity_map)
        .read_again_with(self)
    end

    # An embedded document is read again with the same treatment of the unsaved changes.
    def of_the_embedded(an_instance, its_stored_document)
      self
        .class
        .of(an_instance, its_stored_document, @unsaved_changes, @identity_map)
        .read_again
    end

    # What the stored document holds through an association, without building a document.
    def stored_through(an_association_name)
      @stored_document.send(:without_autobuild) {
        @stored_document.public_send(an_association_name)
      }
    end

    private

    # A field the stored document lacks is gone. The stored fields are taken first: an embedded document the stored
    # one lacks is read again over itself.
    def read_again_the_fields
      stored_fields = @stored_document.attributes.dup
      @unsaved_changes
        .fields_read_again_among(@document.attributes.keys | stored_fields.keys, @document)
        .each { |a_field|
          @document.attributes.delete(a_field)
          stored_fields
            .slice(a_field)
            .each { |a_stored_field, a_value| @document.attributes[a_stored_field] = a_value }
        }
      @unsaved_changes.read_again_the_changes_of(@document, @stored_document)
      @stored_document.gave_its_defaults_to(@document)
    end
  end
  private_constant :InstanceReadAgain
end
