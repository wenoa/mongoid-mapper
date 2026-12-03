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

    def restore_to_what_is_stored
      reload
    rescue Mongoid::Errors::DocumentNotFound
      # A new document was never stored: it keeps what it has.
    end
  end

  Mongoid::Document.prepend(IdentityMappedDocument)
end
