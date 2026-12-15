module MongoidMapper
  # Every write a document makes of itself is reported to the current identity map. Every save goes through `save`,
  # except `create!`, which inserts directly.
  module IdentityMappedDocument
    def save(...)
      IdentityMap
        .current
        .saving(self) { super }
    end

    def insert(...)
      IdentityMap
        .current
        .saving(self) { super }
    end

    def upsert(...)
      IdentityMap
        .current
        .rejecting(Unsupported.upsert) { super }
    end

    def delete(...)
      IdentityMap
        .current
        .deleting(self) { super }
    end

    def becomes(...)
      IdentityMap
        .current
        .rejecting(Unsupported.becomes) { super }
    end

    # The stored fields it was read from: the same identity, or the same fields, for one without an identity of its
    # own.
    def read_from?(some_stored_fields)
      read_with_from?(fields_as_read, some_stored_fields)
    end

    # Read with some fields, as they were before a write that can still be undone.
    def read_with_from?(some_fields_as_read, some_stored_fields)
      return of_the_identity_in?(some_stored_fields) if some_stored_fields.key?("_id")

      own_fields_as_read(some_fields_as_read) == own_fields_as_read(some_stored_fields)
    end

    # As it is read now, without the changes the code has not saved.
    def as_read
      EmbeddedDocumentAsRead.new(self, fields_as_read)
    end

    # Mongoid writes the class of a document stored without it, and an instance held apart names the class another
    # process stored: only a change of the code to another class writes the class.
    def changes_its_class?
      changed.include?(self.class.discriminator_key) && !of_the_class_it_names?
    end

    # A document stored without the field of its class is of the class that reads it.
    def of_the_class_it_names?
      self.class.discriminator_value == attributes.fetch(self.class.discriminator_key) { self.class.discriminator_value }
    end

    def of_the_identity_in?(some_stored_fields)
      identity_in(some_stored_fields) == identity_in(attributes)
    end

    def restore_to_what_is_stored
      self.destroyed = false
      IdentityMap
        .current
        .read_again_as_stored(self) { read_again_dropping_the_changes }
      held_again_by_the_document_that_embeds_it if embedded?
    rescue Mongoid::Errors::DocumentNotFound
      # Created by a write that was undone: it was never stored.
      IdentityMap
        .current
        .forget(self)
      self.new_record = true
    end

    # A delete by query does not go through the instances it reaches.
    def deleted_by_a_query
      self.destroyed = true
    end

    private

    def fields_as_read
      attributes.merge(changed_attributes)
    end

    # A document without an identity of its own lacks the field.
    def identity_in(some_fields)
      some_fields.slice("_id")
    end

    # Without the values the read gave by default and without the documents it embeds, which are compared apart.
    def own_fields_as_read(some_fields)
      some_fields
        .then { |the_fields| without_the_defaults_given(the_fields) }
        .except(*self.class.embedded_relations.values.map(&:store_as))
        .compact
    end

    def read_again_dropping_the_changes
      thaw if frozen?
      InstanceReadAgain
        .dropping_the_unsaved_changes_of(self, IdentityMap.current)
        .read_again
    end

    def held_again_by_the_document_that_embeds_it
      AssociationsInMemory
        .new(_parent, IdentityMap.current)
        .hold_again(self)
    end

    # Mongoid freezes the fields of a document it deletes. It replaces them only by releasing what the associations of
    # the document hold, so they hold it again.
    def thaw
      held = relations.keys.to_h { |a_name| [a_name, ivar(a_name)] }
      reset_object!(attributes.dup)
      held.each { |a_name, what_it_holds| set_relation(a_name, what_it_holds) }
    end
  end

  Mongoid::Document.prepend(IdentityMappedDocument)

  # The values the defaults of its fields gave a document beyond the ones stored: a default may give another value
  # each time, so what is stored is taken with the values this document got.
  module DefaultsGiven
    # A document starts without values given by its defaults, whether the code builds it or a read does.
    def prepare_to_process_attributes
      @defaults_given = {}
      super
    end

    def _handle_callbacks_after_instantiation(...)
      @defaults_given = {}
      super
    end

    # The fields a document lacks get their default values: on a read, the ones the stored document lacked.
    def apply_defaults
      fields_before = attributes.keys
      super
      given_by_default_beyond(fields_before)
    end

    def given_by_default_beyond(some_stored_fields)
      @defaults_given = @defaults_given.merge(attributes.except(*some_stored_fields))
    end

    # A stored document that lacks a field has the value its default gave this one.
    def give_its_defaults_to(some_stored_fields)
      some_stored_fields.merge!(@defaults_given.except(*some_stored_fields.keys).deep_dup)
    end

    # Read again, a default the stored document got stays as the value given.
    def gave_its_defaults_to(a_document)
      a_document.keeps_the_defaults(@defaults_given)
    end

    def keeps_the_defaults(some_values_given_by_default)
      @defaults_given = @defaults_given.merge(some_values_given_by_default)
    end

    # Without the values its defaults gave it.
    def without_the_defaults_given(some_fields)
      some_fields.except(*@defaults_given.keys)
    end
  end

  Mongoid::Document.prepend(DefaultsGiven)

  # The atomic operations of a document, such as set or inc, are reported to the current identity map.
  module IdentityMappedAtomicOperations
    # They reach the database as Mongoid prepared them, with the path of an embedded document in its root.
    def persist_atomic_operations(some_operations)
      IdentityMap
        .current
        .applying(Update.as_sent(some_operations, [atomic_attribute_name(self.class.discriminator_key)])) { super }
    end

    def atomically(...)
      IdentityMap
        .current
        .rejecting(Unsupported.atomically) { super }
    end

    # Touch writes the time in the document, and in the ones it touches, without saving them. It writes only when it
    # finds a field to write the time in.
    def _gather_touch_updates(...)
      some_touches = super
      return some_touches if some_touches.blank?

      IdentityMap
        .current
        .rejecting(Unsupported.touch) { some_touches }
    end

    private

    # Every atomic operation writes through it.
    def prepare_atomic_operation(...)
      IdentityMap
        .current
        .writing_atomically(self) { super }
    end
  end

  Mongoid::Document.prepend(IdentityMappedAtomicOperations)

  # A list of embedded documents writes its document directly to the collection when the code assigns it, clears it,
  # adds several documents at once or removes them: the current identity map sees an atomic write of that document.
  module ListOfEmbeddedDocumentsThatReportsItsWrites
    def batch_insert(...)
      writing_the_document_that_embeds_them { super }
    end

    def batch_clear(...)
      writing_the_document_that_embeds_them { super }
    end

    def batch_remove(...)
      writing_the_document_that_embeds_them { super }
    end

    def batch_replace(...)
      writing_the_document_that_embeds_them { super }
    end

    private

    def writing_the_document_that_embeds_them(&)
      IdentityMap
        .current
        .writing_atomically(_base, &)
    end
  end
  Mongoid::Association::Embedded::EmbedsMany::Proxy.prepend(
    ListOfEmbeddedDocumentsThatReportsItsWrites,
  )

  # Several new children added at once to a has_many are inserted together, without going through insert.
  module HasManyThatReportsItsInserts
    private

    def persist_delayed(some_documents, _some_inserts)
      super.tap {
        IdentityMap
          .current
          .inserted_together(some_documents)
      }
    end
  end
  Mongoid::Association::Referenced::HasMany::Proxy.prepend(
    HasManyThatReportsItsInserts,
  )
end
