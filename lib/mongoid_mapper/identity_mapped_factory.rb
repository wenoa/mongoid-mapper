module MongoidMapper
  # Every instance Mongoid builds from the database goes through here.
  module IdentityMappedFactory
    def execute_from_db(a_class, some_attributes = nil, *, **)
      id = some_attributes["_id"]
      # An embedded document lives inside its root, and a document without an identity cannot have a single instance.
      return super if a_class.embedded? || id.nil?

      IdentityMap.current.instance_for(a_class, id) { super }
    end
  end

  Mongoid::Factory.singleton_class.prepend(IdentityMappedFactory)
end
