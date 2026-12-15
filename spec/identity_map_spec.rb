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
    embeds_one :wrapping, class_name: "IdentityMapSpec::Wrapping"
  end

  # Embedded without knowing where, of a class with subclasses.
  class Wrapping
    include Mongoid::Document

    field :color
  end

  class GiftWrapping < Wrapping
  end

  # Embedded without knowing where, and without an identity of its own.
  class Package
    include Mongoid::Document

    field :_id, overwrite: true
    field :weight
  end

  # Counts the reads the driver sends for a collection.
  class ReadsOfACollection
    def initialize(a_collection_name)
      @collection_name = a_collection_name
      @collections_read = []
    end

    def count
      @collections_read.count(@collection_name)
    end

    def started(an_event)
      @collections_read << an_event.command["find"]
    end

    def succeeded(_an_event)
    end

    def failed(_an_event)
    end
  end

  # Its class runs code when a document is read.
  class Visit
    include Mongoid::Document

    store_in collection: "visits"

    field :name
    validates :name, presence: true

    def self.reads
      @reads ||= []
    end

    after_find { IdentityMapSpec::Visit.reads << _id }
  end

  class Shelf
    include Mongoid::Document

    store_in collection: "shelves"

    field :label
    embeds_many :slots, class_name: "IdentityMapSpec::Slot", order: { name: 1 }
    embeds_many :packages, class_name: "IdentityMapSpec::Package"
    embeds_many :envelopes, class_name: "IdentityMapSpec::Envelope"
    embeds_many :parcels, class_name: "IdentityMapSpec::Parcel"
    embeds_many :trays, class_name: "IdentityMapSpec::Tray"
  end

  # Embedded in a shelf, of a class with subclasses.
  class Tray
    include Mongoid::Document

    embedded_in :shelf, class_name: "IdentityMapSpec::Shelf"

    field :depth
  end

  class DeepTray < Tray
  end

  # Embedded in a shelf, without an identity of its own, and sealed with a value computed on each build.
  class Parcel
    include Mongoid::Document

    embedded_in :shelf, class_name: "IdentityMapSpec::Shelf"

    field :_id, overwrite: true
    field :weight
    field :seal, default: -> { SecureRandom.hex(4) }
  end

  # Without an identity of its own, and sealed with a value computed on each build.
  class Envelope
    include Mongoid::Document

    field :_id, overwrite: true
    field :weight
    field :seal, default: -> { SecureRandom.hex(4) }
    embeds_one :flap, class_name: "IdentityMapSpec::Flap"
  end

  class Flap
    include Mongoid::Document

    field :_id, overwrite: true
    field :color
  end

  class Slot
    include Mongoid::Document

    embedded_in :shelf, class_name: "IdentityMapSpec::Shelf"

    field :name
  end

  class Cellar
    include Mongoid::Document

    store_in collection: "cellars"

    embeds_many :casks, class_name: "IdentityMapSpec::Cask"
  end

  # Its class hides the empty ones.
  class Cask
    include Mongoid::Document

    embedded_in :cellar, class_name: "IdentityMapSpec::Cellar"

    field :empty, default: false
    default_scope -> { where(empty: false) }
  end

  # It embeds documents of its own class, and it is also stored at the root.
  class Branch
    include Mongoid::Document

    store_in collection: "branches"

    field :value
    recursively_embeds_many
  end

  class Ledger
    include Mongoid::Document

    store_in collection: "ledgers"

    field :value
  end

  # It shares the collection of Ledger, without being a Ledger.
  class TwinLedger
    include Mongoid::Document

    store_in collection: "ledgers"

    field :value
  end

  class Composite
    include Mongoid::Document

    store_in collection: "composites"

    field :_id, type: Hash
    field :value
  end

  class Animal
    include Mongoid::Document

    store_in collection: "animals"

    field :name
    belongs_to :kennel, class_name: "IdentityMapSpec::Kennel", inverse_of: :animals, optional: true
  end

  class Kennel
    include Mongoid::Document

    store_in collection: "kennels"

    has_many :animals, class_name: "IdentityMapSpec::Animal", inverse_of: :kennel
    # A copy of one of its animals, as it was when the kennel chose it.
    embeds_one :mascot, class_name: "IdentityMapSpec::Animal"
  end

  class Dog < Animal
  end

  class Shop
    include Mongoid::Document

    store_in collection: "shops"

    has_many :notes, class_name: "IdentityMapSpec::Note", as: :subject
  end

  class Note
    include Mongoid::Document

    store_in collection: "notes"

    belongs_to :subject, polymorphic: true
  end

  # It keeps the time it was last written.
  class Clock
    include Mongoid::Document
    include Mongoid::Timestamps::Updated

    store_in collection: "clocks"

    field :checked_at, type: Time
    has_many :ticks, class_name: "IdentityMapSpec::Tick"
  end

  # Saving it touches its clock.
  class Tick
    include Mongoid::Document

    store_in collection: "ticks"

    field :beat
    belongs_to :clock, class_name: "IdentityMapSpec::Clock", touch: true
  end

  # Embeds documents whose class has a polymorphic association.
  class Album
    include Mongoid::Document

    store_in collection: "albums"

    embeds_many :stickers, class_name: "IdentityMapSpec::Sticker"
  end

  class Sticker
    include Mongoid::Document

    embedded_in :album, class_name: "IdentityMapSpec::Album"

    belongs_to :subject, polymorphic: true, optional: true
  end

  class Publisher
    include Mongoid::Document

    store_in collection: "publishers"

    field :code
    has_many :books,
             class_name: "IdentityMapSpec::Book",
             inverse_of: :publisher,
             primary_key: :code,
             foreign_key: :publisher_code
  end

  class Book
    include Mongoid::Document

    store_in collection: "books"

    belongs_to :publisher,
               class_name: "IdentityMapSpec::Publisher",
               inverse_of: :books,
               primary_key: :code,
               foreign_key: :publisher_code
  end

  class Blog
    include Mongoid::Document

    store_in collection: "blogs"

    has_many :posts, class_name: "IdentityMapSpec::Post", inverse_of: :blog, order: { rank: :desc }
    has_many :published_posts,
             class_name: "IdentityMapSpec::Post",
             inverse_of: false,
             foreign_key: :blog_id,
             scope: -> { where(published: true) }
  end

  class Post
    include Mongoid::Document

    store_in collection: "posts"

    field :rank
    field :published, default: true
    validates :rank, numericality: { allow_blank: true }
    belongs_to :blog, class_name: "IdentityMapSpec::Blog", inverse_of: :posts
  end

  class Owner
    include Mongoid::Document

    store_in collection: "owners"

    has_one :pet, class_name: "IdentityMapSpec::Pet", inverse_of: :owner
  end

  class Pet
    include Mongoid::Document

    store_in collection: "pets"

    field :name
    belongs_to :owner, class_name: "IdentityMapSpec::Owner", inverse_of: :pet
  end

  class Course
    include Mongoid::Document

    store_in collection: "courses"

    has_and_belongs_to_many :students, class_name: "IdentityMapSpec::Student", inverse_of: :courses
  end

  class Student
    include Mongoid::Document

    store_in collection: "students"

    has_and_belongs_to_many :courses, class_name: "IdentityMapSpec::Course", inverse_of: :students
  end

  class Playlist
    include Mongoid::Document

    store_in collection: "playlists"

    has_and_belongs_to_many :songs, class_name: "IdentityMapSpec::Song"
  end

  class Song
    include Mongoid::Document

    store_in collection: "songs"
  end

  class Team
    include Mongoid::Document

    store_in collection: "teams"

    has_many :players, class_name: "IdentityMapSpec::Player", inverse_of: :team, dependent: :nullify
  end

  class Player
    include Mongoid::Document

    store_in collection: "players"

    field :number
    belongs_to :team, class_name: "IdentityMapSpec::Team", inverse_of: :players, optional: true
  end

  class Account
    include Mongoid::Document

    store_in collection: "accounts"

    field :name
    field :balance, type: Integer
    field :labels, type: Array
  end

  class Club
    include Mongoid::Document

    store_in collection: "clubs"

    has_many :athletes, class_name: "IdentityMapSpec::Athlete"
  end

  # Its club does not know it as one of its athletes.
  class Athlete
    include Mongoid::Document

    store_in collection: "athletes"

    belongs_to :club, class_name: "IdentityMapSpec::Club", inverse_of: false
  end
end

RSpec.describe(MongoidMapper, "with_identity_map") {
  let(:customer_class) { IdentityMapSpec::Customer }
  let(:order_class) { IdentityMapSpec::Order }
  let(:city_class) { IdentityMapSpec::City }

  def read(a_document)
    a_document.class.find(a_document._id)
  end

  # The reads the block sends to the database for the documents of a class.
  def reads_of(a_class)
    reads = IdentityMapSpec::ReadsOfACollection.new(a_class.collection.name)
    Mongoid.default_client.subscribe(Mongo::Monitoring::COMMAND, reads)
    yield
    reads.count
  ensure
    Mongoid.default_client.unsubscribe(Mongo::Monitoring::COMMAND, reads)
  end

  describe("reading") {
    it("a document read through the has_one of its parent, then by its id, returns the instance Mongoid's proxy holds") {
      owner = IdentityMapSpec::Owner.create!
      stored_pet = IdentityMapSpec::Pet.create!(owner:)

      pet_of_the_owner, pet = MongoidMapper.with_identity_map {
        [IdentityMapSpec::Owner.find(owner._id).pet, read(stored_pet)]
      }

      expect(pet_of_the_owner._target).to be(pet)
    }

    [
      ["includes", ->(a_criteria, an_association) { a_criteria.includes(an_association) }],
      ["eager_load", ->(a_criteria, an_association) { a_criteria.eager_load(an_association) }],
    ].each { |a_preload, preloading|
      context("the associations of a document read in advance through #{a_preload}") {
        it("return, through a has_many, the instances of the children read earlier in the map") {
          customer = customer_class.create!(name: "Ana")
          stored_order = order_class.create!(customer:, total: 10)

          order, orders = MongoidMapper.with_identity_map {
            [read(stored_order), preloading.call(customer_class.where(_id: customer._id), :orders).first.orders.to_a]
          }

          expect(orders).to match([be(order)])
        }

        it("return, through a has_one, the instance of the child read earlier in the map") {
          owner = IdentityMapSpec::Owner.create!
          stored_pet = IdentityMapSpec::Pet.create!(owner:)

          pet, pet_of_the_owner = MongoidMapper.with_identity_map {
            [read(stored_pet), preloading.call(IdentityMapSpec::Owner.where(_id: owner._id), :pet).first.pet]
          }

          expect(pet_of_the_owner._target).to be(pet)
        }

        it("return, through a has_and_belongs_to_many, the instances of the documents read earlier in the map") {
          stored_song = IdentityMapSpec::Song.create!(_id: 1)
          playlist = IdentityMapSpec::Playlist.create!(songs: [stored_song])

          song, songs = MongoidMapper.with_identity_map {
            [read(stored_song), preloading.call(IdentityMapSpec::Playlist.where(_id: playlist._id), :songs).first.songs.to_a]
          }

          expect(songs).to match([be(song)])
        }

        it("keep in the has_many of a document read earlier a child the code built without saving it") {
          customer = customer_class.create!(name: "Ana")
          order_class.create!(customer:, total: 10)

          totals = MongoidMapper.with_identity_map {
            customer_read = read(customer)
            customer_read.orders.build(total: 3)
            preloading.call(customer_class.where(_id: customer._id), :orders).to_a
            customer_read.orders.map(&:total)
          }

          expect(totals).to eq([10, 3])
        }

        it("leave out of the has_many a child the code moved to another parent without saving it") {
          customer = customer_class.create!(name: "Ana")
          other_customer = customer_class.create!(name: "Eva")
          stored_order = order_class.create!(customer:, total: 10)

          totals = MongoidMapper.with_identity_map {
            read(customer).orders.to_a
            read(stored_order).customer = read(other_customer)
            order_class.create!(customer_id: customer._id, total: 20)
            preloading.call(customer_class.where(_id: customer._id), :orders).first.orders.map(&:total)
          }

          expect(totals).to eq([20])
        }
      }
    }

    it("the parent of a document through includes returns the instance of the parent read earlier in the map") {
      order = order_class.create!(customer: customer_class.create!(name: "Ana"))

      customer, customer_included = MongoidMapper.with_identity_map {
        [read(order.customer), order_class.includes(:customer).find(order._id).customer]
      }

      expect(customer_included).to be(customer)
    }

    context("a document stored before opening the map") {
      let!(:stored) { customer_class.create!(name: "Ana") }

      it("returns the same instance every time") {
        customer, customer_read_again = MongoidMapper.with_identity_map { [read(stored), read(stored)] }

        expect(customer_read_again).to be(customer)
      }

      it("returns the instance read earlier in the map to a block that finds the map open") {
        customer, customer_read_in_the_inner_block = MongoidMapper.with_identity_map {
          [read(stored), MongoidMapper.with_identity_map { read(stored) }]
        }

        expect(customer_read_in_the_inner_block).to be(customer)
      }

      it("returns another instance of the document read earlier in the map to a block that turns the map off") {
        customer, customer_read_with_the_map_off = MongoidMapper.with_identity_map {
          [read(stored), MongoidMapper.without_identity_map { read(stored) }]
        }

        expect(customer_read_with_the_map_off).to eq(stored)
        expect(customer_read_with_the_map_off).not_to be(customer)
      }

      it("returns the instance read earlier in the map once a block that turned the map off ends") {
        customer, customer_read_after_the_block = MongoidMapper.with_identity_map {
          customer = read(stored)
          MongoidMapper.without_identity_map { read(stored) }

          [customer, read(stored)]
        }

        expect(customer_read_after_the_block).to eq(stored)
        expect(customer_read_after_the_block).to be(customer)
      }

      it("from another thread returns a different instance than the one read in this thread") {
        customer, customer_read_in_another_thread = MongoidMapper.with_identity_map {
          [read(stored), Thread.new { read(stored) }.value]
        }

        expect(customer_read_in_another_thread).not_to be(customer)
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
      customer, customer_read = MongoidMapper.with_identity_map {
        customer = customer_class.new(name: "Ana")
        customer.save

        [customer, read(customer)]
      }

      expect(customer_read).to be(customer)
    }

    it("a document of a subclass through its base class returns the instance read through the subclass") {
      dog = IdentityMapSpec::Dog.create!(name: "Rex")

      animal_read, dog_read = MongoidMapper.with_identity_map {
        [IdentityMapSpec::Animal.find(dog._id), IdentityMapSpec::Dog.find(dog._id)]
      }

      expect(animal_read).to be(dog_read)
    }

    it("documents that embed documents without an identity of their own returns each one with its own") {
      first_delivery = IdentityMapSpec::Delivery.create!(package: { weight: 1 })
      second_delivery = IdentityMapSpec::Delivery.create!(package: { weight: 2 })

      weights = MongoidMapper.with_identity_map {
        [first_delivery, second_delivery].map { |a_delivery| read(a_delivery).package.weight }
      }

      expect(weights).to eq([1, 2])
    }

    it("two documents that each embed a document with the same id returns each one with the embedded document it stored") {
      the_same_id = BSON::ObjectId.new
      first_customer = customer_class.create!(name: "Ana", addresses: [{ _id: the_same_id, street: "Mitre" }])
      second_customer = customer_class.create!(name: "Eva", addresses: [{ _id: the_same_id, street: "Belgrano" }])

      streets = MongoidMapper.with_identity_map {
        [first_customer, second_customer].map { |a_customer| read(a_customer).addresses.first.street }
      }

      expect(streets).to eq(["Mitre", "Belgrano"])
    }
  }

  describe("a failed save") {
    context("of a stored document") {
      context("rejected by its validations") {
        let!(:stored) { customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }]) }
        let(:customer) { read(stored) }

        it("leaves it as stored") {
          expect {
            MongoidMapper.with_identity_map {
              customer.name = ""
              customer.save!
            }
          }.to raise_error(Mongoid::Errors::Validations)

          expect(customer.name).to eq("Ana")
        }

        it("without raising leaves it as stored") {
          MongoidMapper.with_identity_map {
            customer.name = ""
            customer.save
          }

          expect(customer.name).to eq("Ana")
        }

        it("leaves its embedded documents as stored") {
          expect {
            MongoidMapper.with_identity_map {
              customer.addresses.first.street = "Sarmiento"
              customer.name = ""
              customer.save!
            }
          }.to raise_error(Mongoid::Errors::Validations)

          expect(customer.addresses.first.street).to eq("Mitre")
        }

        it("keeps the embedded documents built on it and never saved") {
          MongoidMapper.with_identity_map {
            customer.addresses.build(street: "Belgrano")
            customer.name = ""
            customer.save
          }

          expect(customer.addresses.map(&:street)).to eq(["Mitre", "Belgrano"])
        }

        it("leaves it holding the same instance of each of its embedded documents") {
          stored_with_two = customer_class.create!(name: "Eva", addresses: [{ street: "Mitre" }, { street: "Belgrano" }])

          customer_with_two, addresses = MongoidMapper.with_identity_map {
            customer_with_two = read(stored_with_two)
            addresses = customer_with_two.addresses.to_a
            customer_with_two.name = ""
            customer_with_two.save

            [customer_with_two, addresses]
          }

          expect(customer_with_two.addresses.first).to be(addresses.first)
          expect(customer_with_two.addresses.last).to be(addresses.last)
        }

        context("of a class that runs code when a document is read") {
          let!(:stored_visit) { IdentityMapSpec::Visit.create!(name: "Ana") }

          it("leaves it as stored, running that code only for the read the code made") {
            IdentityMapSpec::Visit.reads.clear

            visit = MongoidMapper.with_identity_map {
              visit = read(stored_visit)
              visit.name = ""
              visit.save

              visit
            }

            expect([visit.name, IdentityMapSpec::Visit.reads]).to eq(["Ana", [stored_visit._id]])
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

    context("of an embedded document") {
      let(:address) { customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }]).addresses.first }

      it("leaves it as stored") {
        expect {
          MongoidMapper.with_identity_map { address.update!(street: "") }
        }.to raise_error(Mongoid::Errors::Validations)

        expect(address.street).to eq("Mitre")
      }
    }

    it("of a new document keeps the values assigned to it") {
      customer = customer_class.new(name: "")

      expect {
        MongoidMapper.with_identity_map {
          customer.phone = "555"
          customer.save!
        }
      }.to raise_error(Mongoid::Errors::Validations)

      expect(customer.phone).to eq("555")
    }
  }

  describe("deleting a document") {
    context("that has a parent") {
      let(:customer) { customer_class.create!(name: "Ana") }
      let!(:order) { order_class.create!(total: 10, customer:) }

      context("after the parent read its children") {
        it("leaves it out of the parent's children") {
          parent_orders = MongoidMapper.with_identity_map {
            parent = read(customer)
            parent.orders.to_a
            read(order).delete

            parent.orders.to_a
          }

          expect(parent_orders).to eq([])
        }
      }

      context("without reading the parent in the map") {
        it("removes it from the database") {
          MongoidMapper.with_identity_map { read(order).delete }

          expect(order_class.count).to eq(0)
        }
      }

      context("while the parent holds another child built and never saved") {
        it("leaves that child as the only one among the parent's children") {
          totals = MongoidMapper.with_identity_map {
            parent = read(customer)
            parent.orders.build(total: 20)
            read(order).delete

            parent.orders.map(&:total)
          }

          expect(totals).to eq([20])
        }
      }
    }

    context("held by another through a has_and_belongs_to_many") {
      context("after the other read the documents it relates to") {
        it("leaves it out of the documents the other relates to") {
          song = IdentityMapSpec::Song.create!
          playlist = IdentityMapSpec::Playlist.create!(songs: [song])

          playlist_songs = MongoidMapper.with_identity_map {
            playlist_read = read(playlist)
            playlist_read.songs.to_a
            read(song).delete

            playlist_read.songs.to_a
          }

          expect(playlist_songs).to eq([])
        }
      }

      context("while a third document, which does not hold the deleted one, has already read the documents it holds") {
        it("leaves the documents of that third one as it read them") {
          song = IdentityMapSpec::Song.create!
          missing_song = IdentityMapSpec::Song.create!
          IdentityMapSpec::Playlist.create!(songs: [song])
          other_playlist = IdentityMapSpec::Playlist.create!(songs: [missing_song])

          other_playlist_songs = MongoidMapper.with_identity_map {
            other_playlist_read = read(other_playlist)
            other_playlist_read.songs.to_a
            IdentityMapSpec::Song.collection.delete_one(_id: missing_song._id)
            read(song).delete

            other_playlist_read.songs.to_a
          }

          expect(other_playlist_songs).to eq([missing_song])
        }
      }
    }

    context("of another class, with the same id as a document a second document holds through a has_and_belongs_to_many") {
      context("after that second document read the documents it relates to") {
        it("does not make that second document read them again, so it still lists a document of the other class already removed from the database") {
          song = IdentityMapSpec::Song.create!(_id: 1)
          playlist = IdentityMapSpec::Playlist.create!(songs: [song])
          city = city_class.create!(_id: 1, name: "Rosario")

          playlist_songs = MongoidMapper.with_identity_map {
            playlist_read = read(playlist)
            playlist_read.songs.to_a
            IdentityMapSpec::Song.collection.delete_one(_id: song._id)
            read(city).delete

            playlist_read.songs.to_a
          }

          expect(playlist_songs).to eq([song])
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

  describe("saving a document under another parent") {
    let(:customer) { customer_class.create!(name: "Ana") }
    let(:other_customer) { customer_class.create!(name: "Eva") }
    let!(:order) { order_class.create!(total: 10, customer:) }

    context("when the previous parent had already read its children") {
      it("no longer lists the document among its children") {
        previous_customer_orders = MongoidMapper.with_identity_map {
          previous_customer = read(customer)
          previous_customer.orders.to_a
          read(order).update!(customer: read(other_customer))

          previous_customer.orders.to_a
        }

        expect(previous_customer_orders).to eq([])
      }
    }
  }

  describe("saving the child of a parent that read its has_one") {
    context("while the parent held no child") {
      it("makes the parent's has_one return the saved child") {
        owner = IdentityMapSpec::Owner.create!

        pet_name = MongoidMapper.with_identity_map {
          parent = read(owner)
          parent.pet
          IdentityMapSpec::Pet.create!(name: "Rex", owner_id: owner._id)

          parent.pet.name
        }

        expect(pet_name).to eq("Rex")
      }
    }
  }

  describe("saving a document that adds another to its has_and_belongs_to_many") {
    context("when the instance of the other was already read in the map") {
      it("adds the saved document to the ids the other holds") {
        course = IdentityMapSpec::Course.create!
        student = IdentityMapSpec::Student.create!

        student_course_ids = MongoidMapper.with_identity_map {
          student_read = read(student)
          course_read = read(course)
          course_read.student_ids = [student._id]
          course_read.save!

          student_read.course_ids
        }

        expect(student_course_ids).to eq([course._id])
      }
    }
  }

  describe("saving a child of a parent") {
    context("while another parent holds the children it read") {
      it("leaves that parent's children as it read them") {
        customer = customer_class.create!(name: "Ana")
        other_customer = customer_class.create!(name: "Eva")

        other_customer_orders = MongoidMapper.with_identity_map {
          other_parent = read(other_customer)
          other_parent.orders.to_a
          order_class.collection.insert_one(total: 30, customer_id: other_customer._id)
          order_class.create!(total: 10, customer: read(customer))

          other_parent.orders.to_a
        }

        expect(other_customer_orders).to eq([])
      }
    }
  }

  describe("saving a child of a parent that already read its children") {
    context("while the parent holds another child built and never saved") {
      it("lists that child together with the saved one among the parent's children") {
        customer = customer_class.create!(name: "Ana")

        totals = MongoidMapper.with_identity_map {
          parent = read(customer)
          parent.orders.to_a
          parent.orders.build(total: 20)
          order_class.create!(total: 10, customer: parent)

          parent.orders.map(&:total)
        }

        expect(totals).to contain_exactly(10, 20)
      }
    }

    context("with a change in the field the parent sorts its children by") {
      it("lists the children sorted by the new value of that field") {
        blog = IdentityMapSpec::Blog.create!
        IdentityMapSpec::Post.create!(blog:, rank: 2)
        post = IdentityMapSpec::Post.create!(blog:, rank: 1)

        ranks = MongoidMapper.with_identity_map {
          parent = read(blog)
          parent.posts.to_a
          read(post).update!(rank: 3)

          parent.posts.map(&:rank)
        }

        expect(ranks).to eq([3, 2])
      }
    }

    context("when the child's belongs_to declares no inverse, although the parent holds its children through a has_many") {
      it("lists the saved child among the parent's children") {
        club = IdentityMapSpec::Club.create!

        club_athletes, athlete = MongoidMapper.with_identity_map {
          parent = read(club)
          parent.athletes.to_a
          athlete = IdentityMapSpec::Athlete.create!(club: parent)

          [parent.athletes.to_a, athlete]
        }

        expect(club_athletes).to eq([athlete])
      }
    }
  }

  describe("destroying a parent") {
    context("that leaves its children without a parent") {
      it("also leaves without it the instances of its children already read in the map") {
        team = IdentityMapSpec::Team.create!
        player = IdentityMapSpec::Player.create!(team:)

        player_read = MongoidMapper.with_identity_map {
          player_read = read(player)
          read(team).destroy

          player_read
        }

        expect(player_read.team_id).to be_nil
      }
    }
  }

  describe("deleting by query") {
    let!(:stored) { customer_class.create!(name: "Ana") }

    it("marks as deleted the instances it matches") {
      customer = MongoidMapper.with_identity_map {
        customer = read(stored)
        customer_class.where(name: "Ana").delete_all

        customer
      }

      expect(customer).to be_destroyed
    }

    it("leaves alone the instances it does not match") {
      other = customer_class.create!(name: "Eva")

      other_read = MongoidMapper.with_identity_map {
        customer_class.all.to_a
        customer_class.where(name: "Ana").delete_all

        read(other)
      }

      expect(other_read).not_to be_destroyed
    }

    it("leaves the deleted documents out of the children their parents already read") {
      order_class.create!(total: 10, customer: stored)

      customer_orders = MongoidMapper.with_identity_map {
        customer = read(stored)
        customer.orders.to_a
        order_class.where(customer_id: customer._id).delete

        customer.orders.to_a
      }

      expect(customer_orders).to eq([])
    }

    it("leaves the deleted document out of the has_one its parent already read") {
      owner = IdentityMapSpec::Owner.create!
      pet = IdentityMapSpec::Pet.create!(name: "Toby", owner: owner)

      owner_pets = MongoidMapper.with_identity_map {
        owner_read = read(owner)
        owner_read.pet
        IdentityMapSpec::Pet.where(_id: pet._id).delete

        [owner_read.pet].compact
      }

      expect(owner_pets).to eq([])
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

    context("through a modifier method of the query, such as set") {
      it("updates the instance of the document it matches in the map") {
        customer = customer_class.create!(name: "Ana")

        customer_class.where(_id: customer._id).set(phone: "555")

        expect(customer.phone).to eq("555")
      }
    }

    [
      ["set", ->(a_query) { a_query.set(name: "Eva") }, { "name" => "Eva", "balance" => 6, "labels" => ["a", "b"] }],
      ["unset", ->(a_query) { a_query.unset(:name) }, { "balance" => 6, "labels" => ["a", "b"] }],
      ["inc", ->(a_query) { a_query.inc(balance: 1) }, { "name" => "Ana", "balance" => 7, "labels" => ["a", "b"] }],
      ["mul", ->(a_query) { a_query.mul(balance: 2) }, { "name" => "Ana", "balance" => 12, "labels" => ["a", "b"] }],
      [
        "set_max",
        ->(a_query) { a_query.set_max(balance: 9) },
        { "name" => "Ana", "balance" => 9, "labels" => ["a", "b"] },
      ],
      [
        "set_min",
        ->(a_query) { a_query.set_min(balance: 2) },
        { "name" => "Ana", "balance" => 2, "labels" => ["a", "b"] },
      ],
      [
        "clamp_lower_bound",
        ->(a_query) { a_query.clamp_lower_bound(balance: 9) },
        { "name" => "Ana", "balance" => 9, "labels" => ["a", "b"] },
      ],
      [
        "clamp_upper_bound",
        ->(a_query) { a_query.clamp_upper_bound(balance: 2) },
        { "name" => "Ana", "balance" => 2, "labels" => ["a", "b"] },
      ],
      [
        "bit",
        ->(a_query) { a_query.bit(balance: { and: 3 }) },
        { "name" => "Ana", "balance" => 2, "labels" => ["a", "b"] },
      ],
      [
        "push",
        ->(a_query) { a_query.push(labels: "c") },
        { "name" => "Ana", "balance" => 6, "labels" => ["a", "b", "c"] },
      ],
      [
        "push_all",
        ->(a_query) { a_query.push_all(labels: ["c", "d"]) },
        { "name" => "Ana", "balance" => 6, "labels" => ["a", "b", "c", "d"] },
      ],
      ["pull", ->(a_query) { a_query.pull(labels: "a") }, { "name" => "Ana", "balance" => 6, "labels" => ["b"] }],
      [
        "pull_all",
        ->(a_query) { a_query.pull_all(labels: ["a", "b"]) },
        { "name" => "Ana", "balance" => 6, "labels" => [] },
      ],
      [
        "add_to_set",
        ->(a_query) { a_query.add_to_set(labels: "c") },
        { "name" => "Ana", "balance" => 6, "labels" => ["a", "b", "c"] },
      ],
      [
        "add_each_to_set",
        ->(a_query) { a_query.add_each_to_set(labels: ["b", "c"]) },
        { "name" => "Ana", "balance" => 6, "labels" => ["a", "b", "c"] },
      ],
      ["pop", ->(a_query) { a_query.pop(labels: 1) }, { "name" => "Ana", "balance" => 6, "labels" => ["a"] }],
      [
        "rename",
        ->(a_query) { a_query.rename(name: :nickname) },
        { "nickname" => "Ana", "balance" => 6, "labels" => ["a", "b"] },
      ],
      [
        "update",
        ->(a_query) { a_query.update("$set" => { name: "Eva" }) },
        { "name" => "Eva", "balance" => 6, "labels" => ["a", "b"] },
      ],
      [
        "update_all",
        ->(a_query) { a_query.update_all("$set" => { name: "Eva" }) },
        { "name" => "Eva", "balance" => 6, "labels" => ["a", "b"] },
      ],
    ].each { |a_method, a_write, the_fields_after_the_write|
      it("through #{a_method} leaves the instance of the document it matches in the map with the fields the write stored") {
        account = IdentityMapSpec::Account.create!(name: "Ana", balance: 6, labels: ["a", "b"])

        a_write.call(IdentityMapSpec::Account.where(_id: account._id))

        expect(account.attributes.except("_id")).to eq(the_fields_after_the_write)
      }
    }

    context("of a document whose instance has an unsaved change") {
      let(:customer) { customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }]) }

      context("in a field other than the one the query updates") {
        it("keeps the change in the instance, together with the update") {
          customer.name = "Eva"

          customer_class.where(_id: customer._id).update_all("$set" => { phone: "555" })

          expect(customer.attributes.slice("name", "phone")).to eq({ "name" => "Eva", "phone" => "555" })
        }
      }

      context("in the field the query updates") {
        it("keeps the unsaved value in the instance") {
          customer.name = "Eva"

          customer_class.where(_id: customer._id).set(name: "Lia")

          expect(customer.name).to eq("Eva")
        }

        context("when the code then sets the field back to the value it had when read") {
          it("stores that value when the document is saved, over the one the query stored") {
            customer.name = "Eva"
            customer_class.where(_id: customer._id).set(name: "Lia")

            customer.name = "Ana"
            customer.save!

            expect(MongoidMapper.without_identity_map { read(customer).name }).to eq("Ana")
          }
        }
      }

      context("in one of its embedded documents") {
        it("keeps the change in that document") {
          customer.addresses.first.street = "Sarmiento"

          customer_class.where(_id: customer._id).update_all("$set" => { phone: "555" })

          expect(customer.addresses.first.street).to eq("Sarmiento")
        }

        it("leaves the other embedded documents as stored") {
          customer_with_two_addresses = customer_class.create!(
            name: "Ana",
            addresses: [{ street: "Mitre" }, { street: "Belgrano" }],
          )
          customer_with_two_addresses.addresses.first.street = "Sarmiento"

          customer_class.where(_id: customer_with_two_addresses._id).update_all("$set" => { phone: "555" })

          expect(customer_with_two_addresses.addresses.map(&:street)).to eq(["Sarmiento", "Belgrano"])
        }
      }
    }

    context("of a parent that had already read its children, one of which another process moved to another parent") {
      it("leaves that child out of the parent's children") {
        customer = customer_class.create!(name: "Ana")
        other_customer = customer_class.create!(name: "Eva")
        order = order_class.create!(total: 10, customer:)
        customer.orders.to_a
        order_class.collection.update_one({ _id: order._id }, { "$set" => { customer_id: other_customer._id } })

        customer_class.where(_id: customer._id).set(phone: "555")

        expect(customer.orders.to_a).to eq([])
      }
    }

    context("of a parent that had already read its has_one, whose child another process moved to another parent") {
      it("is left without a child") {
        owner = IdentityMapSpec::Owner.create!
        other_owner = IdentityMapSpec::Owner.create!
        pet = IdentityMapSpec::Pet.create!(name: "Toby", owner:)
        owner.pet
        IdentityMapSpec::Pet.collection.update_one({ _id: pet._id }, { "$set" => { owner_id: other_owner._id } })

        IdentityMapSpec::Owner.where(_id: owner._id).set(visits: 1)

        expect([owner.pet].compact).to eq([])
      }
    }

    context("of a document whose embedded document the code already holds") {
      it("leaves the document holding that same instance of the embedded document") {
        customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
        address = customer.addresses.first

        customer_class.where(_id: customer._id).set(phone: "555")

        expect(customer.addresses.first).to be(address)
      }

      context("through push") {
        it("leaves the document holding that same instance, followed by the pushed one") {
          customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
          address = customer.addresses.first

          customer_class.where(_id: customer._id).push(addresses: { _id: BSON::ObjectId.new, street: "Belgrano" })

          expect(customer.addresses.first).to be(address)
          expect(customer.addresses.map(&:street)).to eq(["Mitre", "Belgrano"])
        }

        it("lists the pushed address after the first one in the document's attributes") {
          customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
          customer.addresses.first

          customer_class.where(_id: customer._id).push(addresses: { _id: BSON::ObjectId.new, street: "Belgrano" })

          expect(customer.attributes["addresses"].map { |an_address| an_address["street"] }).to eq(["Mitre", "Belgrano"])
        }

        it("leaves the pushed address with the customer instance the code holds as its customer") {
          customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
          customer.addresses.first

          customer_class.where(_id: customer._id).push(addresses: { _id: BSON::ObjectId.new, street: "Belgrano" })
          customer.addresses.find { |an_address| an_address.street == "Belgrano" }.customer.name = "Eva"

          expect(customer.name).to eq("Eva")
        }

        it("stores a change the code then makes to the pushed one when the document is saved") {
          customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
          customer.addresses.first
          customer_class.where(_id: customer._id).push(addresses: { _id: BSON::ObjectId.new, street: "Belgrano" })

          customer.addresses.last.street = "Sarmiento"
          customer.save!

          expect(MongoidMapper.without_identity_map { read(customer).addresses.map(&:street) })
            .to eq(["Mitre", "Sarmiento"])
        }
      }

      context("through pull of another embedded document") {
        it("leaves the document holding that same instance alone") {
          customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }, { street: "Belgrano" }])
          address = customer.addresses.last

          customer_class.where(_id: customer._id).pull(addresses: { street: "Mitre" })

          expect(customer.addresses.to_a).to eq([address])
          expect(customer.addresses.first).to be(address)
        }

        it("stores a change the code then makes to the embedded document that remains when the document is saved") {
          customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }, { street: "Belgrano" }])
          address = customer.addresses.last
          customer_class.where(_id: customer._id).pull(addresses: { street: "Mitre" })

          address.street = "Sarmiento"
          customer.save!

          expect(MongoidMapper.without_identity_map { read(customer).addresses.map(&:street) }).to eq(["Sarmiento"])
        }
      }

      it("shows in the document's attributes a change the code then makes to that embedded document") {
        customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
        address = customer.addresses.first
        customer_class.where(_id: customer._id).set(phone: "555")

        address.street = "Belgrano"

        expect(customer.attributes["addresses"].map { |an_address| an_address["street"] }).to eq(["Belgrano"])
      }

      it("stores a change the code then makes to that embedded document when the document is saved") {
        customer = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
        address = customer.addresses.first
        customer_class.where(_id: customer._id).set(phone: "555")

        address.street = "Belgrano"
        customer.save!

        expect(MongoidMapper.without_identity_map { read(customer).addresses.map(&:street) }).to eq(["Belgrano"])
      }
    }

    context("of a document whose embeds_many sorts its embedded documents") {
      it("stores a change the code then makes to one of them at the position where it was stored, not where the sort lists it, when the document is saved") {
        shelf = IdentityMapSpec::Shelf.create!(slots: [{ name: "Zeta" }, { name: "Alfa" }])
        alfa = shelf.slots.first
        IdentityMapSpec::Shelf.where(_id: shelf._id).set(label: "x")

        alfa.name = "Beta"
        shelf.save!

        expect(IdentityMapSpec::Shelf.collection.find(_id: shelf._id).first["slots"].map { |a_slot| a_slot["name"] })
          .to eq(["Zeta", "Beta"])
      }

      it("leaves the document listing them sorted by name") {
        shelf = IdentityMapSpec::Shelf.create!(slots: [{ name: "Zeta" }, { name: "Alfa" }])
        shelf.slots.first

        IdentityMapSpec::Shelf.where(_id: shelf._id).set(label: "x")

        expect(shelf.slots.map(&:name)).to eq(["Alfa", "Zeta"])
      }
    }

    context("of a document whose embeds_many holds documents without an identity of their own") {
      it("leaves the document holding the same instance of each of them, with its weight") {
        shelf = IdentityMapSpec::Shelf.create!(packages: [{ weight: 1 }, { weight: 2 }])
        first_package, second_package = shelf.packages.to_a

        IdentityMapSpec::Shelf.where(_id: shelf._id).set(label: "x")

        expect(shelf.packages.to_a).to eq([first_package, second_package])
        expect(shelf.packages.first).to be(first_package)
        expect(shelf.packages.last).to be(second_package)
        expect(shelf.packages.map(&:weight)).to eq([1, 2])
      }

      context("when the query pushes one while the document holds another built and never saved") {
        it("leaves the one built and never saved after the stored ones") {
          shelf = IdentityMapSpec::Shelf.create!(packages: [{ weight: 1 }])
          shelf.packages.build(weight: 3)

          IdentityMapSpec::Shelf.where(_id: shelf._id).push(packages: { weight: 2 })

          expect(shelf.packages.map(&:weight)).to eq([1, 2, 3])
        }
      }

      context("when one of them has a change the code has not saved") {
        it("leaves the document holding that same instance, with the change") {
          shelf = IdentityMapSpec::Shelf.create!(packages: [{ weight: 1 }])
          package = shelf.packages.first
          package.weight = 5

          IdentityMapSpec::Shelf.where(_id: shelf._id).set(label: "x")

          expect(shelf.packages.first).to be(package)
          expect(package.weight).to eq(5)
        }
      }

      context("when the query removes the first one") {
        it("lists only the remaining one, as the same instance, and leaves the removed one the code holds with the weight it had") {
          shelf = IdentityMapSpec::Shelf.create!(packages: [{ weight: 1 }, { weight: 2 }])
          first_package, second_package = shelf.packages.to_a

          IdentityMapSpec::Shelf.where(_id: shelf._id).pop(packages: -1)

          expect([first_package.weight, shelf.packages.to_a]).to eq([1, [second_package]])
          expect(shelf.packages.first).to be(second_package)
        }
      }
    }

    context("of a document whose embeds_many holds two embedded documents stored with the same identity") {
      it("leaves the document holding both, each with its weight") {
        stored = MongoidMapper.without_identity_map { IdentityMapSpec::Shelf.create! }
        IdentityMapSpec::Shelf.collection.update_one(
          { _id: stored._id },
          { "$set" => { packages: [{ _id: 7, weight: 1 }, { _id: 7, weight: 2 }] } },
        )
        shelf = read(stored)
        shelf.packages.to_a

        IdentityMapSpec::Shelf.where(_id: shelf._id).set(label: "x")

        expect(shelf.packages.map(&:weight)).to eq([1, 2])
      }
    }

    context("of a document whose embeds_one the code already read") {
      it("leaves the document holding that same instance of the embedded document, with the value the write stored") {
        delivery = IdentityMapSpec::Delivery.create!(package: { weight: 1 })
        package = delivery.package

        IdentityMapSpec::Delivery.where(_id: delivery._id).set("package.weight" => 2)

        expect(delivery.package).to be(package)
        expect(package.weight).to eq(2)
      }

      context("when the query removes the embedded document") {
        it("leaves the document without it") {
          delivery = IdentityMapSpec::Delivery.create!(package: { weight: 1 })
          delivery.package

          IdentityMapSpec::Delivery.where(_id: delivery._id).unset(:package)

          expect([delivery.package].compact).to eq([])
        }
      }

      context("when the query stores an embedded document where there was none") {
        it("leaves the document holding it, with the value the query stored") {
          delivery = IdentityMapSpec::Delivery.create!
          delivery.package

          IdentityMapSpec::Delivery.where(_id: delivery._id).set(package: { weight: 3 })

          expect(delivery.package.weight).to eq(3)
        }
      }
    }

    context("that moves to another parent a child never read in the map") {
      context("when the new parent had already read its children") {
        it("includes the child among them") {
          customer = customer_class.create!(name: "Ana")
          other_customer = customer_class.create!(name: "Eva")
          order = MongoidMapper.without_identity_map { order_class.create!(total: 10, customer_id: customer._id) }
          other_customer.orders.to_a

          order_class.where(_id: order._id).update_all("$set" => { customer_id: other_customer._id })

          expect(other_customer.orders.map(&:_id)).to eq([order._id])
        }
      }
    }

    context("that moves a child to another parent") {
      let(:customer) { customer_class.create!(name: "Ana") }
      let(:other_customer) { customer_class.create!(name: "Eva") }
      let!(:order) { order_class.create!(total: 10, customer:) }

      context("when the previous parent had already read its children") {
        it("leaves the child out of them") {
          customer.orders.to_a

          order_class.where(_id: order._id).update_all("$set" => { customer_id: other_customer._id })

          expect(customer.orders.to_a).to eq([])
        }
      }

      context("when the new parent had already read its children") {
        it("includes the child among them") {
          other_customer.orders.to_a

          order_class.where(_id: order._id).update_all("$set" => { customer_id: other_customer._id })

          expect(other_customer.orders.to_a).to eq([order])
        }
      }
    }

    context("of all the documents it matches") {
      it("updates each instance in the map") {
        customer = customer_class.create!(name: "Ana")
        other_customer = customer_class.create!(name: "Bea")

        customer_class.where(:_id.in => [customer._id, other_customer._id]).update_all("$set" => { phone: "555" })

        expect([customer.phone, other_customer.phone]).to eq(["555", "555"])
      }
    }

    context("through update, which writes only the first of the documents it matches") {
      context("of a query sorted the other way, which MongoDB ignores in an update") {
        it("leaves in the instance of the first stored document the value the update wrote") {
          first_customer = customer_class.create!(name: "Ana", phone: "1")
          second_customer = customer_class.create!(name: "Ana", phone: "2")

          customer_class.where(name: "Ana").order_by(_id: -1).update("$set" => { phone: "555" })

          expect([first_customer.phone, second_customer.phone]).to eq(["555", "2"])
        }
      }

      context("when the transaction it is in is rolled back") {
        it("leaves the other document it matched with the unsaved change the code made to it") {
          customer_class.create!(name: "Ana", phone: "1")
          second_customer = customer_class.create!(name: "Ana", phone: "2")
          second_customer.phone = "9"

          Mongoid.transaction {
            customer_class.where(name: "Ana").update("$set" => { name: "Eva" })
            raise Mongoid::Errors::Rollback
          }

          expect(second_customer.phone).to eq("9")
        }
      }
    }
  }

  describe("writing a document through one of its atomic operations, such as set, that moves it to another parent") {
    context("when the previous parent had already read its children") {
      it("leaves the document out of them") {
        customer = customer_class.create!(name: "Ana")
        other_customer = customer_class.create!(name: "Eva")
        order = order_class.create!(total: 10, customer:)

        previous_customer_orders = MongoidMapper.with_identity_map {
          previous_customer = read(customer)
          previous_customer.orders.to_a
          read(order).set(customer_id: other_customer._id)

          previous_customer.orders.to_a
        }

        expect(previous_customer_orders).to eq([])
      }
    }
  }

  describe("removing a document from the has_and_belongs_to_many of another") {
    context("when the removed one had already read the documents it relates to") {
      it("leaves the other out of them") {
        student = IdentityMapSpec::Student.create!
        course = IdentityMapSpec::Course.create!(students: [student])

        student_courses = MongoidMapper.with_identity_map {
          student_read = read(student)
          student_read.courses.to_a
          read(course).students.delete(student_read)

          student_read.courses.to_a
        }

        expect(student_courses).to eq([])
      }

      context("and it is removed through delete_one") {
        it("leaves the other out of the documents it relates to") {
          student = IdentityMapSpec::Student.create!
          course = IdentityMapSpec::Course.create!(students: [student])

          student_courses = MongoidMapper.with_identity_map {
            student_read = read(student)
            student_read.courses.to_a
            read(course).students.delete_one(student_read)

            student_read.courses.to_a
          }

          expect(student_courses).to eq([])
        }
      }
    }
  }

  describe("adding several new children at once to the has_many of a parent") {
    it("makes later reads of each of them return the instance that was added") {
      customer = customer_class.create!(name: "Ana")

      orders, orders_read = MongoidMapper.with_identity_map {
        orders = [order_class.new(total: 10), order_class.new(total: 20)]
        read(customer).orders.push(*orders)

        [orders, orders.map { |an_order| read(an_order) }]
      }

      expect(orders_read).to match([be(orders.first), be(orders.last)])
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

    it("once it ends leaves a saved document still holding its never saved parent") {
      never_saved_customer = customer_class.new(name: "Bea")
      order = order_class.create!(total: 10, customer: never_saved_customer)

      Mongoid.transaction { customer.update!(name: "Eva") }

      expect(order.customer).to eq(never_saved_customer)
    }

    it("that was committed leaves as deleted the documents it deleted") {
      Mongoid.transaction { customer.delete }

      expect(customer).to be_destroyed
    }

    context("that saved a change to an embedded document without an identity of its own, then updated its document by query, and was committed") {
      it("leaves the document holding the same instance of that embedded document") {
        shelf = IdentityMapSpec::Shelf.create!(parcels: [{ weight: 1 }, { weight: 2 }])
        second_parcel = shelf.parcels.last

        Mongoid.transaction {
          second_parcel.weight = 20
          shelf.save!
          IdentityMapSpec::Shelf.where(_id: shelf._id).set(label: "x")
        }

        expect(shelf.parcels.last).to be(second_parcel)
      }
    }

    context("that saved a change to an embedded document without an identity of its own, then removed by query the one before it") {
      it("leaves the document holding the same instance of the embedded document it changed") {
        shelf = IdentityMapSpec::Shelf.create!(parcels: [{ weight: 1 }, { weight: 2 }])
        second_parcel = shelf.parcels.last

        Mongoid.transaction {
          second_parcel.weight = 20
          shelf.save!
          IdentityMapSpec::Shelf.where(_id: shelf._id).pull(parcels: { weight: 1 })
        }

        expect(shelf.parcels.first).to be(second_parcel)
      }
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

      [
        ["assigned another list of embedded documents to", ->(a_customer) { a_customer.addresses = [IdentityMapSpec::Address.new(street: "Sarmiento")] }],
        ["cleared the embedded documents of", ->(a_customer) { a_customer.addresses.clear }],
        ["deleted all the embedded documents of", ->(a_customer) { a_customer.addresses.delete_all }],
        [
          "added several embedded documents at once to",
          ->(a_customer) { a_customer.addresses.concat(["Sarmiento", "Rivadavia"].map { |a_street| IdentityMapSpec::Address.new(street: a_street) }) },
        ],
      ].each { |a_write, writing|
        it("leaves the document it #{a_write} holding the embedded documents it has stored") {
          customer.addresses.create!(street: "Mitre")

          Mongoid.transaction {
            writing.call(customer)
            raise Mongoid::Errors::Rollback
          }

          expect(customer.addresses.map(&:street)).to eq(["Mitre"])
        }
      }

      it("puts an embedded document it destroyed back in its position among its document's embedded documents, as the same instance") {
        customer.addresses.create!(street: "Mitre")
        address = customer.addresses.create!(street: "Belgrano")
        customer.addresses.create!(street: "Sarmiento")

        Mongoid.transaction {
          address.destroy
          raise Mongoid::Errors::Rollback
        }

        expect(customer.addresses.map(&:street)).to eq(["Mitre", "Belgrano", "Sarmiento"])
        expect(customer.addresses.to_a[1]).to be(address)
      }

      it("shows in the attributes of the document that embeds it a change the code then makes to an embedded document it restored") {
        address = customer.addresses.create!(street: "Mitre")
        Mongoid.transaction {
          address.update!(street: "Sarmiento")
          raise Mongoid::Errors::Rollback
        }

        address.street = "Belgrano"

        expect(customer.attributes["addresses"].map { |an_address| an_address["street"] }).to eq(["Belgrano"])
      }

      it("restores the documents its queries updated") {
        Mongoid.transaction {
          customer_class.where(_id: customer._id).update_all("$set" => { name: "Eva" })
          raise Mongoid::Errors::Rollback
        }

        expect(customer.name).to eq("Ana")
      }

      context("while a document it wrote holds a child built and never saved") {
        it("keeps that child in the document it restores") {
          order = customer.orders.build(total: 10)

          Mongoid.transaction {
            customer.set(phone: "555")
            raise Mongoid::Errors::Rollback
          }

          expect(customer.orders.to_a).to eq([order])
        }
      }

      context("after a query in it set a field in which a document had an unsaved change") {
        it("stores, when the code sets the field to the value the query gave it and saves, that value") {
          customer.name = "Eva"
          Mongoid.transaction {
            customer_class.where(_id: customer._id).set(name: "Lia")
            raise Mongoid::Errors::Rollback
          }

          customer.name = "Lia"
          customer.save!

          expect(MongoidMapper.without_identity_map { read(customer).name }).to eq("Lia")
        }
      }

      context("while a document it wrote holds an embedded document built and never saved") {
        it("keeps that embedded document in the document it restores") {
          customer.addresses.build(street: "Belgrano")

          Mongoid.transaction {
            customer.set(phone: "555")
            raise Mongoid::Errors::Rollback
          }

          expect(customer.addresses.map(&:street)).to eq(["Belgrano"])
        }
      }

      it("leaves a document it deleted, once restored, holding the same instance of each of its embedded documents") {
        first_address = customer.addresses.create!(street: "Mitre")
        second_address = customer.addresses.create!(street: "Belgrano")

        Mongoid.transaction {
          customer.delete
          raise Mongoid::Errors::Rollback
        }

        expect(customer.addresses.first).to be(first_address)
        expect(customer.addresses.last).to be(second_address)
      }

      it("leaves a document it restores holding the same instance of each of its embedded documents") {
        first_address = customer.addresses.create!(street: "Mitre")
        second_address = customer.addresses.create!(street: "Belgrano")

        Mongoid.transaction {
          customer.set(phone: "555")
          raise Mongoid::Errors::Rollback
        }

        expect(customer.addresses.first).to be(first_address)
        expect(customer.addresses.last).to be(second_address)
      }

      context("after it saved a change to an embedded document without an identity of its own") {
        it("leaves the document holding the same instance of that embedded document, with the weight it had stored") {
          shelf = IdentityMapSpec::Shelf.create!(parcels: [{ weight: 1 }, { weight: 2 }])
          second_parcel = shelf.parcels.last

          Mongoid.transaction {
            second_parcel.weight = 20
            shelf.save!
            raise Mongoid::Errors::Rollback
          }

          expect(shelf.parcels.last).to be(second_parcel)
          expect(second_parcel.weight).to eq(2)
        }
      }

      context("after it saved two successive changes to an embedded document without an identity of its own") {
        it("leaves the document holding the same instance of that embedded document, with the weight it had stored") {
          shelf = IdentityMapSpec::Shelf.create!(parcels: [{ weight: 1 }, { weight: 2 }])
          second_parcel = shelf.parcels.last

          Mongoid.transaction {
            second_parcel.weight = 20
            shelf.save!
            second_parcel.weight = 30
            shelf.save!
            raise Mongoid::Errors::Rollback
          }

          expect(shelf.parcels.last).to be(second_parcel)
          expect(second_parcel.weight).to eq(2)
        }
      }

      context("after it wrote an embedded document without an identity of its own through an atomic operation") {
        it("leaves the document holding the same instance of that embedded document, with the weight it had stored") {
          shelf = IdentityMapSpec::Shelf.create!(parcels: [{ weight: 1 }, { weight: 2 }])
          second_parcel = shelf.parcels.last

          Mongoid.transaction {
            second_parcel.inc(weight: 10)
            raise Mongoid::Errors::Rollback
          }

          expect(shelf.parcels.last).to be(second_parcel)
          expect(second_parcel.weight).to eq(2)
        }

        it("keeps that instance when the transaction also removed by query the one before it") {
          shelf = IdentityMapSpec::Shelf.create!(parcels: [{ weight: 1 }, { weight: 2 }])
          second_parcel = shelf.parcels.last

          Mongoid.transaction {
            second_parcel.inc(weight: 10)
            IdentityMapSpec::Shelf.where(_id: shelf._id).pull(parcels: { weight: 1 })
            raise Mongoid::Errors::Rollback
          }

          expect(shelf.parcels.last).to be(second_parcel)
        }
      }

      context("after it saved a change to an embedded document without an identity of its own that is stored without its seal") {
        it("leaves that embedded document with the seal its class computed when the code read it") {
          stored = MongoidMapper.without_identity_map { IdentityMapSpec::Shelf.create! }
          IdentityMapSpec::Shelf.collection.update_one({ _id: stored._id }, { "$set" => { parcels: [{ weight: 1 }] } })
          shelf = read(stored)
          parcel = shelf.parcels.first
          seal_read = parcel.seal

          Mongoid.transaction {
            parcel.weight = 5
            shelf.save!
            raise Mongoid::Errors::Rollback
          }

          expect(parcel.seal).to eq(seal_read)
        }
      }

      it("restores the documents it wrote through their atomic operations, such as inc") {
        account = IdentityMapSpec::Account.create!(name: "Ana", balance: 6)

        Mongoid.transaction {
          account.inc(balance: 1)
          raise Mongoid::Errors::Rollback
        }

        expect(account.balance).to eq(6)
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

  describe("reading a document that embeds a copy of another document, with its identity") {
    it("returns the other document as stored, apart from the copy") {
      rex = IdentityMapSpec::Animal.create!(name: "Rex")
      kennel = IdentityMapSpec::Kennel.create!(mascot: { _id: rex._id, name: "Rex as a puppy" })

      names = MongoidMapper.with_identity_map {
        mascot = read(kennel).mascot

        [mascot.name, read(rex).name]
      }

      expect(names).to eq(["Rex as a puppy", "Rex"])
    }
  }

  describe("saving another instance of a document read in the map") {
    around { |an_example| MongoidMapper.with_identity_map { an_example.run } }

    it("leaves later reads returning the instance read, with the name the other instance saved and its own unsaved phone") {
      stored = customer_class.create!(name: "Ana", phone: "1")
      customer = read(stored)
      customer.phone = "2"

      MongoidMapper.without_identity_map { read(stored) }.update!(name: "Eva")

      expect(read(stored)).to be(customer)
      expect([customer.name, customer.phone]).to eq(["Eva", "2"])
    }

    context("inside a transaction that is rolled back") {
      it("leaves the instance read with the name it had stored") {
        stored = customer_class.create!(name: "Ana")
        customer = read(stored)
        other_instance = MongoidMapper.without_identity_map { read(stored) }

        Mongoid.transaction {
          other_instance.update!(name: "Eva")
          raise Mongoid::Errors::Rollback
        }

        expect(customer.name).to eq("Ana")
      }
    }
  }

  describe("writing, through an atomic operation such as set, to an instance read without the map of a document read in the map") {
    around { |an_example| MongoidMapper.with_identity_map { an_example.run } }

    it("leaves an embedded document of the instance read with the street the other instance wrote to it") {
      stored = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
      customer = read(stored)

      MongoidMapper.without_identity_map { read(stored) }.addresses.first.set(street: "Belgrano")

      expect(customer.addresses.first.street).to eq("Belgrano")
    }

    [
      ["assigns another list of embedded documents", ->(an_instance) { an_instance.addresses = [IdentityMapSpec::Address.new(street: "Sarmiento")] }, ["Sarmiento"]],
      ["clears the embedded documents", ->(an_instance) { an_instance.addresses.clear }, []],
      ["deletes all the embedded documents", ->(an_instance) { an_instance.addresses.delete_all }, []],
      [
        "adds several embedded documents at once",
        ->(an_instance) { an_instance.addresses.concat(["Sarmiento", "Rivadavia"].map { |a_street| IdentityMapSpec::Address.new(street: a_street) }) },
        ["Mitre", "Sarmiento", "Rivadavia"],
      ],
    ].each { |a_write, writing, the_streets_stored|
      it("leaves the instance read holding the embedded documents stored when the other instance #{a_write}") {
        stored = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
        customer = read(stored)
        customer.addresses.to_a

        writing.call(MongoidMapper.without_identity_map { read(stored) })

        expect(customer.addresses.map(&:street)).to eq(the_streets_stored)
      }
    }

    context("to one of its embedded documents, inside a transaction that is rolled back") {
      it("leaves the embedded document of the instance read with the street it had stored") {
        stored = customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }])
        customer = read(stored)
        other_instance = MongoidMapper.without_identity_map { read(stored) }

        Mongoid.transaction {
          other_instance.addresses.first.set(street: "Belgrano")
          raise Mongoid::Errors::Rollback
        }

        expect(customer.addresses.first.street).to eq("Mitre")
      }
    }

    it("leaves the instance read with the name the other instance wrote") {
      stored = customer_class.create!(name: "Ana")
      customer = read(stored)

      MongoidMapper.without_identity_map { read(stored) }.set(name: "Eva")

      expect(customer.name).to eq("Eva")
    }
  }

  describe("writing through an atomic operation of the instance the map holds") {
    around { |an_example| MongoidMapper.with_identity_map { an_example.run } }

    let!(:stored) { customer_class.create!(name: "Ana") }

    it("does not read the document again") {
      customer = read(stored)

      expect(reads_of(customer_class) { customer.set(name: "Eva") }).to eq(0)
    }
  }

  describe("a transaction inside another") {
    around { |an_example| MongoidMapper.with_identity_map { an_example.run } }

    it("raises Mongoid's TransactionError and leaves the document as stored, undoing what the outer one wrote") {
      customer = customer_class.create!(name: "Ana")

      expect {
        Mongoid.transaction {
          customer.set(name: "Eva")
          Mongoid.transaction { customer.set(name: "Ema") }
        }
      }.to raise_error(Mongoid::Errors::TransactionError)
      expect(customer.name).to eq("Ana")
    }
  }

  describe("a child the code moved from one parent to another without saving it, once the parents read their children again") {
    around { |an_example| MongoidMapper.with_identity_map { an_example.run } }

    it("is listed in the order the parent it was moved to sorts its children by") {
      first_blog = IdentityMapSpec::Blog.create!
      second_blog = IdentityMapSpec::Blog.create!
      IdentityMapSpec::Post.create!(blog: second_blog, rank: 5)
      IdentityMapSpec::Post.create!(blog: second_blog, rank: 3)
      post = IdentityMapSpec::Post.create!(blog: first_blog, rank: 4)
      second_blog.posts.to_a
      post.blog = second_blog

      Mongoid.transaction { IdentityMapSpec::Post.count }

      expect(second_blog.posts.map(&:rank)).to eq([5, 4, 3])
    }

    it("is left out of the children of the parent it was moved to that its scope leaves out") {
      first_blog = IdentityMapSpec::Blog.create!
      second_blog = IdentityMapSpec::Blog.create!
      post = IdentityMapSpec::Post.create!(blog: first_blog, published: false)
      second_blog.published_posts.to_a
      post.blog = second_blog

      Mongoid.transaction { IdentityMapSpec::Post.count }

      expect(second_blog.published_posts.to_a).to eq([])
    }

    it("is listed only by the parent it had, when the save that moved it is rejected by its validations") {
      first_blog = IdentityMapSpec::Blog.create!
      second_blog = IdentityMapSpec::Blog.create!
      post = IdentityMapSpec::Post.create!(blog: first_blog)
      first_blog.posts.to_a
      second_blog.posts.to_a

      expect { post.update!(blog: second_blog, rank: "first") }.to raise_error(Mongoid::Errors::Validations)
      expect([first_blog.posts.include?(post), second_blog.posts.include?(post)]).to eq([true, false])
    }
  }

  describe("a document deleted and then stored again with its id") {
    around { |an_example| MongoidMapper.with_identity_map { an_example.run } }

    let!(:customer) { customer_class.create!(name: "Ana") }

    it("is read as the instance that stored it again") {
      customer_class.where(_id: customer._id).delete_all
      stored_again = customer_class.create!(_id: customer._id, name: "Eva")

      expect(customer_class.find(customer._id)).to be(stored_again)
    }
  }

  describe("updating by query a document that embeds documents without an identity of their own, with a field computed on each build") {
    it("leaves the document holding the same instance of each of them") {
      stored = IdentityMapSpec::Shelf.create!
      IdentityMapSpec::Shelf.collection.update_one({ _id: stored._id }, { "$set" => { envelopes: [{ weight: 1 }] } })

      envelope, envelope_after = MongoidMapper.with_identity_map {
        shelf = read(stored)
        envelope = shelf.envelopes.first
        IdentityMapSpec::Shelf.where(_id: stored._id).set(label: "x")

        [envelope, shelf.envelopes.first]
      }

      expect(envelope_after).to be(envelope)
    }

    it("leaves the document holding the same instance of one whose embedded document has a change not saved") {
      stored = IdentityMapSpec::Shelf.create!
      IdentityMapSpec::Shelf.collection.update_one(
        { _id: stored._id },
        { "$set" => { envelopes: [{ weight: 1, seal: "s", flap: { color: "red" } }] } },
      )

      envelope, envelope_after = MongoidMapper.with_identity_map {
        shelf = read(stored)
        envelope = shelf.envelopes.first
        envelope.flap.color = "blue"
        IdentityMapSpec::Shelf.where(_id: stored._id).set(label: "x")

        [envelope, shelf.envelopes.first]
      }

      expect(envelope_after).to be(envelope)
    }
  }

  describe("updating by query documents of a class that runs code when a document is read") {
    it("runs that code only for the read the code made, not for reads the update by query makes") {
      stored_visit = IdentityMapSpec::Visit.create!(name: "Ana")
      IdentityMapSpec::Visit.reads.clear

      MongoidMapper.with_identity_map {
        read(stored_visit)
        IdentityMapSpec::Visit.where(_id: stored_visit._id).set(name: "Eva")
      }

      expect(IdentityMapSpec::Visit.reads).to eq([stored_visit._id])
    }
  }

  describe("updating by query a document read in the map whose class another process changed") {
    it("makes later reads return an instance of the new class") {
      stored = IdentityMapSpec::Animal.create!(name: "Rex")

      animal = MongoidMapper.with_identity_map {
        read(stored)
        IdentityMapSpec::Animal.collection.update_one(
          { _id: stored._id },
          { "$set" => { _type: "IdentityMapSpec::Dog" } },
        )
        IdentityMapSpec::Animal.where(_id: stored._id).set(name: "Max")

        read(stored)
      }

      expect(animal).to be_an_instance_of(IdentityMapSpec::Dog)
    }

    it("stores the change the code made to the instance of the old class it holds, over the name the update by query wrote") {
      stored = IdentityMapSpec::Animal.create!(name: "Rex")

      MongoidMapper.with_identity_map {
        animal = read(stored)
        IdentityMapSpec::Animal.collection.update_one(
          { _id: stored._id },
          { "$set" => { _type: "IdentityMapSpec::Dog" } },
        )
        IdentityMapSpec::Animal.where(_id: stored._id).set(name: "Max")
        animal.name = "Toby"
        animal.save!
      }

      expect(read(stored).name).to eq("Toby")
    }
  }

  describe("saving a document stored without a record of its class") {
    it("stores the name the code gave it") {
      IdentityMapSpec::Animal.collection.insert_one(_id: 1, name: "Rex")

      MongoidMapper.with_identity_map {
        IdentityMapSpec::Animal.find(1).update!(name: "Max")
      }

      expect(IdentityMapSpec::Animal.find(1).name).to eq("Max")
    }
  }

  describe("deleting through another instance of a document of the map, read without the map") {
    around { |an_example| MongoidMapper.with_identity_map { an_example.run } }

    let!(:stored) { IdentityMapSpec::Shelf.create!(label: "A", trays: [{ depth: 1 }]) }
    let!(:shelf) { read(stored) }
    let(:other_instance) { MongoidMapper.without_identity_map { IdentityMapSpec::Shelf.find(stored._id) } }

    it("the document marks as deleted the instance of the map") {
      other_instance.delete

      expect(shelf).to be_destroyed
    }

    it("one of its embedded documents leaves the instance of the map without it") {
      other_instance.trays.first.delete

      expect([shelf.destroyed?, shelf.trays.to_a]).to eq([false, []])
    }
  }

  describe("functions the identity map does not support") {
    let(:customer) { customer_class.create!(name: "Ana") }

    it("rejects becomes") {
      animal = IdentityMapSpec::Animal.create!(name: "Rex")

      expect {
        MongoidMapper.with_identity_map { read(animal).becomes(IdentityMapSpec::Dog) }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.becomes.message)
    }

    it("rejects with_transaction") {
      expect {
        MongoidMapper.with_identity_map {
          customer_class.with_session { |a_session| a_session.with_transaction { read(customer).set(name: "Eva") } }
        }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.driving_a_transaction_through("with_transaction").message)
    }

    it("rejects start_transaction") {
      expect {
        MongoidMapper.with_identity_map {
          customer_class.with_session(&:start_transaction)
        }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.driving_a_transaction_through("start_transaction").message)
    }

    it("rejects commit_transaction") {
      customer_class.with_session { |a_session|
        a_session.start_transaction

        expect {
          MongoidMapper.with_identity_map { a_session.commit_transaction }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.driving_a_transaction_through("commit_transaction").message)
      }
    }

    it("rejects abort_transaction") {
      customer_class.with_session { |a_session|
        a_session.start_transaction

        expect {
          MongoidMapper.with_identity_map { a_session.abort_transaction }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.driving_a_transaction_through("abort_transaction").message)
      }
    }

    it("rejects recursively_embeds_many and recursively_embeds_one") {
      expect {
        MongoidMapper.with_identity_map { IdentityMapSpec::Branch.create!(value: 1) }
      }.to raise_error(
        MongoidMapper::Unsupported,
        MongoidMapper::Unsupported.recursive_embedding.message,
      )
    }

    it("rejects reading a document of a class it does not support") {
      stored = IdentityMapSpec::Branch.create!(value: 1)

      expect {
        MongoidMapper.with_identity_map { IdentityMapSpec::Branch.find(stored._id) }
      }.to raise_error(
        MongoidMapper::Unsupported,
        MongoidMapper::Unsupported.recursive_embedding.message,
      )
    }

    it("rejects deleting a document of a class it does not support") {
      stored = IdentityMapSpec::Branch.create!(value: 1)

      expect {
        MongoidMapper.with_identity_map { stored.delete }
      }.to raise_error(
        MongoidMapper::Unsupported,
        MongoidMapper::Unsupported.recursive_embedding.message,
      )
    }

    it("rejects limit and skip in a delete by query") {
      customer

      expect {
        MongoidMapper.with_identity_map { customer_class.where(name: "Ana").skip(1).delete_all }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.limit_and_skip_in_a_write_by_query.message)
    }

    it("rejects ids that are a Hash") {
      expect {
        MongoidMapper.with_identity_map { IdentityMapSpec::Composite.create!(_id: { "a" => 1 }, value: "ab") }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.ids_that_are_a_hash.message)
    }

    it("rejects an own primary_key") {
      expect {
        MongoidMapper.with_identity_map { IdentityMapSpec::Publisher.create!(code: "SUR") }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.an_own_primary_key.message)
    }

    it("rejects polymorphic associations") {
      shop = IdentityMapSpec::Shop.create!

      expect {
        MongoidMapper.with_identity_map { IdentityMapSpec::Note.create!(subject: shop) }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.polymorphic_associations.message)
    }

    context("storing documents somewhere else than their class") {
      let!(:customer) { customer_class.create!(name: "Ana") }

      it("rejects reading through with") {
        customer_class.with(collection: "archived_customers") { customer_class.create!(_id: customer._id, name: "Ana") }

        expect {
          MongoidMapper.with_identity_map {
            customer_class.with(collection: "archived_customers") { customer_class.find(customer._id) }
          }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.another_persistence_context.message)
      }

      it("rejects deleting by query through with") {
        expect {
          MongoidMapper.with_identity_map {
            customer_class.with(collection: "archived_customers") { customer_class.where(_id: customer._id).delete }
          }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.another_persistence_context.message)
      }

      it("rejects deleting by query in another database through with") {
        expect {
          MongoidMapper.with_identity_map {
            customer_class.with(database: "archive") { customer_class.where(_id: customer._id).delete }
          }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.another_persistence_context.message)
      }

      it("rejects deleting by query through another client with with") {
        expect {
          MongoidMapper.with_identity_map {
            customer_class.with(client: :archive) { customer_class.where(_id: customer._id).delete }
          }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.another_persistence_context.message)
      }

      it("rejects an atomic operation of a document through its own with") {
        expect {
          MongoidMapper.with_identity_map {
            read(customer).with(collection: "archived_customers") { |a_customer| a_customer.set(name: "Eva") }
          }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.another_persistence_context.message)
      }

      it("rejects saving a document through its own with") {
        expect {
          MongoidMapper.with_identity_map {
            read(customer).with(collection: "archived_customers") { |a_customer| a_customer.update!(name: "Eva") }
          }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.another_persistence_context.message)
      }
    }

    context("writing by query the embedded documents of a document") {
      let!(:customer) { customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }]) }

      [
        ["update_all", ->(the_addresses) { the_addresses.where(street: "Mitre").update_all(street: "Belgrano") }],
        ["update", ->(the_addresses) { the_addresses.where(street: "Mitre").update(street: "Belgrano") }],
        ["delete", ->(the_addresses) { the_addresses.where(street: "Mitre").delete }],
        ["delete_all", ->(the_addresses) { the_addresses.where(street: "Mitre").delete_all }],
      ].each { |a_method, a_write|
        it("rejects it through #{a_method}") {
          expect {
            MongoidMapper.with_identity_map { a_write.call(read(customer).addresses) }
          }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.writing_embedded_documents_by_query.message)
        }
      }
    }

    it("rejects a write by query of a class with a polymorphic association") {
      expect {
        MongoidMapper.with_identity_map { IdentityMapSpec::Note.where(_id: 1).set(subject_id: 2) }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.polymorphic_associations.message)
    }

    it("rejects atomically") {
      customer = customer_class.create!(name: "Ana")

      expect {
        MongoidMapper.with_identity_map { read(customer).atomically { |a_customer| a_customer.set(name: "Eva") } }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.atomically.message)
    }

    context("touching a document") {
      let!(:clock) { IdentityMapSpec::Clock.create! }

      it("rejects touch") {
        expect {
          MongoidMapper.with_identity_map { read(clock).touch }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.touch.message)
      }

      it("rejects touch of a field named") {
        customer = customer_class.create!(name: "Ana")

        expect {
          MongoidMapper.with_identity_map { read(customer).touch(:name) }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.touch.message)
      }

      it("rejects saving a document whose belongs_to touches its parent") {
        tick = IdentityMapSpec::Tick.create!(clock:)

        expect {
          MongoidMapper.with_identity_map { read(tick).update!(beat: 2) }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.touch.message)
      }
    }

    it("rejects a default_scope in the class of the documents a document embeds") {
      cellar = IdentityMapSpec::Cellar.create!(casks: [{}])

      expect {
        MongoidMapper.with_identity_map { IdentityMapSpec::Cellar.find(cellar._id) }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.default_scope_of_embedded_documents.message)
    }

    it("rejects polymorphic associations of the documents a document embeds") {
      album = IdentityMapSpec::Album.create!(stickers: [{}])

      expect {
        MongoidMapper.with_identity_map { IdentityMapSpec::Album.find(album._id) }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.polymorphic_associations.message)
    }

    it("rejects find_one_and_update") {
      expect {
        MongoidMapper.with_identity_map {
          customer_class.where(_id: customer._id).find_one_and_update("$set" => { name: "Eva" })
        }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.find_one_and_update.message)
    }

    it("rejects find_one_and_replace") {
      expect {
        MongoidMapper.with_identity_map {
          customer_class.where(_id: customer._id).find_one_and_replace(name: "Eva")
        }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.find_one_and_replace.message)
    }

    it("rejects find_one_and_delete") {
      expect {
        MongoidMapper.with_identity_map { customer_class.where(_id: customer._id).find_one_and_delete }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.find_one_and_delete.message)
    }

    it("rejects upsert") {
      expect {
        MongoidMapper.with_identity_map { customer_class.new(name: "Ana").upsert }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.upsert.message)
    }

    it("rejects upsert as an option of a write by query") {
      expect {
        MongoidMapper.with_identity_map { customer_class.where(name: "Eva").update({ "$set" => { name: "Eva" } }, upsert: true) }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.upsert.message)
    }

    it("rejects only and without") {
      expect {
        MongoidMapper.with_identity_map { customer_class.only(:name).find(customer._id) }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.only_and_without.message)
    }

    it("rejects limit and skip in a write by query") {
      customer

      expect {
        MongoidMapper.with_identity_map { customer_class.where(name: "Ana").limit(1).set(phone: "555") }
      }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.limit_and_skip_in_a_write_by_query.message)
    }

    context("writing by query a field of a document embedded in a list") {
      let!(:customer) { customer_class.create!(name: "Ana", addresses: [{ street: "Mitre" }]) }

      it("rejects it through set") {
        expect {
          MongoidMapper.with_identity_map { customer_class.where(_id: customer._id).set("addresses.0.street" => "Belgrano") }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.writing_by_query_a_field_of_a_document_embedded_in_a_list.message)
      }

      it("rejects it through update_all") {
        expect {
          MongoidMapper.with_identity_map {
            customer_class.where(_id: customer._id).update_all("$set" => { "addresses.0.street" => "Belgrano" })
          }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.writing_by_query_a_field_of_a_document_embedded_in_a_list.message)
      }
    }

    context("writing the class of a document") {
      let!(:animal) { IdentityMapSpec::Animal.create!(name: "Rex") }

      [
        ["set by query", ->(a_query) { a_query.set(_type: "IdentityMapSpec::Dog") }],
        ["unset by query", ->(a_query) { a_query.unset(:_type) }],
        ["rename by query onto the field of the class", ->(a_query) { a_query.rename(name: :_type) }],
        ["rename by query away from the field of the class", ->(a_query) { a_query.rename(_type: :kind) }],
        ["set_max by query", ->(a_query) { a_query.set_max(_type: "IdentityMapSpec::Dog") }],
        ["set_min by query", ->(a_query) { a_query.set_min(_type: "IdentityMapSpec::Ant") }],
        ["inc by query", ->(a_query) { a_query.inc(_type: 1) }],
        ["mul by query", ->(a_query) { a_query.mul(_type: 2) }],
        ["bit by query", ->(a_query) { a_query.bit(_type: { and: 1 }) }],
        ["push by query", ->(a_query) { a_query.push(_type: "IdentityMapSpec::Dog") }],
        ["push_all by query", ->(a_query) { a_query.push_all(_type: ["IdentityMapSpec::Dog"]) }],
        ["pull by query", ->(a_query) { a_query.pull(_type: "IdentityMapSpec::Dog") }],
        ["pull_all by query", ->(a_query) { a_query.pull_all(_type: ["IdentityMapSpec::Dog"]) }],
        ["add_to_set by query", ->(a_query) { a_query.add_to_set(_type: "IdentityMapSpec::Dog") }],
        ["add_each_to_set by query", ->(a_query) { a_query.add_each_to_set(_type: ["IdentityMapSpec::Dog"]) }],
        ["pop by query", ->(a_query) { a_query.pop(_type: 1) }],
      ].each { |a_write_by_query, a_write|
        it("rejects it through #{a_write_by_query}") {
          expect {
            MongoidMapper.with_identity_map { a_write.call(IdentityMapSpec::Animal.where(_id: animal._id)) }
          }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.writing_the_class_of_a_document.message)
        }
      }

      it("rejects it through update_all") {
        expect {
          MongoidMapper.with_identity_map {
            IdentityMapSpec::Animal.where(_id: animal._id).update_all("$set" => { _type: "IdentityMapSpec::Dog" })
          }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.writing_the_class_of_a_document.message)
      }

      it("rejects it through update_all with a rename to the field of the class") {
        expect {
          MongoidMapper.with_identity_map {
            IdentityMapSpec::Animal.where(_id: animal._id).update_all("$rename" => { name: "_type" })
          }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.writing_the_class_of_a_document.message)
      }

      it("rejects it through set by query, of an embedded document that is not in a list") {
        delivery = IdentityMapSpec::Delivery.create!(wrapping: { color: "red" })

        expect {
          MongoidMapper.with_identity_map {
            IdentityMapSpec::Delivery.where(_id: delivery._id).set("wrapping._type" => "IdentityMapSpec::GiftWrapping")
          }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.writing_the_class_of_a_document.message)
      }

      it("rejects it through an atomic operation of an embedded document, such as set") {
        shelf = IdentityMapSpec::Shelf.create!(trays: [{ depth: 1 }])

        expect {
          MongoidMapper.with_identity_map { read(shelf).trays.first.set(_type: "IdentityMapSpec::DeepTray") }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.writing_the_class_of_a_document.message)
      }

      it("rejects it through an atomic operation of the document, such as set") {
        expect {
          MongoidMapper.with_identity_map { read(animal).set(_type: "IdentityMapSpec::Dog") }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.writing_the_class_of_a_document.message)
      }

      it("rejects it through saving the document with another class") {
        expect {
          MongoidMapper.with_identity_map {
            read(animal).tap { |an_animal| an_animal._type = "IdentityMapSpec::Dog" }.save!
          }
        }.to raise_error(MongoidMapper::Unsupported, MongoidMapper::Unsupported.writing_the_class_of_a_document.message)
      }
    }

    it("rejects two classes without inheritance in one collection") {
      expect {
        MongoidMapper.with_identity_map {
          IdentityMapSpec::Ledger.create!(_id: 1, value: "ledger")
          IdentityMapSpec::TwinLedger.create!(_id: 2, value: "twin")
        }
      }.to raise_error(
        MongoidMapper::Unsupported,
        MongoidMapper::Unsupported.two_classes_without_inheritance_in_one_collection.message,
      )
    }
  }

  describe("without a map") {
    let!(:customer) { customer_class.create!(name: "Ana") }

    it("each read returns a different instance") {
      expect(read(customer)).not_to be(read(customer))
    }

    it("an upsert stores the document") {
      customer_class.new(_id: customer._id, name: "Eva").upsert

      expect(customer_class.find(customer._id).name).to eq("Eva")
    }

    it("becomes returns the document as an instance of the other class") {
      animal = IdentityMapSpec::Animal.create!(name: "Rex")

      expect(read(animal).becomes(IdentityMapSpec::Dog).class).to eq(IdentityMapSpec::Dog)
    }

    it("atomically stores the atomic operations of its block together") {
      read(customer).atomically { |a_customer| a_customer.set(name: "Eva") }

      expect(customer_class.find(customer._id).name).to eq("Eva")
    }

    it("touch stores the time in the document") {
      clock = IdentityMapSpec::Clock.create!

      read(clock).touch(:checked_at)

      expect(read(clock).checked_at).to be_a(Time)
    }

    it("find_one_and_replace replaces the document") {
      customer_class.where(_id: customer._id).find_one_and_replace(name: "Eva")

      expect(customer_class.find(customer._id).name).to eq("Eva")
    }

    it("a read of only some of the fields returns the document with those fields") {
      expect(customer_class.only(:name).find(customer._id).name).to eq("Ana")
    }

    it("a delete by query removes the documents") {
      customer_class.delete_all

      expect(customer_class.count).to eq(0)
    }

    it("a delete by query through find_one_and_delete removes the document it matches") {
      customer_class.where(_id: customer._id).find_one_and_delete

      expect(customer_class.count).to eq(0)
    }

    it("an update by query stores its change in the documents it matches") {
      customer_class.update_all("$set" => { phone: "555" })

      expect(read(customer).phone).to eq("555")
    }

    it("an update by query through update stores its change in the document it matches") {
      customer_class.where(_id: customer._id).update("$set" => { phone: "555" })

      expect(read(customer).phone).to eq("555")
    }

    it("an update by query of the class of a document makes later reads return an instance of the new class") {
      animal = IdentityMapSpec::Animal.create!(name: "Rex")

      IdentityMapSpec::Animal.where(_id: animal._id).set(_type: "IdentityMapSpec::Dog")

      expect(read(animal)).to be_an_instance_of(IdentityMapSpec::Dog)
    }

    it("an update by query through find_one_and_update stores its change in the document it matches") {
      customer_class.where(_id: customer._id).find_one_and_update("$set" => { phone: "555" })

      expect(read(customer).phone).to eq("555")
    }

    it("adding several new children at once to the has_many of a parent stores them") {
      customer.orders.push(order_class.new(total: 10), order_class.new(total: 20))

      expect(order_class.where(customer_id: customer._id).pluck(:total)).to eq([10, 20])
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
