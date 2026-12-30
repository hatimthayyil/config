# Niks3 on Cloudflare Containers

This directory deploys a single Niks3 server behind a Cloudflare Worker. The
server coordinates uploads, signs narinfo files, and records cache references in
Neon. Nix clients fetch cache objects directly from the public R2 hostname; they
do not traverse the Worker or Container.

Wrangler builds the container image from the upstream release that
`NIKS3_VERSION` pins in the [Dockerfile](Dockerfile). See [Upgrading](#upgrading)
before changing it.

## First-time setup

1. Ensure the Cloudflare account is on a Workers Paid plan, which is required
   for Containers. Create a public custom domain for the existing `niks3` R2
   bucket; it is the stable read URL supplied as `NIKS3_CACHE_URL`.
2. Create an R2 S3 API token with **Object Read & Write** scoped only to the
   `niks3` bucket. Its endpoint is
   `https://<account-id>.r2.cloudflarestorage.com` (or the jurisdictional
   equivalent). Use that endpoint as `NIKS3_S3_ENDPOINT`.
3. Create a least-privilege Cloudflare API token for Wrangler, scoped to this
   account's Workers, Durable Objects, and Containers resources. Store it as
   `CLOUDFLARE_API_TOKEN`; store the owning account ID as
   `CLOUDFLARE_ACCOUNT_ID`.
4. Create a dedicated Neon database and role. Its TLS-enabled connection string
   is `NIKS3_DB`. Use the direct one, without `-pooler` in the host name: the
   server holds session locks while it migrates the database and collects garbage,
   and Neon's pooler doesn't support them.
5. Generate the two Niks3 secrets locally, then store their values through
   SecretSpec:

   ```sh
   nix key generate-secret --key-name cache.example.com-1
   openssl rand -hex 32
   ```

   The first output is `NIKS3_SIGN_KEY`; retain its public-key form for Nix
   clients (`nix key convert-secret-to-public`). The random value is
   `NIKS3_API_TOKEN`.
6. Store `NIKS3_OIDC_CONFIG_JSON` — the OIDC provider config that lets
   GitHub Actions authenticate without a static token (see
   [CI integration](#ci-integration) below).

From the repository root, enter the devenv shell, set every declaration in
[secretspec.toml](../../secretspec.toml), then sync and deploy:

```sh
secretspec check --reason "verify Niks3 deployment secrets"
secretspec run --reason "sync Niks3 Worker secrets" -- ./infra/niks3/scripts/sync-secrets
./infra/niks3/scripts/deploy
```

`sync-secrets` copies only Niks3 runtime values into Cloudflare Worker Secrets.
It never uploads the Cloudflare deployment token or account ID. Wrangler will
refuse deployment while any required Worker secret is absent.

## Client configuration

Use the public R2 custom-domain URL as the substituter and trust the public key
derived above:

```nix
nix.settings = {
  substituters = [ "https://cache.example.com" ];
  trusted-public-keys = [ "cache.example.com-1:<public-key>" ];
};
```

Point upload clients at the deployed Worker URL (`https://niks3.<account>
.workers.dev` initially) and authenticate with `NIKS3_API_TOKEN`.

## CI integration

GitHub Actions authenticates via OIDC, with no static token in the workflow.
`NIKS3_OIDC_CONFIG_JSON` lists who may do what. A token gets the scopes of every
rule it matches, and is refused when it matches none:

```json
{
  "providers": {
    "github": {
      "issuer": "https://token.actions.githubusercontent.com",
      "audience": "https://niks3.<account>.workers.dev",
      "rules": [
        {
          "bound_claims": {
            "repository": ["<owner>/<repo>"],
            "ref": ["refs/heads/main"],
            "event_name": ["push", "schedule", "workflow_dispatch"]
          },
          "scopes": ["write"]
        },
        {
          "bound_claims": {
            "repository": ["<owner>/<repo>"],
            "event_name": ["pull_request"],
            "actor_id": ["<GitHub user ID>"]
          },
          "scopes": ["write"]
        },
        { "bound_subject": [""], "scopes": ["write"], "pins": ["*"] }
      ]
    }
  }
}
```

- `write` allows uploads. Garbage collection and deleting pins need `admin`, which
  `NIKS3_API_TOKEN` always has.
- `write` also allows creating and moving pins. The last rule matches no token and
  reserves every pin name, which leaves pins to `NIKS3_API_TOKEN`.
- `event_name` in the first rule keeps out `pull_request_target`, which also runs
  with `ref` set to the default branch.
- No claim says whether a pull request comes from a fork. GitHub gives no OIDC token
  to pull requests from forks of a public repository, and `actor_id` limits the
  rule to pull request runs that one user started.
- Match on `repository`, not `sub`. Repositories created after 15 July 2026 have
  numeric IDs in `sub`.
- The server signs whatever a `write` token uploads, so every client that trusts the
  cache trusts these workflows.

Servers before 1.10.0 ignore `rules`. They would accept a token from any GitHub
repository, with every permission. Deploy the newer server before storing a value
with `rules`, and restore the older value before going back.

A running container keeps the secrets it started with. After `sync-secrets`, the new
value applies once the container has slept, after 15 minutes without a request, and
started again. `process_start_time_seconds` in `/metrics` shows when it started.

The workflow needs `permissions: id-token: write` and the
[niks3-action](https://github.com/Mic92/niks3-action):

```yaml
permissions:
  id-token: write
steps:
  - uses: actions/checkout@v4
  - uses: cachix/install-nix-action@v27
  - uses: Mic92/niks3-action@v1
    with:
      server-url: https://niks3.<account>.workers.dev
  - run: nix build .#foo
```

## Upgrading

The server migrates the database when it starts, and an older server may not start on
the result. For each upgrade, read the release notes and
[migrations](https://github.com/Mic92/niks3/tree/main/server/pg/migrations) in
between, and check that the Go image in the Dockerfile satisfies upstream's `go.mod`.
Upgrade the server before the clients.

1. Back up the database. In Neon, create a branch from the current data. Also keep a
   dump, with a `pg_dump` at least as new as the Neon server:

   ```sh
   secretspec run --reason "back up the Niks3 database" -- bash -c \
     'nix shell nixpkgs#postgresql_18 -c pg_dump -Fc -f ~/niks3.dump "${NIKS3_DB/-pooler/}"'
   ```

2. Run `./infra/niks3/scripts/deploy`.
3. Check `/readyz` and `/api/cache-config` on the Worker URL, then push a path and
   read it back from the cache.
4. Run no garbage collection until the upgrade is settled. A restored database would
   list objects that it has deleted.

### Going back from 1.20.0 to 1.7.0

1. If `NIKS3_OIDC_CONFIG_JSON` has `rules`, restore the value without them, run
   `sync-secrets`, and wait until the container has started again.
2. Restore the older Dockerfile and deploy it. The server fails to start, because
   1.20.0 changed the return type of a database function.
3. Drop that function. The older server creates its own at the next request:

   ```sh
   secretspec run --reason "return Niks3 to 1.7.0" -- bash -c \
     'nix shell nixpkgs#postgresql_18 -c psql "${NIKS3_DB/-pooler/}" -c "DROP FUNCTION commit_pending_closure(bigint)"'
   ```

This keeps what was uploaded since the upgrade. If the data itself is damaged, restore
the Neon branch instead of step 3. Uploads since the backup then stay in R2 without a
database record, so garbage collection never removes them.

## Garbage collection

Niks3's GC is explicitly triggered, because its retention period is a policy
decision. After choosing one, invoke it from an authenticated operator session,
for example:

```sh
niks3 gc --server-url https://niks3.<account>.workers.dev --older-than 720h
```

An object is deleted only after two runs in a row found it unused, so space is freed
one run late.

Do not schedule GC until that retention policy and the expected cache growth
have been reviewed.
