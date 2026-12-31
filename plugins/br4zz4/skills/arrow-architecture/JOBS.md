# Jobs: examples

Ruby on Rails with Active Job. The layers are the same in any language. The relay and subscriptions below are written by hand; a library that provides them replaces the `events/` folder.

```text
app/
  ports/jobs/refresh_report_job.rb      # scheduled: calls one use case
  core/cases/report/refresh.rb          # the use case
  core/cases/report/on_order_placed.rb  # the reaction
  bridges/broker/publish.rb             # what we know about the broker
  platform/
    config/jobs.rb                      # the chosen tool
    events/subscriptions.rb
    events/relay.rb
    events/reaction_job.rb
    relay_pending_events_job.rb
config/schedule.yml                     # what runs when
```

## The same with every tool

```ruby
# core: the fact is recorded in the same transaction as the change
Order.transaction do
  order.update!(status: "placed")
  Event.create!(name: "order.placed", payload: { order_id: order.id })
end

# core: the reaction, idempotent because delivery is at-least-once
class Report::OnOrderPlaced
  def self.call(_event) = Report::Refresh.call
end

# ports: the scheduled job
class RefreshReportJob < ApplicationJob
  def perform = Report::Refresh.call
end

# platform: which reactions want each event
module Events::Subscriptions
  ALL = { "order.placed" => ["Report::OnOrderPlaced"] }.freeze
end

# platform: one job per reaction, retried on failure
class Events::ReactionJob < ApplicationJob
  retry_on StandardError, attempts: 5

  def perform(event_id, reaction)
    result = reaction.constantize.call(Event.find(event_id))
    raise "#{reaction} failed for event #{event_id}" if result.failure?
  end
end

# platform: hands pending events to the queue
module Events::Relay
  def self.call
    Event.where(delivered_at: nil).find_each do |event|
      Events::Subscriptions::ALL.fetch(event.name, []).each do |reaction|
        Events::ReactionJob.perform_later(event.id, reaction)
      end
      event.update!(delivered_at: Time.current)
    end
  end
end

class RelayPendingEventsJob < ApplicationJob
  def perform = Events::Relay.call
end
```

## Tool configuration

Only this changes between tools. Load the platform file from the application class; the folder holds configuration, not classes, so the autoloader ignores it.

```ruby
# config/application.rb, after the class
require_relative "../app/platform/config/jobs"
```

### GoodJob (queue in Postgres, scheduler included)

```ruby
# app/platform/config/jobs.rb
Rails.autoloaders.main.ignore(__dir__)

Rails.application.configure do
  config.active_job.queue_adapter = :good_job
  config.good_job.enable_cron = true
  config.good_job.cron = config_for(:schedule).to_h
end
```

```yaml
# config/schedule.yml
shared:
  relay:
    cron: "* * * * *"
    class: RelayPendingEventsJob
  report:
    cron: "0 8 * * *"
    class: RefreshReportJob
```

### Sidekiq (queue in Redis, scheduler from `sidekiq-cron`)

```ruby
# app/platform/config/jobs.rb
Rails.autoloaders.main.ignore(__dir__)

Rails.application.configure do
  config.active_job.queue_adapter = :sidekiq
end

Sidekiq.configure_server do |config|
  config.on(:startup) do
    Sidekiq::Cron::Job.load_from_hash!(Rails.application.config_for(:cron).to_h.deep_stringify_keys)
  end
end
```

Same entries as GoodJob, but in `config/cron.yml`, read with `config_for(:cron)`: `sidekiq-cron` loads `config/schedule.yml` on its own and would read the `shared` key as a job.

### Solid Queue (queue in the database, scheduler included)

```ruby
# app/platform/config/jobs.rb
Rails.autoloaders.main.ignore(__dir__)

Rails.application.configure do
  config.active_job.queue_adapter = :solid_queue
  config.solid_queue.connects_to = { database: { writing: :queue } } # separate queue database only
end
```

Solid Queue reads the schedule itself, in its own format:

```yaml
# config/recurring.yml
production:
  relay:
    class: RelayPendingEventsJob
    schedule: "* * * * *"
  report:
    class: RefreshReportJob
    schedule: "0 8 * * *"
```

### RabbitMQ (events for other systems)

RabbitMQ is a broker, not a scheduler: keep one of the queues above for jobs. An event with an external audience goes out through a reaction that calls the bridge. The bridge holds its own connection, because nobody knows platform.

```ruby
# core: subscribed to "order.placed" in Events::Subscriptions
class Order::PublishPlaced
  def self.call(event) = Broker::Publish.call(name: event.name, payload: event.payload)
end
```

What comes back from a broker enters through a consumer in ports, which calls one use case. The consumer library's settings are platform, loaded like `jobs.rb`:

```ruby
# app/platform/config/broker.rb (Sneakers)
Sneakers.configure(amqp: ENV.fetch("BROKER_URL"))
```
