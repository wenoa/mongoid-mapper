FROM ruby:4.0.3

WORKDIR /app

COPY Gemfile Gemfile.lock mongoid_mapper.gemspec ./
RUN bundle install

CMD ["sleep", "infinity"]
