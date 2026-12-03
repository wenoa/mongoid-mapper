module MongoidMapper
  # Every instance Mongoid builds from the database goes through here.
  module IdentityMappedFactory
    def execute_from_db(a_class, some_attributes = nil, *, **)
      id = some_attributes["_id"]
      # A document without an identity cannot have a single instance.
      return super if id.nil?

      IdentityMap.current.instance_for(a_class, id) { super }
    end
  end

  Mongoid::Factory.singleton_class.prepend(IdentityMappedFactory)
end
