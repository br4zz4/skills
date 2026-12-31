---
name: arrow-architecture
description: Arrow Architecture simplifies projects and makes them uniform, with application/backend code in four layers (ports, core, bridges, platform), explicit arrows, use cases, events and outbox. Use when ARCHITECTURE.md names Arrow Architecture, when the code is organized in these layers, or when choosing an architecture for a new backend. Not for scripts, dotfiles or config.
version: 1.0.0
---

# br4zz4:arrow-architecture

> Explicit arrows, single dependency direction, no hidden indirection. Language-agnostic — Rails application lives in `br4zz4:rails`.

## Intent

Arrow Architecture exists to **simplify** projects and make them **uniform**:

- **Simple**: few layers, one dependency direction and a fixed call depth, so a flow can be read from start to end in one place.
- **Uniform**: every project has the same layers, names and rules, so whoever knows one finds their way in the next.

When a case is not covered below, choose the option that keeps the project simplest and most like the others.

## Four layers, defined by knowledge

Each layer is a real folder. What defines it is the **knowledge the code holds** — never traffic direction:

> **ports** = where the world talks to us · **core** = what we decide · **bridges** = what we know about each outside party · **platform** = connects one arrow to the next

| Layer | Holds | Examples |
|-------|-------|----------|
| `ports` | our surface: routes, statuses, our queues | HTTP handlers, scheduled jobs, queue consumers, serializers |
| `core` | the business: entities, use cases, facts | `Cart`, `Cart::Checkout`, `Event` |
| `bridges` | outside parties' knowledge, both directions | payment API wrapper, mail delivery, webhook signature/parsing |
| `platform` | cross-cutting transport machinery, including how jobs are run | queue, scheduler, retries, event relay, generic handler (the reaction job), subscriptions map, dead letters |

![The layers as one arrow: ports is the tail, core the body, bridges the tip, platform underneath](arrows.svg)

- **The arrow, the request:** it points the way a request goes. Ports (the tail, input) receives what comes in and calls one use case in the core (the body, decision); the core decides and calls bridges (the tip, output) for what goes out.
- **Base, platform (execution):** no request passes through it. It triggers scheduled jobs when due, reads the events the core recorded, runs each reaction in a job and, when an event has an external audience, sends it out through a bridge.
- **Solid arrows** are dependencies in code. The **dashed** one exists only at run time: configuration names the scheduled job, platform code does not.

## Dependency rules (no exceptions)

- ports → core only
- core → bridges only, via the uniform contract `call(input) → Result(success | failure, data)`
- platform → core (selects pending facts, runs subscribed use cases) and platform → bridges (external broadcast)
- bridges know nobody; nobody knows platform (it wakes by cron/queue, not by user intent)
- platform code never names a port: a scheduled job is listed in configuration and the scheduler runs whatever is there
- Nothing in core mentions transport, protocols, or vendor payloads

## Placement rules

- Requests we **receive** = ports (we host the endpoint); requests we **make** = bridges (they host it)
- Everything arriving at ports comes from outside — that is what ports are for. `bridges` are not "what comes from outside" but "what we know about specific outsiders": their auth scheme, their payload shape, their event names, their URLs
- Platform is transversal: no request flows through it; it runs beneath the request flow connecting facts to reactions

## Core laws

1. Every port calls exactly one use case: the **entry point** — the feature in code (a port that only hands off to a framework, such as a Devise controller, is exempt)
2. Only the entry point may cross nouns — it is the mediator that sees the whole map
3. A **step** never calls another use case; it touches only its own noun's entities
4. Entry points never call entry points — flatten the steps, or the second flow is a reaction → event
5. A consequence not needed in the request's response = event, never a direct call

Fixed depth, always: `port → entry point → step`. Three arrows.

## The core's I/O contract

A use case (`Lucid::Case::Command` when it writes, `Lucid::Case::Query` when it only reads) has exactly three outputs, and no other:

1. **Result** — the synchronous answer (`success(...)` / `failure(:type, ...)`), returned through the port that called it
2. **Bridge call** — an addressed request to one known outside system, mid-flow
3. **Event** — an anonymous fact recorded in the database (inside the Command's transaction); the core does not know who reacts

Choosing between 2 and 3: if the use case needs the answer to continue, call a bridge; if not, record an event. Effects that must follow the commit (jobs, mail, notifications) are reactions: a subscriber to the Command's Case event, never code in the body and never an `after_commit` enqueue. `after_commit` stays only for an in-process effect that cannot wait for the relay.

```text
# BAD — hidden chain: each step calls the next, nobody sees the flow
Checkout → ValidateStock → CalculateTotal → Charge → Place

# GOOD — the entry point fans out; every failure returns where it happens
Checkout:
  stock  = ValidateStock(cart);      if stock.failed  return stock
  total  = CalculateTotal(cart);     if total.failed  return total
  charge = Payment.Charge(total);    if charge.failed return charge
  return Order.Place(cart, charge)
```

## Organization inside a layer

Inside the core, entities sit in `models/` and actions in `cases/`, organized by business noun (`cases/cart/checkout`, `cases/payment/charge`). Technical folders organize files, never names: the action is `Cart::Checkout`, never `Cases::Cart::Checkout` — only business nouns appear in a name. Layer folders separate who may depend on whom. Subdomains stay flat until a cluster of nouns clearly forms a bigger context — only then add one namespace level.

## Jobs

The mechanism that runs a job (queue, scheduler, retries, failed jobs) is platform. Where the job itself lives depends on why it exists: **is it there because of a recorded event?**

| Job | Layer | What it does |
|-----|-------|--------------|
| Scheduled (starts an action) | `ports` | like a controller called by the clock: takes its arguments and calls one use case |
| Reaction (delivers an event) | `platform` | generic, holds no rule: looks up the subscriptions map and runs the reaction in the core |

The core never enqueues a job: it records the event and platform delivers it. Platform never enqueues a scheduled job: when a reaction needs the same action, both jobs call the same use case.

```text
clock        → scheduled job (ports)   → Report::Refresh
order.placed → reaction job (platform) → reaction (core) → Report::Refresh
```

The configuration of the tool that runs jobs or carries events (queue adapter, scheduler, broker consumers) lives in platform, so swapping tools does not touch core or ports. The list of what runs when names jobs in ports, so it lives in the project's configuration folder, outside the layers. Examples with GoodJob, Sidekiq, Solid Queue and RabbitMQ: [JOBS.md](JOBS.md).

## Business semantics

The file tree must be readable by a PM; actions are named noun + verb (`Cart::Add`, `Auth::Login`). If a class name would never appear in a conversation with product, the name is wrong. Banned generic names: `Manager`, `Processor`, `Handler`, `Helper`, `*Service` — the system's real services ARE the use cases.

## Validations

- **Entity**: data invariants — always true regardless of the action. If the record can never exist like that, it belongs here.
- **Use case**: rules of that action in that context. If the rule only holds when the user does X, it belongs here.

## Events — transactional outbox

Core never calls ports. An async effect = record a fact (event row) **in the same transaction** as the state change. A relay selects pending events and hands each one to the subscribed reactions, one job per reaction; events with an external audience go out through a subscriber that calls the broker bridge. Delivery is at-least-once on every transport → reactions are idempotent (`event.id` check). Swapping broker only changes the bridge; the subscriptions and the core stay as they are. The reference implementation is the `lucid-case` outbox (`emit`, `Lucid::Case::Subscriber`, `Lucid::Case::Events.relay_pending`, see `br4zz4:rails`); a project that does not use the gem builds the same contract by hand, with the relay and the subscriptions map in `platform/`.

Event contract:

- **Name**: a fact in the past tense, owned by the noun whose state changed — `order.placed`, even when emitted by `Cart::Checkout`
- **Payload**: ids and the changed fields, in our vocabulary; consumers reload current state by id
- **Immutable** once created — a wrong fact is corrected by a new fact, never by an update

## Lineage

The layer structure is a simplified hexagonal architecture: ports = the driving side, bridges = the driven side, core = the hexagon, platform = cross-cutting transport. There are no formal port interfaces and no dependency injection — the discipline is the dependency direction. The event mechanism is a genuine transactional outbox: atomic write, async relay, at-least-once delivery, idempotent reactions.
