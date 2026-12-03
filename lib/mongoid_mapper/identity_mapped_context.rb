module MongoidMapper
  # Writes made through a query do not go through the instances: the current identity map is told about them.
  module IdentityMappedContext
    def delete
      IdentityMap.current.deleting_the_documents_reached_by(self) { super }
    end
    alias delete_all delete
  end

  Mongoid::Contextual::Mongo.prepend(IdentityMappedContext)
end
