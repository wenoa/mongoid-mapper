require_relative "../lib/mongoid_mapper/persistence_verifier"

module PersistenceVerifierSpec
  class Customer
    include Mongoid::Document

    store_in collection: "customers"

    field :name
    field :phone
    field :since, type: Time
    validates :name, presence: true
    embeds_many :addresses, class_name: "PersistenceVerifierSpec::Address", inverse_of: :customer
    embeds_one :profile, class_name: "PersistenceVerifierSpec::Profile", inverse_of: :customer
    has_many :orders, class_name: "PersistenceVerifierSpec::Order", inverse_of: :customer
    has_one :card, class_name: "PersistenceVerifierSpec::Card", inverse_of: :customer
  end

  class Card
    include Mongoid::Document

    store_in collection: "cards"

    belongs_to :customer, class_name: "PersistenceVerifierSpec::Customer", inverse_of: :card
    belongs_to :issuer, class_name: "PersistenceVerifierSpec::Bank", optional: true
  end

  class Bank
    include Mongoid::Document

    store_in collection: "banks"

    field :name
  end

  class Warehouse
    include Mongoid::Document

    store_in collection: "warehouses"

    has_many :shelves, class_name: "PersistenceVerifierSpec::Shelf", inverse_of: :warehouse
    has_one :dock, class_name: "PersistenceVerifierSpec::Dock", inverse_of: :warehouse
  end

  # Shelves and docks live in the same collection and both keep the warehouse they belong to.
  class Location
    include Mongoid::Document

    store_in collection: "locations"
  end

  class Shelf < Location
    belongs_to :warehouse, class_name: "PersistenceVerifierSpec::Warehouse", inverse_of: :shelves
  end

  class Dock < Location
    belongs_to :warehouse, class_name: "PersistenceVerifierSpec::Warehouse", inverse_of: :dock
  end

  class Order
    include Mongoid::Document

    store_in collection: "orders"

    field :total
    belongs_to :customer, class_name: "PersistenceVerifierSpec::Customer", inverse_of: :orders
  end

  class Address
    include Mongoid::Document

    embedded_in :customer, class_name: "PersistenceVerifierSpec::Customer", inverse_of: :addresses

    field :street
    field :since, type: Time
    belongs_to :city, class_name: "PersistenceVerifierSpec::City", optional: true
  end

  class City
    include Mongoid::Document

    store_in collection: "cities"

    field :name
  end

  class Profile
    include Mongoid::Document

    embedded_in :customer, class_name: "PersistenceVerifierSpec::Customer", inverse_of: :profile

    field :nickname
    field :since, type: Time
    belongs_to :city, class_name: "PersistenceVerifierSpec::City", optional: true
  end

  class Product
    include Mongoid::Document

    store_in collection: "products"

    field :name
    has_and_belongs_to_many :tags, class_name: "PersistenceVerifierSpec::Tag"
  end

  class Tag
    include Mongoid::Document

    store_in collection: "tags"

    field :name
  end

  class Logo
    include Mongoid::Document

    store_in collection: "logos"

    belongs_to :subject, polymorphic: true
  end

  class Blog
    include Mongoid::Document

    store_in collection: "blogs"

    has_many :posts, class_name: "PersistenceVerifierSpec::Post", inverse_of: :blog, order: { rank: :desc }
  end

  class Post
    include Mongoid::Document

    store_in collection: "posts"

    field :rank
    belongs_to :blog, class_name: "PersistenceVerifierSpec::Blog", inverse_of: :posts
  end

  class Forum
    include Mongoid::Document

    store_in collection: "forums"

    has_many :featured_topics,
             class_name: "PersistenceVerifierSpec::Topic",
             inverse_of: :forum,
             scope: -> { where(featured: true) }
    has_one :pinned_message,
            class_name: "PersistenceVerifierSpec::Message",
            inverse_of: :forum,
            scope: -> { where(pinned: true) }
  end

  class Topic
    include Mongoid::Document

    store_in collection: "topics"

    field :featured
    belongs_to :forum, class_name: "PersistenceVerifierSpec::Forum", inverse_of: :featured_topics
  end

  class Message
    include Mongoid::Document

    store_in collection: "messages"

    field :pinned
    belongs_to :forum, class_name: "PersistenceVerifierSpec::Forum", inverse_of: :pinned_message
  end

  # A model of the domain may answer a message with the name of one the comparison uses.
  class Journey
    include Mongoid::Document

    store_in collection: "journeys"

    has_many :stops, class_name: "PersistenceVerifierSpec::Stop", inverse_of: :journey

    def documents_reached = "the places the journey went through"
  end

  class Stop
    include Mongoid::Document

    store_in collection: "stops"

    field :place
    belongs_to :journey, class_name: "PersistenceVerifierSpec::Journey", inverse_of: :stops
  end

  class Item
    include Mongoid::Document

    store_in collection: "items"

    field :labels, type: Array
    field :extra, type: Hash
    field :status, default: "new"
    field :ratio, type: Float
  end

  class Member
    include Mongoid::Document

    store_in collection: "members"

    has_one :badge, class_name: "PersistenceVerifierSpec::Badge", inverse_of: :member, autobuild: true
    has_one :ticket, class_name: "PersistenceVerifierSpec::Ticket", inverse_of: :member, autobuild: true
    has_one :pass, class_name: "PersistenceVerifierSpec::Pass", inverse_of: :member
    embeds_one :preference, class_name: "PersistenceVerifierSpec::Preference", autobuild: true
  end

  class Badge
    include Mongoid::Document

    store_in collection: "badges"

    field :label
    belongs_to :member, class_name: "PersistenceVerifierSpec::Member", inverse_of: :badge
    has_many :stamps, class_name: "PersistenceVerifierSpec::Stamp", inverse_of: :badge
  end

  class Stamp
    include Mongoid::Document

    store_in collection: "stamps"

    belongs_to :badge, class_name: "PersistenceVerifierSpec::Badge", inverse_of: :stamps
  end

  # Each ticket gets its own number when it is built.
  class Ticket
    include Mongoid::Document

    store_in collection: "tickets"

    field :number, default: -> { rand }
    belongs_to :member, class_name: "PersistenceVerifierSpec::Member", inverse_of: :ticket
  end

  class Pass
    include Mongoid::Document

    store_in collection: "passes"

    belongs_to :member, class_name: "PersistenceVerifierSpec::Member", inverse_of: :pass
  end

  class Preference
    include Mongoid::Document

    embedded_in :member, class_name: "PersistenceVerifierSpec::Member"
    belongs_to :kiosk, class_name: "PersistenceVerifierSpec::Kiosk", inverse_of: false, optional: true, autobuild: true
    embeds_one :ribbon, class_name: "PersistenceVerifierSpec::Ribbon", autobuild: true
  end

  class Ribbon
    include Mongoid::Document

    embedded_in :preference, class_name: "PersistenceVerifierSpec::Preference"
  end

  class Kiosk
    include Mongoid::Document

    store_in collection: "kiosks"

    has_one :logo, class_name: "PersistenceVerifierSpec::Logo", as: :subject, autobuild: true
  end

  class Seat
    include Mongoid::Document

    store_in collection: "seats"

    belongs_to :member, class_name: "PersistenceVerifierSpec::Member", optional: true, autobuild: true
  end

  # Stores its embedded documents under names other than the ones of its associations.
  class Subscriber
    include Mongoid::Document

    store_in collection: "subscribers"

    embeds_one :settings, class_name: "PersistenceVerifierSpec::Settings", store_as: "st", autobuild: true
    embeds_many :residences, class_name: "PersistenceVerifierSpec::Residence", store_as: "rs"
  end

  class Settings
    include Mongoid::Document

    embedded_in :subscriber, class_name: "PersistenceVerifierSpec::Subscriber"
  end

  class Residence
    include Mongoid::Document

    embedded_in :subscriber, class_name: "PersistenceVerifierSpec::Subscriber"

    field :street
    field :since, type: Time
    belongs_to :member, class_name: "PersistenceVerifierSpec::Member", inverse_of: false, optional: true, autobuild: true
    embeds_one :doorbell, class_name: "PersistenceVerifierSpec::Doorbell", store_as: "db", autobuild: true
  end

  class Doorbell
    include Mongoid::Document

    embedded_in :residence, class_name: "PersistenceVerifierSpec::Residence"
  end

  # Reading its card or its home builds them when it has none.
  class Patron
    include Mongoid::Document

    store_in collection: "patrons"

    has_one :card, class_name: "PersistenceVerifierSpec::LibraryCard", inverse_of: :patron, autobuild: true
    embeds_one :home, class_name: "PersistenceVerifierSpec::Home", autobuild: true
  end

  class LibraryCard
    include Mongoid::Document

    store_in collection: "library_cards"

    belongs_to :patron, class_name: "PersistenceVerifierSpec::Patron", inverse_of: :card
    embeds_one :photo, class_name: "PersistenceVerifierSpec::Photo", autobuild: true
  end

  class Photo
    include Mongoid::Document

    embedded_in :library_card, class_name: "PersistenceVerifierSpec::LibraryCard"

    field :url
  end

  class Home
    include Mongoid::Document

    embedded_in :patron, class_name: "PersistenceVerifierSpec::Patron"

    embeds_many :floors, class_name: "PersistenceVerifierSpec::Floor"
  end

  class Floor
    include Mongoid::Document

    embedded_in :home, class_name: "PersistenceVerifierSpec::Home"

    field :number
  end

  # Each one gets a code of its own when it is built.
  class Coupon
    include Mongoid::Document

    store_in collection: "coupons"

    field :code, default: -> { SecureRandom.hex(4) }
  end

  class Vehicle
    include Mongoid::Document

    store_in collection: "vehicles"

    field :brand
    field :plate
  end

  class Motorbike < Vehicle
  end

  # When read, it sets the sheets of each of its beds as a list, so that reading them takes one query.
  class Room
    include Mongoid::Document

    store_in collection: "rooms"

    field :name
    has_many :beds, class_name: "PersistenceVerifierSpec::Bed", inverse_of: :room

    def self.reads
      @reads ||= []
    end

    after_find {
      PersistenceVerifierSpec::Room.reads << _id
      beds.each { |a_bed| a_bed.set_relation(:sheets, PersistenceVerifierSpec::Sheet.where(bed_id: a_bed._id).to_a) }
    }
  end

  class Bed
    include Mongoid::Document

    store_in collection: "beds"

    belongs_to :room, class_name: "PersistenceVerifierSpec::Room", inverse_of: :beds
    has_many :sheets, class_name: "PersistenceVerifierSpec::Sheet", inverse_of: :bed
  end

  class Sheet
    include Mongoid::Document

    store_in collection: "sheets"

    field :size
    belongs_to :bed, class_name: "PersistenceVerifierSpec::Bed", inverse_of: :sheets
  end

  # Its token, and the mark of each of its punches, get a value computed on each build.
  class Voucher
    include Mongoid::Document

    store_in collection: "vouchers"

    field :seat
    field :token, default: -> { SecureRandom.hex(4) }
    embeds_many :punches, class_name: "PersistenceVerifierSpec::Punch"
    embeds_many :stubs, class_name: "PersistenceVerifierSpec::Stub"
  end

  class Punch
    include Mongoid::Document

    embedded_in :voucher, class_name: "PersistenceVerifierSpec::Voucher"

    field :mark, default: -> { SecureRandom.hex(4) }
  end

  # Without an identity of its own, and marked with a value computed on each build.
  class Stub
    include Mongoid::Document

    embedded_in :voucher, class_name: "PersistenceVerifierSpec::Voucher"

    field :_id, overwrite: true
    field :row
    field :mark, default: -> { SecureRandom.hex(4) }
  end
end

RSpec.describe(MongoidMapper, "comparison_with_what_is_stored") {
  let(:customer_class) { PersistenceVerifierSpec::Customer }
  let(:order_class) { PersistenceVerifierSpec::Order }
  let(:card_class) { PersistenceVerifierSpec::Card }

  it("shows no document when its time is one the database stores truncated to milliseconds") {
    comparison = MongoidMapper.with_identity_map { |identity_map|
      customer_class.create!(name: "Ana", since: Time.at(1_700_000_000, 123_456, :usec))

      MongoidMapper.comparison_with_what_is_stored(identity_map)
    }

    expect(comparison.in_memory).to eq({})
    expect(comparison.stored).to eq({})
  }

  it("shows a document with an unsaved change as it is in memory and as it is stored") {
    customer, comparison = MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana")
      customer.name = "Eva"

      [customer, MongoidMapper.comparison_with_what_is_stored(identity_map)]
    }

    expect(comparison.in_memory).to eq({
      "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Eva" },
    })
    expect(comparison.stored).to eq({
      "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
    })
  }

  it("shows each document with an unsaved change as it is in memory and as it is stored") {
    ana, eva, comparison = MongoidMapper.with_identity_map { |identity_map|
      ana = customer_class.create!(name: "Ana")
      eva = customer_class.create!(name: "Eva")
      ana.name = "Lía"
      eva.name = "Sol"

      [ana, eva, MongoidMapper.comparison_with_what_is_stored(identity_map)]
    }

    expect(comparison.in_memory).to eq({
      "PersistenceVerifierSpec::Customer #{ana._id}" => { "_id" => ana._id, "name" => "Lía" },
      "PersistenceVerifierSpec::Customer #{eva._id}" => { "_id" => eva._id, "name" => "Sol" },
    })
    expect(comparison.stored).to eq({
      "PersistenceVerifierSpec::Customer #{ana._id}" => { "_id" => ana._id, "name" => "Ana" },
      "PersistenceVerifierSpec::Customer #{eva._id}" => { "_id" => eva._id, "name" => "Eva" },
    })
  }

  it("shows each document with an unsaved change, of any collection, as it is in memory and as it is stored") {
    customer, order, comparison = MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana")
      order = order_class.create!(total: 10, customer:)
      customer.name = "Eva"
      order.total = 20

      [customer, order, MongoidMapper.comparison_with_what_is_stored(identity_map)]
    }

    expect(comparison.in_memory).to eq({
      "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Eva" },
      "PersistenceVerifierSpec::Order #{order._id}" => {
        "_id" => order._id,
        "total" => 20,
        "customer_id" => customer._id,
      },
    })
    expect(comparison.stored).to eq({
      "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
      "PersistenceVerifierSpec::Order #{order._id}" => {
        "_id" => order._id,
        "total" => 10,
        "customer_id" => customer._id,
      },
    })
  }

  it("shows a document with the value it has in memory and with the value written directly to the collection, not through the document") {
    customer, comparison = MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana")
      customer_class.collection.update_one({ _id: customer._id }, { "$set" => { name: "Eva" } })

      [customer, MongoidMapper.comparison_with_what_is_stored(identity_map)]
    }

    expect(comparison.in_memory).to eq({
      "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
    })
    expect(comparison.stored).to eq({
      "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Eva" },
    })
  }

  it("shows a document in memory without a field and as stored with the field written to the database") {
    customer, comparison = MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana")
      customer_class.collection.update_one({ _id: customer._id }, { "$set" => { since: Time.at(1_700_000_000) } })

      [customer, MongoidMapper.comparison_with_what_is_stored(identity_map)]
    }

    expect(comparison.in_memory).to eq({
      "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
    })
    expect(comparison.stored).to eq({
      "PersistenceVerifierSpec::Customer #{customer._id}" => {
        "_id" => customer._id,
        "name" => "Ana",
        "since" => Time.at(1_700_000_000),
      },
    })
  }

  it("shows a document in memory with an unsaved field and as stored without it") {
    customer, comparison = MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana")
      customer.since = Time.at(1_700_000_000)

      [customer, MongoidMapper.comparison_with_what_is_stored(identity_map)]
    }

    expect(comparison.in_memory).to eq({
      "PersistenceVerifierSpec::Customer #{customer._id}" => {
        "_id" => customer._id,
        "name" => "Ana",
        "since" => Time.at(1_700_000_000),
      },
    })
    expect(comparison.stored).to eq({
      "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
    })
  }

  it("shows a document missing from the database only in memory") {
    customer, comparison = MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana")
      customer_class.collection.delete_one(_id: customer._id)

      [customer, MongoidMapper.comparison_with_what_is_stored(identity_map)]
    }

    expect(comparison.in_memory).to eq({
      "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
    })
    expect(comparison.stored).to eq({})
  }

  context("of a parent whose children were read through a has_many") {
    context("when the database now relates its child to another parent") {
      it("shows the child among the parent's children only in memory, and with the other parent as stored") {
        ana, eva, order, comparison = MongoidMapper.with_identity_map { |identity_map|
          ana = customer_class.create!(name: "Ana")
          order = order_class.create!(total: 10, customer: ana)
          ana.orders.to_a
          eva = customer_class.create!(name: "Eva")
          order_class.collection.update_one({ _id: order._id }, { "$set" => { customer_id: eva._id } })

          [ana, eva, order, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{ana._id}" => { "_id" => ana._id, "name" => "Ana", "orders" => [order._id] },
          "PersistenceVerifierSpec::Order #{order._id}" => { "_id" => order._id, "total" => 10, "customer_id" => ana._id },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{ana._id}" => { "_id" => ana._id, "name" => "Ana" },
          "PersistenceVerifierSpec::Order #{order._id}" => { "_id" => order._id, "total" => 10, "customer_id" => eva._id },
        })
      }
    }

    context("when each child still belongs to that parent") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          order_class.create!(total: 10, customer:)
          customer.orders.to_a

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("when another class stored in its children's collection also belongs to the parent") {
      it("shows no document, because the other class's documents are not among the parent's children") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          warehouse = PersistenceVerifierSpec::Warehouse.create!
          PersistenceVerifierSpec::Shelf.create!(warehouse:)
          PersistenceVerifierSpec::Dock.create!(warehouse:)
          warehouse.shelves.to_a

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }
  }

  context("of a parent whose children were only counted through a has_many") {
    context("when the parent has an unsaved change") {
      it("shows only the parent's own fields, with no children, in memory and as stored") {
        customer, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          order_class.create!(total: 10, customer:)
          customer.orders.count
          customer.name = "Eva"

          [customer, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Eva" },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
        })
      }
    }
  }

  context("of a parent whose has_one was read and found no child") {
    context("when the database still holds no child for it") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          customer_class.create!(name: "Ana").card

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("when the database now holds a child for it") {
      it("shows the parent without the child in memory and with it as stored") {
        customer, card_id, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          customer.card
          card_id = card_class.collection.insert_one(customer_id: customer._id).inserted_id

          [customer, card_id, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "card" => [card_id],
          },
        })
      }
    }
  }

  context("of a parent whose child was read through a has_one") {
    context("when the database also holds a second child for it") {
      it("shows the parent with the child read in memory and with both children as stored") {
        customer, card, other_card_id, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          card = card_class.create!(customer:)
          customer.card
          other_card_id = card_class.collection.insert_one(customer_id: customer._id).inserted_id

          [customer, card, other_card_id, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "card" => [card._id],
          },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "card" => [card._id, other_card_id],
          },
        })
      }
    }

    context("that only considers the pinned message") {
      context("when the pinned message still belongs to that parent") {
        it("shows no document, because the unpinned message is not its child") {
          comparison = MongoidMapper.with_identity_map { |identity_map|
            forum = PersistenceVerifierSpec::Forum.create!
            PersistenceVerifierSpec::Message.create!(pinned: true, forum:)
            PersistenceVerifierSpec::Message.create!(pinned: false, forum:)
            forum.pinned_message

            MongoidMapper.comparison_with_what_is_stored(identity_map)
          }

          expect(comparison.in_memory).to eq({})
          expect(comparison.stored).to eq({})
        }
      }
    }

    context("when the child still belongs to that parent") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          card_class.create!(customer:)
          customer.card

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("when the database now relates the child to another parent") {
      it("shows the child as the parent's child only in memory, and with the other parent as stored") {
        ana, eva, card, comparison = MongoidMapper.with_identity_map { |identity_map|
          ana = customer_class.create!(name: "Ana")
          card = card_class.create!(customer: ana)
          ana.card
          eva = customer_class.create!(name: "Eva")
          card_class.collection.update_one({ _id: card._id }, { "$set" => { customer_id: eva._id } })

          [ana, eva, card, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{ana._id}" => { "_id" => ana._id, "name" => "Ana", "card" => [card._id] },
          "PersistenceVerifierSpec::Card #{card._id}" => { "_id" => card._id, "customer_id" => ana._id },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{ana._id}" => { "_id" => ana._id, "name" => "Ana" },
          "PersistenceVerifierSpec::Card #{card._id}" => { "_id" => card._id, "customer_id" => eva._id },
        })
      }
    }
  }

  context("of a document never saved but related to a saved one through an association") {
    context("when it is the parent of a saved child created through a belongs_to") {
      it("shows it only in memory") {
        customer, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.new(name: "Ana")
          order_class.create!(total: 10, customer:)

          [customer, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
        })
        expect(comparison.stored).to eq({})
      }
    }

    context("when it is the parent of two saved children created through a belongs_to") {
      it("shows it once, only in memory") {
        customer, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.new(name: "Ana")
          order_class.create!(total: 10, customer:)
          order_class.create!(total: 20, customer:)

          [customer, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
        })
        expect(comparison.stored).to eq({})
      }
    }

    context("when it is a child built through the has_many of a saved parent whose children were not read") {
      it("shows it only in memory") {
        customer, order, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          order = customer.orders.build(total: 10)

          [customer, order, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Order #{order._id}" => {
            "_id" => order._id,
            "total" => 10,
            "customer_id" => customer._id,
          },
        })
        expect(comparison.stored).to eq({})
      }
    }

    context("when it is built through the has_and_belongs_to_many of a document that is then saved") {
      it("shows it only in memory") {
        tag, comparison = MongoidMapper.with_identity_map { |identity_map|
          product = PersistenceVerifierSpec::Product.new(name: "Mug")
          tag = product.tags.build(name: "Sale")
          product.save!

          [tag, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Tag #{tag._id}" => { "_id" => tag._id, "name" => "Sale" },
        })
        expect(comparison.stored).to eq({})
      }
    }

    context("when it is the parent, through a belongs_to, of a document embedded through an embeds_many in a saved document") {
      it("shows it only in memory") {
        city, comparison = MongoidMapper.with_identity_map { |identity_map|
          city = PersistenceVerifierSpec::City.new(name: "Rosario")
          customer_class.create!(name: "Ana", addresses: [{ street: "Mitre", city: }])

          [city, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::City #{city._id}" => { "_id" => city._id, "name" => "Rosario" },
        })
        expect(comparison.stored).to eq({})
      }
    }

    context("when it is the parent, through a belongs_to, of a document embedded through an embeds_one in a saved document") {
      it("shows it only in memory") {
        city, comparison = MongoidMapper.with_identity_map { |identity_map|
          city = PersistenceVerifierSpec::City.new(name: "Rosario")
          customer_class.create!(name: "Ana", profile: { nickname: "Anita", city: })

          [city, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::City #{city._id}" => { "_id" => city._id, "name" => "Rosario" },
        })
        expect(comparison.stored).to eq({})
      }
    }

    context("when it is a child built through the has_many of a never saved parent whose other child is saved") {
      it("shows it only in memory, together with that parent") {
        customer, other_order, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.new(name: "Ana")
          order_class.create!(total: 10, customer:)
          other_order = customer.orders.build(total: 20)

          [customer, other_order, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
          "PersistenceVerifierSpec::Order #{other_order._id}" => {
            "_id" => other_order._id,
            "total" => 20,
            "customer_id" => customer._id,
          },
        })
        expect(comparison.stored).to eq({})
      }
    }

    context("when it is the parent, through a belongs_to, of a never saved child built through the has_one of a saved document") {
      it("shows it and that child only in memory, and the saved document with that child as its card in memory and without a card as stored") {
        customer, card, bank, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          bank = PersistenceVerifierSpec::Bank.new(name: "Nación")
          card = customer.build_card(issuer: bank)

          [customer, card, bank, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "card" => [card._id],
          },
          "PersistenceVerifierSpec::Card #{card._id}" => {
            "_id" => card._id,
            "customer_id" => customer._id,
            "issuer_id" => bank._id,
          },
          "PersistenceVerifierSpec::Bank #{bank._id}" => { "_id" => bank._id, "name" => "Nación" },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => { "_id" => customer._id, "name" => "Ana" },
        })
      }
    }
  }

  context("with a time without value in memory, while the stored document does not have it") {
    context("in the document itself") {
      it("shows no document, because a field without value equals an absent one") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          customer.since = ""

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("in a single embedded document") {
      it("shows no document, neither the embedded one nor the document that embeds it") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana", profile: { nickname: "Anita" })
          customer.profile.since = ""

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("in a document embedded in a collection") {
      it("shows no document, neither the embedded one nor the document that embeds it") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
          customer.addresses.first.since = ""

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }
  }

  context("of a parent deleted while its saved child still belongs to it") {
    it("shows no document, neither the parent nor the child") {
      comparison = MongoidMapper.with_identity_map { |identity_map|
        customer = customer_class.create!(name: "Ana")
        order_class.create!(total: 10, customer:)
        customer.delete

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }

    context("when the parent's instance was created outside the identity map") {
      it("shows no document, neither the parent nor the child") {
        customer = customer_class.create!(name: "Ana")

        comparison = MongoidMapper.with_identity_map { |identity_map|
          order_class.create!(total: 10, customer:)
          customer.delete

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }
  }

  it("shows no document for a deleted instance") {
    comparison = MongoidMapper.with_identity_map { |identity_map|
      customer_class.create!(name: "Ana").delete

      MongoidMapper.comparison_with_what_is_stored(identity_map)
    }

    expect(comparison.in_memory).to eq({})
    expect(comparison.stored).to eq({})
  }

  it("shows no document for a document created in a transaction that was rolled back") {
    comparison = MongoidMapper.with_identity_map { |identity_map|
      Mongoid.transaction {
        customer_class.create!(name: "Ana")
        raise Mongoid::Errors::Rollback
      }

      MongoidMapper.comparison_with_what_is_stored(identity_map)
    }

    expect(comparison.in_memory).to eq({})
    expect(comparison.stored).to eq({})
  }

  it("shows no document for a document whose embedded documents were saved on their own") {
    comparison = MongoidMapper.with_identity_map { |identity_map|
      customer_class.create!(name: "Ana").addresses.create!(street: "Mitre")

      MongoidMapper.comparison_with_what_is_stored(identity_map)
    }

    expect(comparison.in_memory).to eq({})
    expect(comparison.stored).to eq({})
  }

  it("shows no document for a document read with its embedded documents") {
    stored = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])

    comparison = MongoidMapper.with_identity_map { |identity_map|
      customer_class.find(stored._id)

      MongoidMapper.comparison_with_what_is_stored(identity_map)
    }

    expect(comparison.in_memory).to eq({})
    expect(comparison.stored).to eq({})
  }

  it("shows no document for a document whose embedded documents were all deleted") {
    comparison = MongoidMapper.with_identity_map { |identity_map|
      customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
      customer.addresses.first.delete

      MongoidMapper.comparison_with_what_is_stored(identity_map)
    }

    expect(comparison.in_memory).to eq({})
    expect(comparison.stored).to eq({})
  }

  context("of a parent whose children were read through a has_many that sorts them by rank, highest first") {
    it("shows no document, neither in memory nor as stored") {
      comparison = MongoidMapper.with_identity_map { |identity_map|
        blog = PersistenceVerifierSpec::Blog.create!
        PersistenceVerifierSpec::Post.create!(rank: 1, blog:)
        PersistenceVerifierSpec::Post.create!(rank: 9, blog:)
        blog.posts.to_a

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }
  }

  context("of a parent whose children were read through a has_many that keeps only the featured ones") {
    it("shows no document, because the unfeatured children are not among those it read") {
      comparison = MongoidMapper.with_identity_map { |identity_map|
        forum = PersistenceVerifierSpec::Forum.create!
        PersistenceVerifierSpec::Topic.create!(featured: true, forum:)
        PersistenceVerifierSpec::Topic.create!(featured: false, forum:)
        forum.featured_topics.to_a

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }
  }

  context("of an order whose customer instance was created outside the identity map, which holds another instance of that customer") {
    context("when the outside instance has an unsaved change") {
      it("shows the customer the order holds, labeled \"another instance 1\", with the change in memory and without it as stored") {
        customer_created_outside = customer_class.create!(name: "Ana")

        comparison = MongoidMapper.with_identity_map { |identity_map|
          customer_class.find(customer_created_outside._id)
          customer_created_outside.name = "Eva"
          order_class.create!(total: 10, customer: customer_created_outside)

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer_created_outside._id}, another instance 1" => {
            "_id" => customer_created_outside._id,
            "name" => "Eva",
          },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{customer_created_outside._id}, another instance 1" => {
            "_id" => customer_created_outside._id,
            "name" => "Ana",
          },
        })
      }
    }
  }

  context("of two orders whose customer instances were read outside the identity map, which holds another instance of that customer") {
    context("when only the first outside instance has an unsaved change") {
      it("shows only that instance, labeled \"another instance 1\", with the change in memory and without it as stored") {
        stored = customer_class.create!(name: "Ana")
        first_read_outside = customer_class.find(stored._id)
        second_read_outside = customer_class.find(stored._id)

        comparison = MongoidMapper.with_identity_map { |identity_map|
          customer_class.find(stored._id)
          first_read_outside.name = "Eva"
          order_class.create!(total: 10, customer: first_read_outside)
          order_class.create!(total: 20, customer: second_read_outside)

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{stored._id}, another instance 1" => { "_id" => stored._id, "name" => "Eva" },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{stored._id}, another instance 1" => { "_id" => stored._id, "name" => "Ana" },
        })
      }
    }
  }

  context("of two orders whose customer instances were read outside the identity map, which holds no instance of that customer") {
    context("when an outside instance saved twice inside the map has an unsaved change") {
      it("shows that instance once, labeled \"another instance 1\", with the change in memory and without it as stored") {
        stored = customer_class.create!(name: "Ana")
        read_outside = customer_class.find(stored._id)

        comparison = MongoidMapper.with_identity_map { |identity_map|
          customer_class.find(stored._id)
          read_outside.update!(name: "Eva")
          read_outside.update!(name: "Lia")
          read_outside.name = "Mia"

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{stored._id}, another instance 1" => { "_id" => stored._id, "name" => "Mia" },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{stored._id}, another instance 1" => { "_id" => stored._id, "name" => "Lia" },
        })
      }
    }

    context("when both outside instances have an unsaved change") {
      it("shows both instances, each with its change in memory and without it as stored, the one of the first order labeled with the customer's class and id and the one of the second labeled \"another instance 1\"") {
        stored = customer_class.create!(name: "Ana")
        first_read_outside = customer_class.find(stored._id)
        second_read_outside = customer_class.find(stored._id)

        comparison = MongoidMapper.with_identity_map { |identity_map|
          first_read_outside.name = "Eva"
          second_read_outside.name = "Lia"
          order_class.create!(total: 10, customer: first_read_outside)
          order_class.create!(total: 20, customer: second_read_outside)

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{stored._id}" => { "_id" => stored._id, "name" => "Eva" },
          "PersistenceVerifierSpec::Customer #{stored._id}, another instance 1" => { "_id" => stored._id, "name" => "Lia" },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{stored._id}" => { "_id" => stored._id, "name" => "Ana" },
          "PersistenceVerifierSpec::Customer #{stored._id}, another instance 1" => { "_id" => stored._id, "name" => "Ana" },
        })
      }
    }
  }

  context("of a document whose documents related through a has_and_belongs_to_many were read") {
    context("when one stored before them is added, so memory and database list them in a different order") {
      it("shows no document, neither in memory nor as stored") {
        earlier_tag = PersistenceVerifierSpec::Tag.create!(name: "Sale")
        later_tag = PersistenceVerifierSpec::Tag.create!(name: "New")
        stored_product = PersistenceVerifierSpec::Product.create!(name: "Mug", tags: [later_tag])

        comparison = MongoidMapper.with_identity_map { |identity_map|
          product = PersistenceVerifierSpec::Product.find(stored_product._id)
          product.tags.to_a
          product.tags << PersistenceVerifierSpec::Tag.find(earlier_tag._id)

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("when the database no longer holds one of those documents") {
      it("shows that document, and its place among the related ones, only in memory") {
        product, tag, comparison = MongoidMapper.with_identity_map { |identity_map|
          tag = PersistenceVerifierSpec::Tag.create!(name: "Sale")
          product = PersistenceVerifierSpec::Product.create!(name: "Mug", tags: [tag])
          product.tags.to_a
          PersistenceVerifierSpec::Tag.collection.delete_one(_id: tag._id)

          [product, tag, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Product #{product._id}" => {
            "_id" => product._id,
            "name" => "Mug",
            "tag_ids" => [tag._id],
            "tags" => [tag._id],
          },
          "PersistenceVerifierSpec::Tag #{tag._id}" => { "_id" => tag._id, "name" => "Sale" },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Product #{product._id}" => {
            "_id" => product._id,
            "name" => "Mug",
            "tag_ids" => [tag._id],
          },
        })
      }
    }
  }

  context("of a document whose list field is stored empty") {
    context("when the field was removed in memory") {
      it("shows the document without the field in memory and with the empty list as stored") {
        item, comparison = MongoidMapper.with_identity_map { |identity_map|
          item = PersistenceVerifierSpec::Item.create!(labels: [])
          item.remove_attribute(:labels)

          [item, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Item #{item._id}" => { "_id" => item._id, "status" => "new" },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Item #{item._id}" => { "_id" => item._id, "status" => "new", "labels" => [] },
        })
      }
    }
  }

  context("of a document stored before its class gave a field a default value") {
    it("shows no document, because a read fills in that value") {
      comparison = MongoidMapper.with_identity_map { |identity_map|
        PersistenceVerifierSpec::Item.collection.insert_one(_id: BSON::ObjectId.new, labels: ["sale"])
        PersistenceVerifierSpec::Item.first

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }
  }

  context("of a document that stores a number that is not a number (NaN)") {
    it("shows no document, neither in memory nor as stored") {
      comparison = MongoidMapper.with_identity_map { |identity_map|
        PersistenceVerifierSpec::Item.create!(ratio: Float::NAN)

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }

    context("inside a list") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          PersistenceVerifierSpec::Item.create!(labels: [Float::NAN])

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("inside a hash") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          PersistenceVerifierSpec::Item.create!(extra: { "ratio" => Float::NAN })

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }
  }

  context("of a document with an unsaved change, after an update by query of another of its fields") {
    it("shows the document with both changes in memory and only the update as stored") {
      stored_customer = customer_class.create!(name: "Ana", phone: "4111")

      comparison = MongoidMapper.with_identity_map { |identity_map|
        customer = customer_class.find(stored_customer._id)
        customer.name = "Eva"
        customer_class.where(_id: stored_customer._id).update_all("$set" => { phone: "4222" })

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({
        "PersistenceVerifierSpec::Customer #{stored_customer._id}" => {
          "_id" => stored_customer._id,
          "name" => "Eva",
          "phone" => "4222",
        },
      })
      expect(comparison.stored).to eq({
        "PersistenceVerifierSpec::Customer #{stored_customer._id}" => {
          "_id" => stored_customer._id,
          "name" => "Ana",
          "phone" => "4222",
        },
      })
    }
  }

  context("of a document after an update by query of one of its fields") {
    context("when it embeds a document built and never saved") {
      it("shows the document with the embedded one in memory and without it as stored") {
        customer, address, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          address = customer.addresses.build(street: "Mitre")
          customer_class.where(_id: customer._id).set(phone: "4222")

          [customer, address, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "phone" => "4222",
            "addresses" => [{ "_id" => address._id, "street" => "Mitre" }],
          },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "phone" => "4222",
          },
        })
      }
    }

    context("when it embeds through an embeds_one a document built and never saved") {
      it("shows the document with the embedded one in memory and without it as stored") {
        customer, profile, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          profile = customer.build_profile(nickname: "Anita")
          customer_class.where(_id: customer._id).set(phone: "4222")

          [customer, profile, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "phone" => "4222",
            "profile" => { "_id" => profile._id, "nickname" => "Anita" },
          },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "phone" => "4222",
          },
        })
      }
    }

    context("when a child built through its has_many was never saved") {
      it("shows the child only in memory") {
        customer, order, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          order = customer.orders.build(total: 10)
          customer_class.where(_id: customer._id).set(phone: "4222")

          [customer, order, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Order #{order._id}" => {
            "_id" => order._id,
            "total" => 10,
            "customer_id" => customer._id,
          },
        })
        expect(comparison.stored).to eq({})
      }
    }

    context("when a child built through its has_one was never saved") {
      it("shows the child only in memory, and the document with it as its card in memory and without a card as stored") {
        customer, card, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana")
          card = customer.build_card
          customer_class.where(_id: customer._id).set(phone: "4222")

          [customer, card, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "phone" => "4222",
            "card" => [card._id],
          },
          "PersistenceVerifierSpec::Card #{card._id}" => { "_id" => card._id, "customer_id" => customer._id },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "phone" => "4222",
          },
        })
      }
    }

    context("when it was given a parent created with new and never saved") {
      it("shows the parent only in memory, and the document with that parent in memory and with the stored one as stored") {
        order, stored_customer, new_customer, comparison = MongoidMapper.with_identity_map { |identity_map|
          stored_customer = customer_class.create!(name: "Ana")
          order = order_class.create!(total: 10, customer: stored_customer)
          new_customer = customer_class.new(name: "Eva")
          order.customer = new_customer
          order_class.where(_id: order._id).set(total: 20)

          [order, stored_customer, new_customer, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Order #{order._id}" => {
            "_id" => order._id,
            "total" => 20,
            "customer_id" => new_customer._id,
          },
          "PersistenceVerifierSpec::Customer #{new_customer._id}" => { "_id" => new_customer._id, "name" => "Eva" },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Order #{order._id}" => {
            "_id" => order._id,
            "total" => 20,
            "customer_id" => stored_customer._id,
          },
        })
      }
    }

    context("when one of its stored embedded documents was given a parent created with new and never saved") {
      it("shows the parent only in memory, and the document with that parent in its embedded one in memory and without it as stored") {
        customer, address, city, comparison = MongoidMapper.with_identity_map { |identity_map|
          customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
          address = customer.addresses.first
          city = PersistenceVerifierSpec::City.new(name: "Rosario")
          address.city = city
          customer_class.where(_id: customer._id).set(phone: "4222")

          [customer, address, city, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "phone" => "4222",
            "addresses" => [{ "_id" => address._id, "street" => "Mitre", "city_id" => city._id }],
          },
          "PersistenceVerifierSpec::City #{city._id}" => { "_id" => city._id, "name" => "Rosario" },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Customer #{customer._id}" => {
            "_id" => customer._id,
            "name" => "Ana",
            "phone" => "4222",
            "addresses" => [{ "_id" => address._id, "street" => "Mitre" }],
          },
        })
      }
    }

    context("when a document built through its has_and_belongs_to_many was never saved") {
      it("shows that document only in memory, and the document with it among its related ones in memory and without it as stored") {
        product, tag, comparison = MongoidMapper.with_identity_map { |identity_map|
          product = PersistenceVerifierSpec::Product.create!(name: "Mug")
          tag = product.tags.build(name: "Sale")
          PersistenceVerifierSpec::Product.where(_id: product._id).set(name: "Cup")

          [product, tag, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Product #{product._id}" => {
            "_id" => product._id,
            "name" => "Cup",
            "tag_ids" => [tag._id],
          },
          "PersistenceVerifierSpec::Tag #{tag._id}" => { "_id" => tag._id, "name" => "Sale" },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Product #{product._id}" => {
            "_id" => product._id,
            "name" => "Cup",
          },
        })
      }
    }
  }

  context("of a document whose class, when read, sets the sheets of its beds with a query of its own") {
    it("shows no document, neither in memory nor as stored") {
      stored = PersistenceVerifierSpec::Room.create!(name: "A")
      PersistenceVerifierSpec::Sheet.create!(bed: PersistenceVerifierSpec::Bed.create!(room: stored), size: 1)

      comparison = MongoidMapper.with_identity_map { |identity_map|
        PersistenceVerifierSpec::Room.find(stored._id)

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }

    context("and the database then holds another sheet for the bed") {
      it("shows the bed with the sheet it holds in memory and with both sheets as stored") {
        stored = PersistenceVerifierSpec::Room.create!(name: "A")
        bed = PersistenceVerifierSpec::Bed.create!(room: stored)
        sheet = PersistenceVerifierSpec::Sheet.create!(bed:, size: 1)

        other_sheet, comparison = MongoidMapper.with_identity_map { |identity_map|
          PersistenceVerifierSpec::Room.find(stored._id)
          other_sheet = MongoidMapper.without_identity_map { PersistenceVerifierSpec::Sheet.create!(bed_id: bed._id, size: 2) }

          [other_sheet, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Bed #{bed._id}" => { "_id" => bed._id, "room_id" => stored._id, "sheets" => [sheet._id] },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Bed #{bed._id}" => {
            "_id" => bed._id,
            "room_id" => stored._id,
            "sheets" => [sheet._id, other_sheet._id],
          },
        })
      }
    }

    context("and an update by query then wrote the bed") {
      it("shows no document, neither in memory nor as stored") {
        stored = PersistenceVerifierSpec::Room.create!(name: "A")
        bed = PersistenceVerifierSpec::Bed.create!(room: stored)
        PersistenceVerifierSpec::Sheet.create!(bed:, size: 1)

        comparison = MongoidMapper.with_identity_map { |identity_map|
          PersistenceVerifierSpec::Room.find(stored._id).beds.first
          PersistenceVerifierSpec::Bed.where(_id: bed._id).set(room_id: stored._id)

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }
  }

  context("of a document whose embeds_one, built by reading it, was given an embedded document of its own") {
    it("shows the embeds_one built by reading and the embedded document it was given only in memory, and the document without either as stored") {
      stored = PersistenceVerifierSpec::Patron.create!

      patron, comparison = MongoidMapper.with_identity_map { |identity_map|
        patron = PersistenceVerifierSpec::Patron.find(stored._id)
        patron.home.floors.build(number: 1)

        [patron, MongoidMapper.comparison_with_what_is_stored(identity_map)]
      }

      expect(comparison.in_memory).to eq({
        "PersistenceVerifierSpec::Patron #{stored._id}" => {
          "_id" => stored._id,
          "home" => { "_id" => patron.home._id, "floors" => [{ "_id" => patron.home.floors.first._id, "number" => 1 }] },
        },
      })
      expect(comparison.stored).to eq({ "PersistenceVerifierSpec::Patron #{stored._id}" => { "_id" => stored._id } })
    }
  }

  context("of a document whose has_one, built by reading it, had an embedded document changed") {
    it("shows the library card built by reading, with the new url of its photo, only in memory, and the patron holding it in memory and without it as stored") {
      stored = PersistenceVerifierSpec::Patron.create!

      card, comparison = MongoidMapper.with_identity_map { |identity_map|
        patron = PersistenceVerifierSpec::Patron.find(stored._id)
        patron.card.photo.url = "u"

        [patron.card, MongoidMapper.comparison_with_what_is_stored(identity_map)]
      }

      expect(comparison.in_memory).to eq({
        "PersistenceVerifierSpec::Patron #{stored._id}" => { "_id" => stored._id, "card" => [card._id] },
        "PersistenceVerifierSpec::LibraryCard #{card._id}" => {
          "_id" => card._id,
          "patron_id" => stored._id,
          "photo" => { "_id" => card.photo._id, "url" => "u" },
        },
      })
      expect(comparison.stored).to eq({ "PersistenceVerifierSpec::Patron #{stored._id}" => { "_id" => stored._id } })
    }
  }

  context("of a document stored without a field whose default value is computed on each build") {
    it("shows no document, neither in memory nor as stored") {
      PersistenceVerifierSpec::Coupon.collection.insert_one(_id: 1)

      comparison = MongoidMapper.with_identity_map { |identity_map|
        PersistenceVerifierSpec::Coupon.find(1)

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }
  }

  context("of a document with an unsaved change to its brand, whose class another process changed from Vehicle to Motorbike, once an update by query wrote its plate") {
    it("shows it as the Vehicle instance the map holds, with the Motorbike class and the new plate in memory and as stored, and the unsaved brand only in memory") {
      stored = PersistenceVerifierSpec::Vehicle.create!(brand: "a", plate: "x")

      comparison = MongoidMapper.with_identity_map { |identity_map|
        PersistenceVerifierSpec::Vehicle.find(stored._id).brand = "b"
        PersistenceVerifierSpec::Vehicle.collection.update_one(
          { _id: stored._id },
          { "$set" => { _type: "PersistenceVerifierSpec::Motorbike" } },
        )
        PersistenceVerifierSpec::Vehicle.where(_id: stored._id).set(plate: "y")

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({
        "PersistenceVerifierSpec::Vehicle #{stored._id}" => {
          "_id" => stored._id,
          "_type" => "PersistenceVerifierSpec::Motorbike",
          "brand" => "b",
          "plate" => "y",
        },
      })
      expect(comparison.stored).to eq({
        "PersistenceVerifierSpec::Vehicle #{stored._id}" => {
          "_id" => stored._id,
          "_type" => "PersistenceVerifierSpec::Motorbike",
          "brand" => "a",
          "plate" => "y",
        },
      })
    }
  }

  context("of another instance of a document of the map, which saved a change and then got another without saving it") {
    it("shows that instance, labeled \"another instance 1\", with the unsaved change in memory and with the saved one as stored") {
      stored = PersistenceVerifierSpec::Vehicle.create!(brand: "a", plate: "x")

      comparison = MongoidMapper.with_identity_map { |identity_map|
        PersistenceVerifierSpec::Vehicle.find(stored._id)
        other_instance = MongoidMapper.without_identity_map { PersistenceVerifierSpec::Vehicle.find(stored._id) }
        other_instance.update!(brand: "b")
        other_instance.brand = "c"

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({
        "PersistenceVerifierSpec::Vehicle #{stored._id}, another instance 1" => {
          "_id" => stored._id,
          "_type" => "PersistenceVerifierSpec::Vehicle",
          "brand" => "c",
          "plate" => "x",
        },
      })
      expect(comparison.stored).to eq({
        "PersistenceVerifierSpec::Vehicle #{stored._id}, another instance 1" => {
          "_id" => stored._id,
          "_type" => "PersistenceVerifierSpec::Vehicle",
          "brand" => "b",
          "plate" => "x",
        },
      })
    }
  }

  context("of a document whose stored fields lack one that gets a value computed on each read") {
    let!(:id) { PersistenceVerifierSpec::Voucher.collection.insert_one(seat: 1, punches: [{ _id: 7 }]).inserted_id }

    it("shows no document, neither in memory nor as stored, when the field is one of an embedded document") {
      comparison = MongoidMapper.with_identity_map { |identity_map|
        PersistenceVerifierSpec::Voucher.find(id).punches.to_a

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }

    it("shows no document, neither in memory nor as stored, when the field is one of two equal embedded documents without an identity of their own") {
      stored_id = PersistenceVerifierSpec::Voucher.collection.insert_one(seat: 2, stubs: [{ row: 1 }, { row: 1 }]).inserted_id

      comparison = MongoidMapper.with_identity_map { |identity_map|
        PersistenceVerifierSpec::Voucher.find(stored_id).stubs.to_a

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }

    it("shows no document, neither in memory nor as stored, when an update by query removed it after the read") {
      PersistenceVerifierSpec::Voucher.collection.update_one({ _id: id }, { "$set" => { token: "t" } })

      comparison = MongoidMapper.with_identity_map { |identity_map|
        PersistenceVerifierSpec::Voucher.find(id)
        PersistenceVerifierSpec::Voucher.where(_id: id).unset(:token)

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }
  }

  context("of a document whose class runs code when it is read") {
    it("runs that code only for the read the code made, not for the reads of the comparison") {
      stored = PersistenceVerifierSpec::Room.create!(name: "A")
      PersistenceVerifierSpec::Room.reads.clear

      MongoidMapper.with_identity_map { |identity_map|
        PersistenceVerifierSpec::Room.find(stored._id)
        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(PersistenceVerifierSpec::Room.reads).to eq([stored._id])
    }
  }

  context("of a document whose embedded documents the code holds, after an update by query that pushes another") {
    it("shows no document, neither in memory nor as stored") {
      comparison = MongoidMapper.with_identity_map { |identity_map|
        customer = PersistenceVerifierSpec::Customer.create!(name: "Ana", addresses: [{ street: "Mitre" }])
        customer.addresses.first
        PersistenceVerifierSpec::Customer
          .where(_id: customer._id)
          .push(addresses: { _id: BSON::ObjectId.new, street: "Belgrano" })

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }
  }

  context("of a document whose embedded documents the code holds, after an update by query that pulls one") {
    it("shows no document, neither in memory nor as stored") {
      comparison = MongoidMapper.with_identity_map { |identity_map|
        customer = PersistenceVerifierSpec::Customer.create!(name: "Ana", addresses: [{ street: "Mitre" }, { street: "Belgrano" }])
        customer.addresses.first
        PersistenceVerifierSpec::Customer.where(_id: customer._id).pull(addresses: { street: "Mitre" })

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }
  }

  context("of a document with unsaved changes, one in a field and one in an embedded document, that is saved after an update by query of another of its fields") {
    it("shows no document, neither in memory nor as stored") {
      comparison = MongoidMapper.with_identity_map { |identity_map|
        customer = PersistenceVerifierSpec::Customer.create!(name: "Ana", addresses: [{ street: "Mitre" }])
        customer.name = "Eva"
        customer.addresses.first.street = "Belgrano"
        PersistenceVerifierSpec::Customer.where(_id: customer._id).set(phone: "555")
        customer.save!

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }
  }

  context("of a parent whose has_one and embeds_one build their document when read") {
    context("when a document created with new and never saved belongs to it through a belongs_to") {
      it("shows that document only in memory, and the parent with it as its badge in memory and without a badge as stored") {
        member, badge, comparison = MongoidMapper.with_identity_map { |identity_map|
          member = PersistenceVerifierSpec::Member.create!
          badge = PersistenceVerifierSpec::Badge.new(member: member)

          [member, badge, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id, "badge" => [badge._id] },
          "PersistenceVerifierSpec::Badge #{badge._id}" => { "_id" => badge._id, "member_id" => member._id },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id },
        })
      }
    }

    context("when a document created with new and never saved, a stamp, belongs to the badge the member built when read") {
      it("shows the stamp only in memory, the badge with its member only in memory, and the member with the badge in memory and without it as stored") {
        member, badge, stamp, comparison = MongoidMapper.with_identity_map { |identity_map|
          member = PersistenceVerifierSpec::Member.create!
          badge = member.badge
          stamp = PersistenceVerifierSpec::Stamp.new(badge: badge)

          [member, badge, stamp, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id, "badge" => [badge._id] },
          "PersistenceVerifierSpec::Badge #{badge._id}" => { "_id" => badge._id, "member_id" => member._id },
          "PersistenceVerifierSpec::Stamp #{stamp._id}" => { "_id" => stamp._id, "badge_id" => badge._id },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id },
        })
      }
    }

    context("when the built documents were never changed") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          member = PersistenceVerifierSpec::Member.create!
          member.badge
          member.preference

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }

      context("and an update by query then wrote the parent") {
        it("shows no document, neither in memory nor as stored") {
          comparison = MongoidMapper.with_identity_map { |identity_map|
            member = PersistenceVerifierSpec::Member.create!
            member.badge
            member.preference
            PersistenceVerifierSpec::Member.where(_id: member._id).set(visits: 1)

            MongoidMapper.comparison_with_what_is_stored(identity_map)
          }

          expect(comparison.in_memory).to eq({})
          expect(comparison.stored).to eq({})
        }
      }

      context("even if the class of the document built by the has_one gives a field a different default on each build") {
        it("shows no document, neither in memory nor as stored") {
          comparison = MongoidMapper.with_identity_map { |identity_map|
            PersistenceVerifierSpec::Member.create!.ticket

            MongoidMapper.comparison_with_what_is_stored(identity_map)
          }

          expect(comparison.in_memory).to eq({})
          expect(comparison.stored).to eq({})
        }
      }
    }

    context("when the built document of the has_one has an unsaved change") {
      it("shows that document only in memory, and the parent with it as its badge in memory and without a badge as stored") {
        member, badge, comparison = MongoidMapper.with_identity_map { |identity_map|
          member = PersistenceVerifierSpec::Member.create!
          member.badge.label = "Gold"

          [member, member.badge, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id, "badge" => [badge._id] },
          "PersistenceVerifierSpec::Badge #{badge._id}" => {
            "_id" => badge._id,
            "label" => "Gold",
            "member_id" => member._id,
          },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id },
        })
      }

      context("in a field its class gives a different default on each build") {
        it("shows that document only in memory, and the parent with it as its ticket in memory and without a ticket as stored") {
          member, ticket, comparison = MongoidMapper.with_identity_map { |identity_map|
            member = PersistenceVerifierSpec::Member.create!
            member.ticket.number = 7

            [member, member.ticket, MongoidMapper.comparison_with_what_is_stored(identity_map)]
          }

          expect(comparison.in_memory).to eq({
            "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id, "ticket" => [ticket._id] },
            "PersistenceVerifierSpec::Ticket #{ticket._id}" => {
              "_id" => ticket._id,
              "number" => 7,
              "member_id" => member._id,
            },
          })
          expect(comparison.stored).to eq({
            "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id },
          })
        }
      }
    }

    context("when the embedded document of the embeds_one is stored, and its own belongs_to builds its parent when read, never changed") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          PersistenceVerifierSpec::Member.create!(preference: {}).preference.kiosk

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("when the embedded document of the embeds_one is stored, and its own embeds_one builds its document when read, never changed") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          PersistenceVerifierSpec::Member.create!(preference: {}).preference.ribbon

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("when the built document of the has_one was saved and the database no longer holds it") {
      it("shows that document only in memory, and the parent with it as its badge in memory and without a badge as stored") {
        member, badge, comparison = MongoidMapper.with_identity_map { |identity_map|
          member = PersistenceVerifierSpec::Member.create!
          member.badge.save!
          PersistenceVerifierSpec::Badge.collection.delete_one(_id: member.badge._id)

          [member, member.badge, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id, "badge" => [badge._id] },
          "PersistenceVerifierSpec::Badge #{badge._id}" => { "_id" => badge._id, "member_id" => member._id },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id },
        })
      }
    }
  }

  context("of a parent whose has_one does not build its document when read") {
    context("when a document was built through it and never saved") {
      it("shows that document only in memory, and the parent with it as its pass in memory and without a pass as stored") {
        member, pass, comparison = MongoidMapper.with_identity_map { |identity_map|
          member = PersistenceVerifierSpec::Member.create!
          pass = member.build_pass

          [member, pass, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id, "pass" => [pass._id] },
          "PersistenceVerifierSpec::Pass #{pass._id}" => { "_id" => pass._id, "member_id" => member._id },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id },
        })
      }
    }
  }

  context("of a document whose belongs_to builds its parent when read") {
    context("when the built parent was never changed") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          PersistenceVerifierSpec::Seat.create!.member

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }

      context("and an update by query then wrote the document") {
        it("shows no document, neither in memory nor as stored") {
          comparison = MongoidMapper.with_identity_map { |identity_map|
            seat = PersistenceVerifierSpec::Seat.create!
            seat.member
            PersistenceVerifierSpec::Seat.where(_id: seat._id).set(visits: 1)

            MongoidMapper.comparison_with_what_is_stored(identity_map)
          }

          expect(comparison.in_memory).to eq({})
          expect(comparison.stored).to eq({})
        }
      }
    }

    context("when the built parent built its badge when read, and neither was changed") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          PersistenceVerifierSpec::Seat.create!.member.badge

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("when another document was created, and saved, with the built parent") {
      it("shows the parent only in memory, and the document that built it with the parent in memory and without it as stored") {
        seat, member, comparison = MongoidMapper.with_identity_map { |identity_map|
          seat = PersistenceVerifierSpec::Seat.create!
          member = seat.member
          PersistenceVerifierSpec::Seat.create!(member: member)

          [seat, member, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Seat #{seat._id}" => { "_id" => seat._id, "member_id" => member._id },
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Seat #{seat._id}" => { "_id" => seat._id },
        })
      }
    }

    context("when a document created with new and never saved belongs to the built parent through a belongs_to") {
      it("shows the document that built the parent with the parent in memory and without it as stored, and the parent with the badge as its badge, and the badge, only in memory") {
        seat, member, badge, comparison = MongoidMapper.with_identity_map { |identity_map|
          seat = PersistenceVerifierSpec::Seat.create!
          member = seat.member
          badge = PersistenceVerifierSpec::Badge.new(label: "Gold", member: member)

          [seat, member, badge, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Seat #{seat._id}" => { "_id" => seat._id, "member_id" => member._id },
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id, "badge" => [badge._id] },
          "PersistenceVerifierSpec::Badge #{badge._id}" => {
            "_id" => badge._id,
            "label" => "Gold",
            "member_id" => member._id,
          },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Seat #{seat._id}" => { "_id" => seat._id },
        })
      }
    }

    context("when a document created with new and never saved is assigned as the built parent's badge") {
      it("shows the document that built the parent with the parent in memory and without it as stored, and the parent with the badge as its badge, and the badge, only in memory") {
        seat, member, badge, comparison = MongoidMapper.with_identity_map { |identity_map|
          seat = PersistenceVerifierSpec::Seat.create!
          member = seat.member
          badge = PersistenceVerifierSpec::Badge.new(label: "Gold")
          member.badge = badge

          [seat, member, badge, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Seat #{seat._id}" => { "_id" => seat._id, "member_id" => member._id },
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id, "badge" => [badge._id] },
          "PersistenceVerifierSpec::Badge #{badge._id}" => {
            "_id" => badge._id,
            "label" => "Gold",
            "member_id" => member._id,
          },
        })
        expect(comparison.stored).to eq({
          "PersistenceVerifierSpec::Seat #{seat._id}" => { "_id" => seat._id },
        })
      }
    }

    context("when its parent was created with new and never saved") {
      it("shows the parent only in memory") {
        member, comparison = MongoidMapper.with_identity_map { |identity_map|
          member = PersistenceVerifierSpec::Member.new
          PersistenceVerifierSpec::Seat.create!(member: member)

          [member, MongoidMapper.comparison_with_what_is_stored(identity_map)]
        }

        expect(comparison.in_memory).to eq({
          "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id },
        })
        expect(comparison.stored).to eq({})
      }

      context("and a document created with new was assigned as the parent's badge, a has_one that builds its document when read") {
        it("shows the parent with that document as its badge, and that document, only in memory") {
          member, badge, comparison = MongoidMapper.with_identity_map { |identity_map|
            member = PersistenceVerifierSpec::Member.new
            badge = PersistenceVerifierSpec::Badge.new
            member.badge = badge
            PersistenceVerifierSpec::Seat.create!(member: member)

            [member, badge, MongoidMapper.comparison_with_what_is_stored(identity_map)]
          }

          expect(comparison.in_memory).to eq({
            "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id, "badge" => [badge._id] },
            "PersistenceVerifierSpec::Badge #{badge._id}" => { "_id" => badge._id, "member_id" => member._id },
          })
          expect(comparison.stored).to eq({})
        }
      }

      context("and the parent's badge, built by reading it, was read again, removed, and replaced by a document created with new") {
        it("shows the parent with that document as its badge, and that document, only in memory") {
          member, badge, comparison = MongoidMapper.with_identity_map { |identity_map|
            member = PersistenceVerifierSpec::Member.new
            member.badge
            member.badge
            member.badge = PersistenceVerifierSpec::Badge.none.first
            badge = PersistenceVerifierSpec::Badge.new
            member.badge = badge
            PersistenceVerifierSpec::Seat.create!(member: member)

            [member, badge, MongoidMapper.comparison_with_what_is_stored(identity_map)]
          }

          expect(comparison.in_memory).to eq({
            "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id, "badge" => [badge._id] },
            "PersistenceVerifierSpec::Badge #{badge._id}" => { "_id" => badge._id, "member_id" => member._id },
          })
          expect(comparison.stored).to eq({})
        }
      }

      context("and the parent's pass, a has_one that does not build its document, was read and found none before a document created with new was assigned to it") {
        it("shows the parent with that document as its pass, and that document, only in memory") {
          member, pass, comparison = MongoidMapper.with_identity_map { |identity_map|
            member = PersistenceVerifierSpec::Member.new
            member.pass
            pass = PersistenceVerifierSpec::Pass.new
            member.pass = pass
            PersistenceVerifierSpec::Seat.create!(member: member)

            [member, pass, MongoidMapper.comparison_with_what_is_stored(identity_map)]
          }

          expect(comparison.in_memory).to eq({
            "PersistenceVerifierSpec::Member #{member._id}" => { "_id" => member._id, "pass" => [pass._id] },
            "PersistenceVerifierSpec::Pass #{pass._id}" => { "_id" => pass._id, "member_id" => member._id },
          })
          expect(comparison.stored).to eq({})
        }
      }
    }
  }

  context("of a document that stores its embedded documents under names other than the ones of its associations") {
    context("when its embeds_one builds its document when read and it was never changed") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          PersistenceVerifierSpec::Subscriber.create!.settings

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("when the belongs_to of a document of its embeds_many builds its parent when read, and the parent was never changed") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          PersistenceVerifierSpec::Subscriber.create!(residences: [{ street: "Mitre" }]).residences.first.member

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("when the embeds_one of a document of its embeds_many builds its document when read, and it was never changed") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          PersistenceVerifierSpec::Subscriber.create!(residences: [{ street: "Mitre" }]).residences.first.doorbell

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("with a time without value in memory in a document of its embeds_many, while the stored one does not have it") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          subscriber = PersistenceVerifierSpec::Subscriber.create!(residences: [{ street: "Mitre" }])
          subscriber.residences.first.since = ""

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }

    context("when the documents of its embeds_many were all deleted") {
      it("shows no document, neither in memory nor as stored") {
        comparison = MongoidMapper.with_identity_map { |identity_map|
          subscriber = PersistenceVerifierSpec::Subscriber.create!(residences: [{ street: "Mitre" }])
          subscriber.residences.first.delete

          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }

        expect(comparison.in_memory).to eq({})
        expect(comparison.stored).to eq({})
      }
    }
  }

  context("of a document whose documents related through a has_and_belongs_to_many were only counted") {
    it("shows no document, neither in memory nor as stored") {
      stored_product = PersistenceVerifierSpec::Product.create!(
        name: "Mug",
        tags: [PersistenceVerifierSpec::Tag.create!(name: "Sale")],
      )

      comparison = MongoidMapper.with_identity_map { |identity_map|
        PersistenceVerifierSpec::Product.find(stored_product._id).tags.count

        MongoidMapper.comparison_with_what_is_stored(identity_map)
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }
  }

  context("of a document saved inside a transaction that is still open") {
    it("shows no document, neither in memory nor as stored") {
      comparison = MongoidMapper.with_identity_map { |identity_map|
        customer = customer_class.create!(name: "Ana")

        Mongoid.transaction {
          customer.update!(name: "Eva")
          MongoidMapper.comparison_with_what_is_stored(identity_map)
        }
      }

      expect(comparison.in_memory).to eq({})
      expect(comparison.stored).to eq({})
    }
  }

  context("of a parent whose class answers a message with the same name as one the comparison uses") {
    it("shows its child built and never saved only in memory") {
      journey, stop, comparison = MongoidMapper.with_identity_map { |identity_map|
        journey = PersistenceVerifierSpec::Journey.create!
        stop = journey.stops.build(place: "Rosario")

        [journey, stop, MongoidMapper.comparison_with_what_is_stored(identity_map)]
      }

      expect(comparison.in_memory).to eq({
        "PersistenceVerifierSpec::Stop #{stop._id}" => {
          "_id" => stop._id,
          "place" => "Rosario",
          "journey_id" => journey._id,
        },
      })
      expect(comparison.stored).to eq({})
    }
  }
}

RSpec.describe("The persistence verifier, once loaded, without an identity map") {
  it("leaves includes of a has_many reading the children of each document") {
    customer = PersistenceVerifierSpec::Customer.create!(name: "Ana")
    PersistenceVerifierSpec::Order.create!(customer:, total: 10)

    expect(PersistenceVerifierSpec::Customer.includes(:orders).find(customer._id).orders.map(&:total)).to eq([10])
  }

  it("leaves includes of a has_and_belongs_to_many reading the documents each document relates to") {
    product = PersistenceVerifierSpec::Product.create!(tags: [PersistenceVerifierSpec::Tag.create!(name: "new")])

    expect(PersistenceVerifierSpec::Product.includes(:tags).find(product._id).tags.map(&:name)).to eq(["new"])
  }
}
