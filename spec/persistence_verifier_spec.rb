require_relative "../lib/mongoid_mapper/persistence_verifier"

module PersistenceVerifierSpec
  class Customer
    include Mongoid::Document

    store_in collection: "customers"

    field :name
    field :since, type: Time
    validates :name, presence: true
    embeds_many :addresses, class_name: "PersistenceVerifierSpec::Address", inverse_of: :customer
  end

  class Address
    include Mongoid::Document

    embedded_in :customer, class_name: "PersistenceVerifierSpec::Customer", inverse_of: :addresses

    field :street
  end
end

RSpec.describe(MongoidMapper, "differences_with_what_is_stored") {
  let(:customer_class) { PersistenceVerifierSpec::Customer }

  it("finds no differences in a time the database stores without its microseconds") {
    MongoidMapper.with_identity_map { |identity_map|
      customer_class.create!(name: "Ana", since: Time.at(1_700_000_000, 123_456, :usec))

      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([])
    }
  }

  it("finds an unsaved change") {
    MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana")
      customer.name = "Eva"

      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([
        "PersistenceVerifierSpec::Customer #{customer._id}: in memory differs from what is stored in name",
      ])
    }
  }

  it("finds a change written to the database behind the instance") {
    MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana")
      customer_class.collection.update_one({ _id: customer._id }, { "$set" => { name: "Eva" } })

      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([
        "PersistenceVerifierSpec::Customer #{customer._id}: in memory differs from what is stored in name",
      ])
    }
  }

  it("finds a field written to the database that the instance does not have") {
    MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana")
      customer_class.collection.update_one({ _id: customer._id }, { "$set" => { since: Time.at(1_700_000_000) } })

      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([
        "PersistenceVerifierSpec::Customer #{customer._id}: in memory differs from what is stored in since",
      ])
    }
  }

  it("finds an unsaved value of a field the stored document does not have") {
    MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana")
      customer.since = Time.at(1_700_000_000)

      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([
        "PersistenceVerifierSpec::Customer #{customer._id}: in memory differs from what is stored in since",
      ])
    }
  }

  it("finds an instance whose document is not in the database") {
    MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana")
      customer_class.collection.delete_one(_id: customer._id)

      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([
        "PersistenceVerifierSpec::Customer #{customer._id}: is not in the database",
      ])
    }
  }

  it("finds no differences for a deleted instance") {
    MongoidMapper.with_identity_map { |identity_map|
      customer_class.create!(name: "Ana").delete

      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([])
    }
  }

  it("finds no differences for a document created in a transaction that was rolled back") {
    MongoidMapper.with_identity_map { |identity_map|
      Mongoid.transaction {
        customer_class.create!(name: "Ana")
        raise Mongoid::Errors::Rollback
      }

      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([])
    }
  }

  it("finds no differences for embedded documents saved on their own") {
    MongoidMapper.with_identity_map { |identity_map|
      customer_class.create!(name: "Ana").addresses.create!(street: "Mitre")

      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([])
    }
  }

  it("finds no differences for a document read with its embedded documents") {
    stored = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])

    MongoidMapper.with_identity_map { |identity_map|
      customer_class.find(stored._id)

      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([])
    }
  }

  it("finds no differences for a document whose embedded documents were all deleted") {
    MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
      customer.addresses.first.delete

      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([])
    }
  }
}
