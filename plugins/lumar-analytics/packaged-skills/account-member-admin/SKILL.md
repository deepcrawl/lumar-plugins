---
name: account-member-admin
description: Manage who is on a Lumar account and its account-wide settings. Use when someone asks to invite, add, remove or change the role of a team member, resend an invite, see who has access, or change the account's country, time zone, API callback or crawl proxy.
---

# Account Member Admin

Every write here needs the Admin role on the account, through `account:admin`. Lumar staff can act on any account.

## Find the account and the member

1. Resolve the account with `lumar_get_me` (or `lumar_search_accounts` for staff).
2. `account_list_members` lists each member's `userId`, email, `roleCode`, `apps` and project visibility `tags`. Filter with `roleCode` when looking for, say, the Admins. Pass `userId` to the other tools exactly as returned.
3. People invited through SSO are not members until their first sign-in. `account_list_sso_invites` shows the invites sent. Reading them needs the Admin role too.

## Add someone

Pick the path from how the account signs in:

- **The account uses SSO** (`account_get_sso_connection` returns a connection, or members carry a `userSsoClientId`): `account_invite_sso_member` with their email. They join at first sign-in with the connection's default role, or the role their identity-provider groups map to. You cannot pick a role here; change it afterwards, or change the connection's defaults.
- **Email and password:** `account_add_member` with email and `roleCode`, and optionally `apps`. Someone with an existing Lumar password login joins at once; anyone else gets an email to confirm their address. The account's seat limit applies.

If a password member never confirmed (`userEmailValidatedAt` is null), `account_resend_member_invite` sends the email again. It does not resend SSO invites: send a new one.

## Change or remove someone

Confirm with the user before either of these, naming the person and the change.

- `account_update_member` changes `roleCode` and/or `apps`; whichever you omit stays as it is. The member is emailed about a role change. While the account has SSO group role mappings, SSO members' roles come from their groups, so a role change is refused with `SSO_USER_ROLE_MANAGED_BY_SSO_GROUPS`: change the mapping or the person's groups instead. Their apps can still be changed.
- `account_remove_member` takes them out of this account at once, through every session and API key. Their access to other accounts is untouched. Members provisioned by the customer's identity provider (SCIM) are refused: remove them there.

Project visibility tags are a separate tool: `account_set_user_visibility_tags`.

## Account settings

`account_get_settings` reads the settings `account_update_settings` changes:

- `country` (two-letter code) and `timezone` (IANA name).
- The default API callback: the URL Lumar calls when a crawl's reports are ready, for projects without their own. Callback header values are credentials: they are set in the Lumar app, never through MCP, and are never read back. `clearApiCallbackHeaders: true` removes them all, and moving the callback URL to another origin while headers exist is refused unless they are cleared.
- `customProxy`: the proxy the account's crawls go through. It must be a public address.

Below the Admin role the callback URL, its headers and the proxy read as `null` even when they are set, because they can carry credentials. Do not tell such a user the setting is empty.

Pass null to clear the callback, its headers or the proxy. Confirm the change with the user before calling.

The custom logo and the switch that turns AI features off are changed in the Lumar app, not here. Turning AI features off also closes the Lumar MCP Server to the account.
