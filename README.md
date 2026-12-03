# Mongoid Mapper

DataMapper-style persistence layer over `Mongoid`.

```ruby
gem "mongoid_mapper", github: "wenoa/mongoid-mapper"
```

When the gem is required, `Mongoid::Document` is reopened to inject extra capabilities into any class
that includes it:

- `field` removes the previously defined methods before redefining a field.
- `persisted_method` saves a method's result into a field on every save. The method computes while the
  field is empty, and returns the saved value once it has one. Fails if a field with that name
  already exists.
- `autosave_on` saves the document after invoking a method.
- Forces Mongoid's `initialize`, for domain models with their own constructors.

In addition, `TransactionAwareCollection` makes MongoDB driver aggregations participate in the active
transaction, so they see the changes pending commit.

A unique index violation (error code 11000) raises `Mongo::Error::DuplicateKey` instead of a generic
`Mongo::Error::OperationFailure`, so callers can rescue a duplicate directly:

```ruby
begin
  inventariable.save!
rescue Mongo::Error::DuplicateKey
  # ...
end
```

## Identity map

While an identity map is open, each stored document has a single instance in memory: reading a
document that was already read, or saved, returns that same instance. The map belongs to the thread
that opened it and is discarded when the block ends. A block that finds a map open shares it.

```ruby
MongoidMapper.with_identity_map {
  Mongoid.transaction {
    # ...
  }
}
```

- An embedded document builds its own instance.
- A failed save, with an error or returning `false`, leaves the document as it is stored. Inside a
  transaction, a save the database rejects is restored when the attempt or the transaction ends, because
  nothing can be read in an aborted transaction.
- A delete, also by query, leaves the parent of the deleted document to read its children again.
- `find_one_and_update` leaves the instance already read with the update.
- What a failed transaction attempt wrote, embedded documents included, is restored from the database,
  both before the driver retries the block and after a rollback. When a transaction ends, the
  associations to other collections are released, so the next read uses the current session.

Without a map open, every read builds its own instance, as in plain Mongoid.

### Verifying what was stored

With a single instance per document, a test no longer reads back what it already holds.
`differences_with_what_is_stored` compares every instance of a map with its stored document, so a missing save
still fails the test:

```ruby
require "mongoid_mapper/persistence_verifier"

RSpec.configure { |config|
  config.around { |example|
    MongoidMapper.with_identity_map { |identity_map|
      example.run
      expect(MongoidMapper.differences_with_what_is_stored(identity_map)).to eq([])
    }
  }
}
```

## Tests

The suite runs in the `app` service, next to a MongoDB replica set:

```sh
docker compose up -d --build
docker compose exec app bundle exec rake
```
