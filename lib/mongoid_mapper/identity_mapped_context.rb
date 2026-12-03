module MongoidMapper
  # Writes made through a query do not go through the instances: the current identity map is told about them.
  module IdentityMappedContext
    def delete
      IdentityMap.current.deleting_the_documents_reached_by(self) { super }
    end
    alias delete_all delete

    # Mongoid returns the document as it was before the write, or nil when the update creates the document or
    # matches none.
    def find_one_and_update(...)
      super.tap { |a_document| IdentityMap.current.refresh(a_document) unless a_document.nil? }
    end
  end

  Mongoid::Contextual::Mongo.prepend(IdentityMappedContext)
end
