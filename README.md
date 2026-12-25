# fintrack-web

The screens of FinTrack: entries, installments, budgets, goals and history of a
person, in the BORBA design system.

## Run

```bash
make install
make run    # http://localhost:5173
```

`/api` goes to the [gateway](https://github.com/AF2B/fintrack-gateway) on port
8080; [fintrack](https://github.com/AF2B/fintrack) starts every service at once.
`make` lists every target; `make ci` is what the pipeline runs.

## Container

`make image` builds the site and puts it behind nginx, which also sends `/api` to
the gateway.

| Variable          | Default        | Meaning                                                                   |
| ----------------- | -------------- | ------------------------------------------------------------------------- |
| `GATEWAY_ADDRESS` | `gateway:8080` | Host and port of the gateway. In Kubernetes, the full name of the service |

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
