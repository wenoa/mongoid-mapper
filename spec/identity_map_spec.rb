module IdentityMapSpec
  class Customer
    include Mongoid::Document

    store_in collection: "customers"

    field :name
  end

  class Delivery
    include Mongoid::Document

    store_in collection: "deliveries"

    embeds_one :package, class_name: "IdentityMapSpec::Package"
  end

  # Embedded without knowing where, and without an identity of its own.
  class Package
    include Mongoid::Document

    field :_id, overwrite: true
    field :weight
  end

  class Animal
    include Mongoid::Document

    store_in collection: "animals"

    field :name
  end

  class Dog < Animal
  end
end

RSpec.describe(MongoidMapper, "with_identity_map") {
  let(:customer_class) { IdentityMapSpec::Customer }

  def read(a_document)
    a_document.class.find(a_document._id)
  end

  describe("reading") {
    context("a document stored before opening the map") {
      let!(:stored) { customer_class.create!(name: "Ana") }

      it("returns the same instance every time") {
        MongoidMapper.with_identity_map {
          expect(read(stored)).to be(read(stored))
        }
      }

      it("returns the instance read earlier in the map to a block that finds the map open") {
        MongoidMapper.with_identity_map {
          customer = read(stored)

          customer_read_in_the_inner_block = MongoidMapper.with_identity_map { read(stored) }

          expect(customer_read_in_the_inner_block).to be(customer)
        }
      }

      it("from another thread returns a different instance than the one read in this thread") {
        MongoidMapper.with_identity_map {
          customer = read(stored)

          expect(Thread.new { read(stored) }.value).not_to be(customer)
        }
      }

      it("after closing the map returns a different instance than the one read in it") {
        customer = MongoidMapper.with_identity_map { read(stored) }

        expect(read(stored)).not_to be(customer)
      }

      it("after an error closes the map returns a different instance on each read") {
        expect {
          MongoidMapper.with_identity_map {
            read(stored)
            raise "failed request"
          }
        }.to raise_error("failed request")

        expect(read(stored)).not_to be(read(stored))
      }
    }

    it("a document of a subclass through its base class returns the instance read through the subclass") {
      dog = IdentityMapSpec::Dog.create!(name: "Rex")

      MongoidMapper.with_identity_map {
        expect(IdentityMapSpec::Animal.find(dog._id)).to be(IdentityMapSpec::Dog.find(dog._id))
      }
    }

    it("documents that embed documents without an identity of their own returns each one with its own") {
      first_delivery = IdentityMapSpec::Delivery.create!(package: { weight: 1 })
      second_delivery = IdentityMapSpec::Delivery.create!(package: { weight: 2 })

      MongoidMapper.with_identity_map {
        weights = [first_delivery, second_delivery].map { |a_delivery| read(a_delivery).package.weight }

        expect(weights).to eq([1, 2])
      }
    }
  }

  describe("without a map") {
    let!(:customer) { customer_class.create!(name: "Ana") }

    it("each read returns a different instance") {
      expect(read(customer)).not_to be(read(customer))
    }
  }
}
