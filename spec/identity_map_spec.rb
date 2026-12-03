module IdentityMapSpec
  class Customer
    include Mongoid::Document

    store_in collection: "customers"

    field :name
    field :phone
    field :code
    index({ code: 1 }, { unique: true })
    validates :name, presence: true
    embeds_many :addresses, class_name: "IdentityMapSpec::Address", inverse_of: :customer
  end

  class Address
    include Mongoid::Document

    embedded_in :customer, class_name: "IdentityMapSpec::Customer", inverse_of: :addresses

    field :street
    validates :street, presence: true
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

    it("a document saved in the map returns the saved instance") {
      MongoidMapper.with_identity_map {
        customer = customer_class.new(name: "Ana")
        customer.save

        expect(read(customer)).to be(customer)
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

  describe("a failed save") {
    context("of a stored document") {
      context("rejected by its validations") {
        let!(:stored) { customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }]) }
        let(:customer) { read(stored) }

        it("leaves it as stored") {
          MongoidMapper.with_identity_map {
            customer.name = ""

            expect { customer.save! }.to raise_error(Mongoid::Errors::Validations)
            expect(customer.name).to eq("Ana")
          }
        }

        it("without raising leaves it as stored") {
          MongoidMapper.with_identity_map {
            customer.name = ""
            customer.save

            expect(customer.name).to eq("Ana")
          }
        }

        it("leaves its embedded documents as stored") {
          MongoidMapper.with_identity_map {
            customer.addresses.first.street = "Sarmiento"
            customer.name = ""

            expect { customer.save! }.to raise_error(Mongoid::Errors::Validations)
            expect(customer.addresses.first.street).to eq("Mitre")
          }
        }
      }

      context("rejected by the database") {
        around { |an_example| MongoidMapper.with_identity_map { an_example.run } }

        let!(:customer) { customer_class.create!(name: "Ana", code: "B") }

        before {
          customer_class.create_indexes
          customer_class.create!(name: "Eva", code: "A")
          customer.code = "A"
        }

        it("leaves it as stored") {
          expect { customer.save }.to raise_error(Mongo::Error::DuplicateKey)
          expect(customer.code).to eq("B")
        }
      }
    }

    it("of an embedded document leaves it as stored") {
      MongoidMapper.with_identity_map {
        address = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }]).addresses.first

        expect { address.update!(street: "") }.to raise_error(Mongoid::Errors::Validations)
        expect(address.street).to eq("Mitre")
      }
    }

    it("of a new document keeps the values assigned to it") {
      MongoidMapper.with_identity_map {
        customer = customer_class.new(name: "")
        customer.phone = "555"

        expect { customer.save! }.to raise_error(Mongoid::Errors::Validations)
        expect(customer.phone).to eq("555")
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
