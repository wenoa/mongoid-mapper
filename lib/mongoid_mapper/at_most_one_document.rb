module MongoidMapper
  # The document Mongoid answers, through an association or a query, if there is one. Mongoid may answer it behind a
  # proxy, which is not the instance itself.
  class AtMostOneDocument
    def initialize(a_document_or_its_proxy)
      @document_or_its_proxy = a_document_or_its_proxy
    end

    def documents
      [the_document].compact
    end

    private

    def the_document
      return @document_or_its_proxy._target if a_proxy?

      @document_or_its_proxy
    end

    # A proxy passes is_a? on to the document behind it: the question goes to the proxy itself.
    def a_proxy?
      Kernel
        .instance_method(:is_a?)
        .bind_call(@document_or_its_proxy, Mongoid::Association::Proxy)
    end
  end
  private_constant :AtMostOneDocument
end
