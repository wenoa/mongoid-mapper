module MongoidMapper
  # With no identity map open, every read builds its own instance and every write goes its own way.
  class NoIdentityMap
    def during(&)
      IdentityMap.current_during(IdentityMap.new, &)
    end

    def instance_for(_a_class, _an_id)
      yield
    end

    def saving(_a_document)
      yield
    end
  end
end
