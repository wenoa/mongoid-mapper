module MongoidMapper
  # While an identity map is open, every database document has a single instance in memory: reading a document
  # that was already read returns that same instance. The persistence layer then behaves like an in-memory model,
  # where an object never has two copies that change through different paths.
  class IdentityMap
    THREAD_KEY = :mongoid_mapper_identity_map
    private_constant :THREAD_KEY

    class << self
      def current
        Thread.current.fetch(THREAD_KEY) { NoIdentityMap.new }
      end

      def current_during(an_identity_map)
        Thread.current[THREAD_KEY] = an_identity_map
        yield an_identity_map
      ensure
        Thread.current[THREAD_KEY] = NoIdentityMap.new
      end
    end

    def initialize
      @instances_by_collection = Hash.new { |instances, a_collection_name| instances[a_collection_name] = {} }
    end

    def during
      yield
    end

    def instance_for(a_class, an_id)
      instances_of_the_class = instances_of(a_class)
      instances_of_the_class.fetch(an_id) { instances_of_the_class[an_id] = yield }
    end

    # A failed save leaves the document as it is stored, like a model that validates before changing. A save fails
    # with an error, or without one when the document keeps the changes it could not write.
    def saving(a_document)
      yield.tap { settle a_document }
    rescue StandardError
      a_document.restore_to_what_is_stored
      raise
    end

    private

    def instances_of(a_class)
      @instances_by_collection[a_class.collection_name]
    end

    def settle(a_document)
      return a_document.restore_to_what_is_stored if a_document.changed?

      register a_document
    end

    def register(a_document)
      root = a_document._root
      instances_of(root.class)[root._id] = root
    end
  end
end
