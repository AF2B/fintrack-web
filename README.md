# fintrack-web

The screens of FinTrack: entries, commitments, accounts, charts, prices, goals, history,
what changed and the simulator of decisions, in ClojureScript with
[Replicant](https://replicant.fun) and the BORBA design system.

[![Quality](https://github.com/AF2B/fintrack-web/actions/workflows/quality.yml/badge.svg?branch=main)](https://github.com/AF2B/fintrack-web/actions/workflows/quality.yml)
[![Tests](https://github.com/AF2B/fintrack-web/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/AF2B/fintrack-web/actions/workflows/test.yml)
[![Documentation](https://github.com/AF2B/fintrack-web/actions/workflows/docs.yml/badge.svg?branch=main)](https://github.com/AF2B/fintrack-web/actions/workflows/docs.yml)
[![Security](https://github.com/AF2B/fintrack-web/actions/workflows/security.yml/badge.svg?branch=main)](https://github.com/AF2B/fintrack-web/actions/workflows/security.yml)
[![Version](https://img.shields.io/github/v/tag/AF2B/fintrack-web?label=version)](https://github.com/AF2B/fintrack-web/tags)

- [Run](#run)
- [Architecture](#architecture)
- [Contract](#contract)
- [The final site](#the-final-site)
- [Rules](#rules)
- [Pipelines](#pipelines)
- [Versions](#versions)

## Run

```bash
make install
make run    # http://localhost:5173
```

`/api` goes to the [gateway](https://github.com/AF2B/fintrack-gateway) on port 8080, or to
the address in `GATEWAY`; [fintrack](https://github.com/AF2B/fintrack) starts every service
at once. `make` lists every target; `make ci` is what the pipelines run.

It needs Java 25, the [Clojure CLI](https://clojure.org/guides/install_clojure),
[babashka](https://babashka.org), Node and Docker. No package comes from npm.

## Architecture

The whole site is one value, the state, and two pure functions: one draws the page from the
state, and the other receives an action and returns the next state with the effects to
perform. Both are `.cljc`, so the tests run them on the JVM and in JavaScript. Only
`app.cljs` touches the browser.

```mermaid
flowchart LR
  state[(State)] --> view["frame/view<br/>the page, as data"]
  view --> replicant["Replicant<br/>changes the document"]
  replicant -->|a person does something| action([Action])
  action --> step["program/step<br/>next state and effects"]
  step --> state
  step --> effects["app.cljs<br/>network, storage, focus, files"]
  effects -->|the answer is another action| action
```

Each folder only knows the ones below it. A page declares the values that it needs, draws
them and names the actions of its controls. It never builds a request, and never has a
loose text.

```mermaid
flowchart TD
  app["app and browser<br/>effects, and the only JavaScript"] --> program["program and frame<br/>every action, title and menu"]
  program --> page["page<br/>one namespace for each page"]
  page --> part["part<br/>what several pages share"]
  part --> ui["ui<br/>tables, forms, windows, charts and every text"]
  page --> state["state<br/>values on the screen, tasks, windows and what waits"]
  part --> state
  ui --> state
  state --> server["server<br/>requests and the reading of each answer"]
  server --> value["value<br/>money, dates and shares"]
  ui --> value
  app -->|/api| gateway[fintrack-gateway]
```

A value on the screen is always in one of the phases below, and every page draws all of
them. Parts that need the same value share one request, which is cancelled when nobody
needs it anymore.

```mermaid
stateDiagram-v2
  [*] --> loading: someone needs it
  loading --> loaded: the answer came
  loading --> failed: no answer
  failed --> loading: try again
  loaded --> stale: a new read failed
  stale --> loaded: the next one worked
```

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

Everything that changed the entries can be undone, and a month can be seen as it was:

```mermaid
flowchart TD
  page([Alterações]) --> day["A month at the end of a day,<br/>beside now or another day"]
  page --> actions["What was done, the newest first"]
  actions --> last{{"Did a newer action<br/>touch the same entries?"}}
  last -->|yes| wait([The newer one has to be undone first])
  last -->|no| undo["Undoing puts the entries back,<br/>and is a new action of the list"]
  undo --> actions
```

A new entry does not need a network. The browser remembers the months, the categories and
the accounts of the last time, and a service worker keeps the files of the site:

```mermaid
flowchart TD
  save([Person saves a new entry]) --> network{{"Did the request arrive?"}}
  network -->|yes| recorded([The entry is in its month])
  network -->|no| outbox["Waits in this browser, with the key of the request"]
  outbox --> back["The network is back, the person returns,<br/>or half a minute passes"]
  back --> same{{"Is it the same person?"}}
  same -->|no| outbox
  same -->|yes| answer{{"Did the services accept it?"}}
  answer -->|"yes, once for each key"| recorded
  answer -->|"no, such as in a closed month"| refused["Stays in the sheet with the reason"]
  refused -->|changed| network
  refused -->|discarded| gone([Gone])
```

Only new entries wait: to change or delete one, the site needs the services. A browser only
keeps the site when its address is `https` or `localhost`.

## Contract

The folder `contract` has an example of every answer that the services give, with made-up
data. The tests read each one and write it back, and the simulated browser uses the same
files: a name that changes on one side breaks the tests.

## The final site

`make bundle` packs the site in `fintrack-site.tar.gz`. The program of
[fintrack](https://github.com/AF2B/fintrack) carries that file inside, serves it and sends
`/api` to the gateway. Each version has its file in the
[releases](https://github.com/AF2B/fintrack-web/releases).

The build is in `tooling`, in [babashka](https://babashka.org): it joins the program that
ClojureScript compiled, the style sheets and the fonts. The name of a program or of a sheet
changes with its content.

`/sw.js` is the service worker, from `worker.cljs`. The build adds the list of the files of
that version.

`/fonts`, `/icons`, `/favicon.svg` and `/manifest.json` have fixed addresses and nothing
personal: the login proxy may serve them to anyone.

Only the final build needs the design system, which is a private repository. Everything
else, the tests included, works without it.

## Rules

- The site never calculates money: it shows the cents that the services send.
- A closed set is defined once, and a `case` on it has no default: an unknown value fails.
- Every answer is read field by field before a page sees it. What is not in the contract is
  refused.
- JavaScript is only called in `browser`, `app.cljs` and `worker.cljs`.
- The style is plain CSS with the tokens of the design system. The tests compare the classes
  of the pages with the ones of the style sheets, in both directions.

The tests open the site in a simulated browser that runs the same two functions: they find a
control by its role and its name, as a person does, and never by a class or by the state.

## Pipelines

| Pipeline | What it does |
|---|---|
| [Quality](.github/workflows/quality.yml) | format, lint, conventions and no reflection |
| [Tests](.github/workflows/test.yml) | every test, on the JVM and in JavaScript, and a program without any warning |
| [Documentation](.github/workflows/docs.yml) | links |
| [Security](.github/workflows/security.yml) | secrets in the history and known vulnerabilities |

They are written once, in [`fintrack`](https://github.com/AF2B/fintrack/tree/main/.github/workflows),
and each one runs targets of `make`.

## Versions

Tags are `v1`, `v2`, `v3`... and [CHANGELOG.md](CHANGELOG.md) says what each one brought.
The implementation before `v2` kept everything in the browser and lives on
[GitLab](https://gitlab.com/andre.borbaaf2b/fintrack-web); the one from `v2` to `v73` was
written in React, and the one until `v79` in PureScript.
