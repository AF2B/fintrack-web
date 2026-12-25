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
