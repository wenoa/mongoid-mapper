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

- An embedded document builds its own instance, whatever its class: a copy of another document embedded with its id
  is also a document at the root. Another instance of a document, read without the map and saved whole inside it,
  builds its own instance too: saving or writing it, or one of its embedded documents, through an atomic operation,
  also deleting it, leaves the instance of the map with what it wrote, its unsaved changes still on it, and later
  reads still return the instance of the map.
- A document belongs to its collection, which holds the documents of one class and its subclasses. When another
  process stores another class for a document, the instance read leaves the map once a write reads the document
  again, and the next read builds one of the new class; the code can still change and save the instance it holds. A deleted document leaves the map: one stored again with its id builds a new instance.
- A failed save, with an error or returning `false`, leaves the document as it is stored. Inside a
  transaction, a save the database rejects is restored when the attempt or the transaction ends, because
  nothing can be read in an aborted transaction.
- A delete, also by query, leaves the parent of the deleted document to read its children again, and so the
  documents that hold it through a `has_and_belongs_to_many`. So does a save of a child, for the parent it left
  and the one it has, so they see it moved, sorted or filtered anew, also when the belongs_to declares no inverse,
  and so does a save the validations reject, for both. The children built and never saved stay among the parent's
  children.
- Every write of a query (`update`, `update_all`, `delete` and each atomic operation, such as `set`, `inc` or
  `pull`) leaves the instances
  already read as stored, with their unsaved changes still on them, also in their embedded documents; their
  parents, the ones they had and the ones they have, read their children again, also those of a document never
  read in the map. `dependent: :nullify` goes through `update_all`, and the other side of a
  `has_and_belongs_to_many` through `add_to_set` and `pull`. So does each atomic operation of a document, such as
  `set` or `inc`. Several new children added at once to a `has_many`, which Mongoid inserts
  together, enter the map too. The copies a query reads to find the documents it writes, and the stored documents the map
  and the comparison read, do not run the code a class runs when the application reads a document (`after_find`,
  `after_initialize`).
- A list a document reads again through a `has_many` reflects memory: a child of the map the code changed without
  saving it is listed if the association, its scope included, selects it as it is in memory, in the order of the
  association.
- A query with `includes` or `eager_load` returns the instances of the map, also through the associations it reads
  in advance. A document read earlier keeps what it holds through a `has_many`, a `has_one` or a
  `has_and_belongs_to_many` as memory has it, with the children built without saving them and without the ones moved
  to another parent: inside the map, `includes` reads in advance only the parents a `belongs_to` holds.
- A document read again keeps the instances of its embedded documents, each one in its stored place, whatever the
  `order` of the list, and two stored with the same id. A document embedded in
  a list without an id of its own keeps its instance while its own values as it was read, without the changes the
  code has not saved, the values its defaults gave it and the documents it embeds, are the stored ones; among equal
  ones, in their order. A query that changes the stored values of
  one leaves it out of the document, holding what it had, and the document holds a new instance of what is stored.
  One embedded alone has a single place, and keeps its instance.
- Removing a document from a `has_and_belongs_to_many` releases the documents the removed one read through it.
- What a failed transaction attempt wrote, embedded documents, queries and atomic operations included, is
  restored from the database,
  both before the driver retries the block and after a rollback; an embedded document whose delete is undone is held
  again, in its place, by the same instance of the document that embeds it; one taken out of its list by assigning
  the list, `clear`, `concat` or `delete_all` comes back as a new instance with the stored values. Every instance of a document written is
  restored, and a deleted one whose delete is undone is the instance of the map again. A transaction inside another
  fails as in Mongoid, and the outer one restores what it wrote. When
  a transaction ends, the associations to other collections are released, so the next read uses the current
  session; a document never saved that one of them holds stays.

Without a map open, every read builds its own instance, as in plain Mongoid.

`without_identity_map` turns the open map off while its block runs, and the map comes back when the
block ends. Inside the block, reads build their own instances and a `with_identity_map` opens a new,
empty map: a request measured inside a test that holds a map reads from the database, as in production.

```ruby
MongoidMapper.without_identity_map {
  get "/racks/#{rack.id}/cells"
}
```

### Verifying what was stored

With a single instance per document, a test no longer reads back what it already holds.
`comparison_with_what_is_stored` compares every instance of a map with its stored document, so a missing save
still fails the test. It also compares every document reached from them through any kind of association, also
through their embedded documents and from document to document: one never saved shows up only in memory, and
each other instance of a document in the map shows up numbered, as `"<Class> <id>, another instance 1"`; so do the
instances the map holds apart (saved over the instance of the map, or left with their old class). Its
`in_memory` and `stored` hold, side by side, each document that differs: whole, with the list of ids of the
documents read through a `has_many` or a `has_one`, as the association reads them (its order, scope and keys), or as
the code set it as a list, and through a `has_and_belongs_to_many`, whose order a read does not keep. The stored
document is taken as a read builds it: with the default value of a field it lacks, the one the read gave the
instance in memory when the default is computed on each build, also in its embedded documents. A field without value counts as absent, also inside its embedded documents, even when they are
stored under another name (`store_as`), while a list field stored empty is a value; a number that is not a number
(NaN) equals itself, also inside a list or a hash; and a document `autobuild` built on a read, through a
`has_one`, an `embeds_one` or a `belongs_to`, that nobody changed, that holds no other document and that embeds none
but the ones built on a read is left out, even
with defaults computed on each build; one the code creates and assigns is compared, even unchanged, and so is one
built on a read that the code then assigns to another document. Comparing them with `eq` makes RSpec, or a differ like super_diff, show what was expected and what was
stored.

It cannot see what nothing in the map reaches: a document never saved that no document in the map holds through
an association, nor one whose parent is assigned by id instead of the document. The map hears of each write
through the methods of Mongoid 9.1 listed above; a write made directly on the collection of the driver
(`Model.collection`) is, for the map, one made by another process.

```ruby
require "mongoid_mapper/persistence_verifier"

RSpec.configure { |config|
  config.around { |example|
    comparison = MongoidMapper.with_identity_map { |identity_map|
      example.run
      MongoidMapper.comparison_with_what_is_stored(identity_map)
    }
    expect(comparison.stored).to eq(comparison.in_memory)
  }
}
```

### What the identity map does not support

While a map is open, these functions of Mongoid raise `MongoidMapper::Unsupported`, with a message that names the
function. Without a map they work as in plain Mongoid.

| Function | Message |
|---|---|
| `becomes` | `The identity map does not support becomes` |
| `atomically` | `... does not support atomically` |
| `update`, `update_all`, `delete` or `delete_all` of a query of embedded documents (`customer.addresses.where(...).update_all(...)`); assigning, clearing, adding to or deleting from the list itself is supported | `... does not support update, update_all, delete and delete_all of a query of embedded documents` |
| `with`, or another client, database or collection than the ones of the class, to read or write a document | `... does not support with, or another client, database or collection than the ones of the class` |
| `touch` when it writes a time: of a document with `updated_at` (`Mongoid::Timestamps`), of a field named, or through `touch:` in an association (saving an embedded document, which touches a parent without `updated_at`, is supported) | `... does not support touch` |
| A transaction the code drives through a session: `with_transaction`, `start_transaction`, `commit_transaction`, `abort_transaction` (`Mongoid.transaction`, also nested, is supported) | `... does not support with_transaction` (or the method called) |
| A class declared with `recursively_embeds_many` or `recursively_embeds_one` | `... does not support recursively_embeds_many and recursively_embeds_one` |
| A document whose id is a Hash | `... does not support ids that are a Hash` |
| An association with its own `primary_key`, also in the class of the documents a document embeds | `... does not support an own primary_key` |
| Polymorphic associations (`as:` and `polymorphic: true`), also in the class of the documents a document embeds | `... does not support polymorphic associations` |
| A `default_scope` in the class of the documents a document embeds | `... does not support a default_scope in the class of embedded documents` |
| `find_one_and_update`, `find_one_and_replace`, `find_one_and_delete` | `... does not support find_one_and_update` (or the method called) |
| `upsert`, of a document or as an option of a write by query | `... does not support upsert` |
| A read with `only` or `without` | `... does not support only and without` |
| `limit` or `skip` in a write or a delete by query (in reads they are supported) | `... does not support limit and skip in a write by query` |
| Two classes without inheritance in one collection | `... does not support two classes without inheritance in one collection` |
| Writing the class of a document, also of an embedded one (`_type`, or the `discriminator_key` of its class): by query (`update`, `update_all` or any atomic write, such as `set`, `inc`, `push` or `rename`), through an atomic operation of the document or by saving it with another class | `... does not support writing the class of a document` |
| Writing by query a field of a document embedded in a list (`set("addresses.0.street" => ...)`); writing the whole list, or a field of the document embedded alone, is supported | `... does not support writing by query a field of a document embedded in a list` |

A class is checked when a document of it is read, saved, written or deleted, and when a query writes or deletes its
documents.

## Tests

The suite runs in the `app` service, next to a MongoDB replica set:

```sh
docker compose up -d --build
docker compose exec app bundle exec rake
```
