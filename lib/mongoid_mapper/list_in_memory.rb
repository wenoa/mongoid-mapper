module MongoidMapper
  # What a has_many or a has_and_belongs_to_many holds in memory: the list Mongoid keeps, or the documents the code
  # set as the association, which Mongoid takes as they are.
  class ListInMemory
    class << self
      # The list Mongoid keeps answers is_a?(Array) as its documents do: only the class tells them apart.
      def of(what_it_holds)
        case what_it_holds
        when Array then ListSetByTheCode.new(what_it_holds)
        else ListKeptByMongoid.new(what_it_holds)
        end
      end
    end

    def initialize(what_it_holds)
      @what_it_holds = what_it_holds
    end

    # :nocov:
    def loaded?
      raise NotImplementedError
    end

    def documents
      raise NotImplementedError
    end
    # :nocov:
  end
  private_constant :ListInMemory

  # Mongoid adds a document created for the list without reading the rest.
  class ListKeptByMongoid < ListInMemory
    def loaded?
      @what_it_holds._loaded?
    end

    def documents
      @what_it_holds.in_memory
    end
  end
  private_constant :ListKeptByMongoid

  # The code read them all.
  class ListSetByTheCode < ListInMemory
    def loaded?
      true
    end

    def documents
      @what_it_holds
    end
  end
  private_constant :ListSetByTheCode
end
