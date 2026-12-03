module IdentityMapSpec
  class Customer
    include Mongoid::Document

    store_in collection: "customers"

    field :name
    field :phone
    field :code
    index({ code: 1 }, { unique: true })
    validates :name, presence: true
    has_many :orders, class_name: "IdentityMapSpec::Order", inverse_of: :customer
    embeds_many :addresses, class_name: "IdentityMapSpec::Address", inverse_of: :customer
  end

  class Order
    include Mongoid::Document

    store_in collection: "orders"

    field :total
    belongs_to :customer, class_name: "IdentityMapSpec::Customer", inverse_of: :orders
  end

  class Address
    include Mongoid::Document

    embedded_in :customer, class_name: "IdentityMapSpec::Customer", inverse_of: :addresses

    field :street
    validates :street, presence: true
    belongs_to :city, class_name: "IdentityMapSpec::City", optional: true
  end

  class City
    include Mongoid::Document

    store_in collection: "cities"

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
  let(:order_class) { IdentityMapSpec::Order }
  let(:city_class) { IdentityMapSpec::City }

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

        it("inside a transaction leaves it as stored") {
          expect { Mongoid.transaction { customer.save } }.to raise_error(Mongo::Error::DuplicateKey)
          expect(customer.code).to eq("B")
        }

        it("after another transaction was committed leaves it as stored") {
          Mongoid.transaction { customer_class.create!(name: "Lía") }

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

  describe("deleting a document") {
    context("that has a parent") {
      let(:customer) { customer_class.create!(name: "Ana") }
      let!(:order) { order_class.create!(total: 10, customer:) }

      context("after the parent read its children") {
        it("leaves it out of the parent's children") {
          MongoidMapper.with_identity_map {
            parent = read(customer)
            parent.orders.to_a
            read(order).delete

            expect(parent.orders.to_a).to eq([])
          }
        }
      }

      context("without reading the parent in the map") {
        it("removes it from the database") {
          MongoidMapper.with_identity_map { read(order).delete }

          expect(order_class.count).to eq(0)
        }
      }
    }

    it("embedded, referencing a document read in the map with no relation back to it, removes it from its root") {
      city = city_class.create!(name: "Rosario")
      stored = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre", city: }])

      MongoidMapper.with_identity_map {
        read(city)
        read(stored).addresses.first.delete
      }

      expect(read(stored).addresses).to eq([])
    }
  }

  describe("deleting by query") {
    let!(:stored) { customer_class.create!(name: "Ana") }

    it("marks as deleted the instances it matches") {
      MongoidMapper.with_identity_map {
        customer = read(stored)
        customer_class.where(name: "Ana").delete_all

        expect(customer).to be_destroyed
      }
    }

    it("leaves alone the instances it does not match") {
      other = customer_class.create!(name: "Eva")

      MongoidMapper.with_identity_map {
        customer_class.all.to_a
        customer_class.where(name: "Ana").delete_all

        expect(read(other)).not_to be_destroyed
      }
    }

    it("leaves the deleted documents out of the children their parents already read") {
      order_class.create!(total: 10, customer: stored)

      MongoidMapper.with_identity_map {
        customer = read(stored)
        customer.orders.to_a
        order_class.where(customer_id: customer._id).delete

        expect(customer.orders.to_a).to eq([])
      }
    }

    it("deletes the documents never read too") {
      customer_class.create!(name: "Eva")

      MongoidMapper.with_identity_map {
        read(stored)
        customer_class.delete_all
      }

      expect(customer_class.count).to eq(0)
    }
  }

  describe("updating by query") {
    around { |an_example| MongoidMapper.with_identity_map { an_example.run } }

    it("updates the instance in the map") {
      customer = customer_class.create!(name: "Ana")

      customer_class.where(_id: customer._id).find_one_and_update("$set" => { name: "Eva" })

      expect(customer.name).to eq("Eva")
    }

    it("that creates the document with upsert does not fail") {
      expect {
        customer_class.where(name: "Eva").find_one_and_update({ "$set" => { phone: "555" } }, upsert: true)
      }.not_to raise_error
    }
  }

  describe("a transaction") {
    around { |an_example| MongoidMapper.with_identity_map { an_example.run } }

    let!(:customer) { customer_class.create!(name: "Ana") }

    it("retried after a transient error starts again from what is stored") {
      names_at_the_start_of_each_attempt = []

      Mongoid.transaction {
        names_at_the_start_of_each_attempt << customer.name
        customer.update!(name: "Eva")
        next if names_at_the_start_of_each_attempt.size > 1

        raise(Mongo::Error
          .new("write conflict")
          .tap { |an_error| an_error.add_label("TransientTransactionError") })
      }

      expect(names_at_the_start_of_each_attempt).to eq(["Ana", "Ana"])
    }

    it("that was committed leaves as deleted the documents it deleted") {
      Mongoid.transaction { customer.delete }

      expect(customer).to be_destroyed
    }

    context("rolled back") {
      it("restores the documents it wrote") {
        Mongoid.transaction {
          customer.update!(name: "Eva")
          raise Mongoid::Errors::Rollback
        }

        expect(customer.name).to eq("Ana")
      }

      it("restores the embedded documents it wrote") {
        address = customer.addresses.create!(street: "Mitre")

        Mongoid.transaction {
          address.update!(street: "Sarmiento")
          raise Mongoid::Errors::Rollback
        }

        expect(address.street).to eq("Mitre")
      }

      it("leaves the documents it created as new") {
        new_customer = customer_class.new(name: "Eva")

        Mongoid.transaction {
          new_customer.save!
          raise Mongoid::Errors::Rollback
        }

        expect(new_customer).to be_new_record
      }

      it("restores the documents it deleted") {
        Mongoid.transaction {
          customer.delete
          raise Mongoid::Errors::Rollback
        }

        expect(customer).not_to be_destroyed
      }

      it("restores the documents its queries deleted") {
        Mongoid.transaction {
          customer_class.delete_all
          raise Mongoid::Errors::Rollback
        }

        expect(customer).not_to be_destroyed
      }
    }

    context("that read related documents from other collections") {
      context("once it ends") {
        it("lets later reads find what was stored after it") {
          Mongoid.transaction { customer.orders.to_a }
          order_class.collection.insert_one(total: 10, customer_id: customer._id)

          expect(customer.orders.map(&:total)).to eq([10])
        }

        it("lets later reads from its embedded documents find what was stored after it") {
          city_id = BSON::ObjectId.new
          address = customer.addresses.create!(street: "Mitre", city_id:)

          Mongoid.transaction { address.city }
          city_class.collection.insert_one(_id: city_id, name: "Rosario")

          expect(address.city).to eq(city_class.find(city_id))
        }

        it("keeps the instances of the embedded documents already read") {
          address = customer.addresses.create!(street: "Mitre")

          Mongoid.transaction { customer.orders.to_a }

          expect(customer.addresses.first).to be(address)
        }
      }

      context("once it fails") {
        it("lets later reads find what was stored after it") {
          expect {
            Mongoid.transaction {
              customer.orders.to_a
              raise "failed request"
            }
          }.to raise_error("failed request")
          order_class.collection.insert_one(total: 10, customer_id: customer._id)

          expect(customer.orders.map(&:total)).to eq([10])
        }
      }
    }
  }

  describe("without a map") {
    let!(:customer) { customer_class.create!(name: "Ana") }

    it("each read returns a different instance") {
      expect(read(customer)).not_to be(read(customer))
    }

    it("a delete by query removes the documents") {
      customer_class.delete_all

      expect(customer_class.count).to eq(0)
    }

    it("deleting a document removes it from the database") {
      customer.delete

      expect(customer_class.count).to eq(0)
    }

    it("a transaction stores what it writes") {
      Mongoid.transaction { customer.update!(name: "Eva") }

      expect(read(customer).name).to eq("Eva")
    }
  }
}
