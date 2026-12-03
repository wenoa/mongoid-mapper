module MongoidMapper
  # Every write a document makes of itself is reported to the current identity map. Every save goes through `save`,
  # except `create!`, which inserts directly.
  module IdentityMappedDocument
    def save(...)
      IdentityMap.current.saving(self) { super }
    end

    def insert(...)
      IdentityMap.current.saving(self) { super }
    end

    def delete(...)
      IdentityMap.current.deleting(self) { super }
    end

    def restore_to_what_is_stored
      self.destroyed = false
      reload
    rescue Mongoid::Errors::DocumentNotFound
      # Created by a write that was undone: it was never stored.
      IdentityMap.current.forget(self)
      self.new_record = true
    end

    # A delete by query does not go through the instances it reaches.
    def deleted_by_a_query
      self.destroyed = true
    end

    # Associations to other collections keep the session they were read in.
    def release_associations_to_other_collections
      [self, *_descendants].each(&:release_its_associations_to_other_collections)
    end

    # The parents already read keep the children they read, this document among them.
    def release_from_the_parents_in(an_identity_map)
      self.class.relations.each_value { |an_association|
        next unless an_association.is_a?(Mongoid::Association::Referenced::BelongsTo)

        an_identity_map
          .instances_already_read(an_association.klass, [attributes[an_association.foreign_key]])
          .each { |a_parent| a_parent.release_the_children_read_through(an_association) }
      }
    end

    def release_its_associations_to_other_collections
      self.class.relations.each_value { |an_association|
        remove_ivar(an_association.name) unless an_association.embedded?
      }
    end

    def release_the_children_read_through(an_association)
      remove_ivar(an_association.inverse)
    end
  end

  Mongoid::Document.prepend(IdentityMappedDocument)
end
