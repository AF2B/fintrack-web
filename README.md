# fintrack-web

The screens of FinTrack: entries, commitments, accounts, charts, prices, goals, history
and the simulator of decisions, in the BORBA design system.

[![CI](https://github.com/AF2B/fintrack-web/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/AF2B/fintrack-web/actions/workflows/ci.yml)
[![Version](https://img.shields.io/github/v/tag/AF2B/fintrack-web?label=version)](https://github.com/AF2B/fintrack-web/tags)

- [Run](#run)
- [Architecture](#architecture)
- [Container](#container)
- [Rules](#rules)
- [Pipeline](#pipeline)
- [Versions](#versions)

## Run

```bash
make install
make run    # http://localhost:5173
```

`/api` goes to the [gateway](https://github.com/AF2B/fintrack-gateway) on port
8080; [fintrack](https://github.com/AF2B/fintrack) starts every service at once.
`make` lists every target; `make ci` is what the pipeline runs.

## Architecture

Each layer only talks to the next one. A page never calls `lib/api`, and never has a
loose text.

```mermaid
flowchart TD
  router["router<br/>address"] --> pages["pages<br/>what is on the screen"]
  pages --> constants["constants<br/>every text"]
  pages --> hooks["hooks<br/>data and state"]
  hooks --> api["lib/api<br/>requests and validation"]
  api -->|/api| gateway[fintrack-gateway]
```

What is on the server lives in TanStack Query. Zustand keeps only the month being
shown, which every page shares, and the scenario of the simulator.

What happens when a person changes something:

```mermaid
flowchart TD
  submit([Person saves a form]) --> read{{"Can the amount be read?"}}
  read -->|no| field[The field says what to type]
  read -->|yes| send["Sends it. Something new has a key,<br/>the same on every attempt"]
  send --> answer{{"Did the server accept it?"}}
  answer -->|yes| reload[Reloads what is on the screen]
  reload --> close([Closes the window, the focus returns])
  answer -->|no| explain["Explains the error code<br/>and marks the refused fields"]
  explain --> submit
```

A statement of the bank is reviewed before it is recorded. The server keeps nothing
in between: the lines are in the browser until the person saves them.

```mermaid
flowchart TD
  file([Person chooses files]) --> review["Server reads them and records nothing"]
  review --> lines["Every line, with a suggested category.<br/>What is already recorded starts out"]
  lines --> chosen["Person marks lines and changes categories"]
  chosen --> batch{{"Did the server accept all of them?"}}
  batch -->|yes| month([Shows the last month of the file])
  batch -->|no| lines
```

A fiscal coupon goes the same way: it is read first, and recorded once the person agrees.
A browser that does not read QR codes takes the link, and an office that asks for a
confirmation takes the saved page.

```mermaid
flowchart TD
  code([Camera, link or file]) --> coupon["Server reads the coupon and records nothing"]
  coupon --> known{{"Is it already recorded?"}}
  known -->|yes| where([Says in which entry])
  known -->|no| similar{{"Is there an expense of the same amount, close to the day?"}}
  similar -->|yes| choice["Offers it first, so that nothing counts twice"]
  similar -->|no| entry["Prepares a new entry"]
  choice --> items([Items go to the entry, and to the page of prices])
  entry --> items
```

## Container

`make image` builds the site and puts it behind nginx, which also sends `/api` to
the gateway.

| Variable          | Default        | Meaning                                                                   |
| ----------------- | -------------- | ------------------------------------------------------------------------- |
| `GATEWAY_ADDRESS` | `gateway:8080` | Host and port of the gateway. In Kubernetes, the full name of the service |

`/fonts`, `/icons`, `/favicon.svg` and `/manifest.json` have fixed addresses and nothing
personal: the login proxy may serve them to anyone.

The image listens on 8080, answers `/healthz` and runs with a read-only disk and a
writable `/tmp`. Only the login proxy may reach it: the gateway trusts the
`X-Forwarded-Email` that arrives here.

## Rules

- The site never calculates money: it shows the cents the services send.
- A page reads data through a hook, and only a hook calls `lib/api`.
- Every answer is validated before it becomes a type.

## Pipeline

The design system is a private repository. The pipeline only runs the checks when
the secret `DESIGN_SYSTEM_TOKEN` exists: a token that reads
`AF2B/borba-design-system` and nothing else. Without it, the run says that nothing
was checked.

## Versions

Tags are `v1`, `v2`, `v3`... The implementation before `v2` kept everything in the
browser and lives on [GitLab](https://gitlab.com/andre.borbaaf2b/fintrack-web).
