# Plan: scoped Dokploy member key for agents

Status: future work, not a priority. Nothing is built.

## Goal

Agents today call Dokploy with the operator's admin API key. `agentDeployPolicy` limits what the CLI sends, but it runs client-side as the operator's OS user, so an agent that reads the config file or calls the API directly has full admin rights. A server-scoped key closes that gap: Dokploy itself refuses anything outside the agents' projects and services, whatever the client does.

## What Dokploy supports (checked against v0.31.0)

- API keys carry no scope of their own. A key acts as the user who created it, with that user's role and access lists, read at request time (`packages/server/src/lib/auth.ts`). The key form in the UI has no permission fields
- a `member` gets per-project and per-service access plus legacy toggles (`accessedProjects`, `accessedServices`, `accessedEnvironments`, `accessedServers`, `accessedGitProviders`, `canCreateServices`, `canAccessToDocker`, `canAccessToTraefikFiles`, ...), set with `user.assignPermissions`. Service calls check them in `checkServiceAccess` / `checkServicePermissionAndAccess` (`packages/server/src/services/permission.ts`)
- services a member creates are added to its `accessedServices` automatically
- custom roles need an enterprise license; the built-in `member` role plus toggles is enough here

## Automation with the admin key

All steps exist in the API on self-hosted instances:

1. `user.createUserWithCredentials` (`email`, `password`, `role: "member"`) creates the member. Admin keys hold `member.create`. No email verification on self-hosted, so a placeholder address works
2. `user.assignPermissions` sets the access lists and toggles
3. keys belong to their creator, so the admin key cannot mint one for the member. Sign in as the member (`POST /api/auth/sign-in/email`), then call `user.createApiKey` with `metadata.organizationId`, as the UI does
4. write the member key into the agents' config and discard the generated password

Proposed shape: one rerunnable command (for example `just agent-member sync`) that reads the admin key from the shell env, never from the config, and syncs the member's access lists from `agentDeployPolicy` (deploy projects plus expanded applications). Default to a dry run that prints the access it would set; create or change nothing without an explicit flag. Rerunning picks up services the operator added by hand.

## What agents lose with a member key

- admin-only or org-level reads: `server all|one`, `registry all`, `destination all`, `settings check-infrastructure-health`, `settings get-traefik-ports`
- Docker container listings and Traefik file reads, unless those toggles are enabled
- approved writes outside the member's access: the approval dialog still opens, but the server refuses the call. Grant the member the service instead

Update the consumer skill so agents ask the operator for registry and server ids instead of listing them.

## Open questions

- member email and display name
- access scope: everything `agentDeployPolicy` covers, or deploy projects only
- whether the sync removes the admin key from the config once the member key is verified, or leaves that to the operator. Never revoke the admin key automatically; other sessions may be mid-deploy with it
- whether a second, admin-only key path is worth building (for example a Keychain item behind the approval dialog). Agents run as the same OS user, so this protects less than it seems; prefer granting the member more access

## Prerequisite

The win depends on the admin key leaving every file agents can read. Keep it in a password manager and export it only to run the sync.
