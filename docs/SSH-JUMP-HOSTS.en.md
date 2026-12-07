# SSH jump-host requirements and troubleshooting

[简体中文](SSH-JUMP-HOSTS.md) · English · [User guide](../README.en.md#ssh-connections)

MyTerm uses OpenSSH jump chains. For “Mac → jump A → jump B → destination”, **each forwarding jump** must meet these conditions. The destination must separately permit the terminal or SFTP services you need.

## Requirements

| Check | Requirement |
| --- | --- |
| SSH entry | sshd listens on the configured port, reachable from the Mac or preceding hop. Port 22 is not mandatory. |
| Next-hop network | Each jump can reach the next SSH endpoint. Hostnames must resolve where that connection originates. Check routing and outbound/inbound firewall rules. |
| Authentication | Each endpoint accepts its configured user and authentication method, including any interactive/MFA requirements. Check account expiry/lockout and source access rules. Authenticate to the destination separately too. |
| TCP forwarding | Common setting: `AllowTcpForwarding yes`. Supported OpenSSH versions also allow `local` for this use; `remote` alone is insufficient. An existing effective default may already permit it. |
| Forwarding prohibition | `DisableForwarding yes` blocks forwarding despite `AllowTcpForwarding yes`. |
| Destination restrictions | `PermitOpen`, when configured, must permit the next requested host and port. Do not assume a hostname and its IP are interchangeable. |
| User/key policy | Check `Include`, `Match`, user/group rules, key restrictions (`no-port-forwarding`, `restrict`, `permitopen`) and certificate permissions. All applicable restrictions matter. |
| Compatibility and identity | Local OpenSSH must negotiate authentication, host-key and key-exchange algorithms with every endpoint. Investigate identity/key-change prompts; disabling verification or enabling obsolete algorithms is not a general fix. |

See [OpenSSH forwarding options](https://man.openbsd.org/sshd_config.5#AllowTcpForwarding) and [authorized_keys restrictions](https://man.openbsd.org/sshd.8#AUTHORIZED_KEYS_FILE_FORMAT).

## Configuration and verification

This common setting belongs to the **jump host’s SSH server**, not the Mac’s client `~/.ssh/config`:

```text
AllowTcpForwarding yes
```

Typical server files are `/etc/ssh/sshd_config` on Unix/Linux and `%ProgramData%\ssh\sshd_config` on Windows OpenSSH. Actual service arguments and included files determine the configuration used. See [Microsoft’s Windows configuration guide](https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh-server-configuration).

Have the administrator validate syntax with `sshd -t` and inspect effective settings with `sshd -T`. For `Match` rules, supply actual connection conditions with `-C`; use the service’s `-f` when it has a custom file. Reload/restart sshd using that system’s service manager, then test a new connection. Appending duplicate lines may not change effective values. See the [sshd options](https://man.openbsd.org/sshd.8#SYNOPSIS).

Permission can be limited to the forwarding account and necessary destinations rather than enabling unrestricted forwarding globally. A key’s `restrict` disables forwarding by default; administrators can re-enable it with `port-forwarding` and constrain destinations with `permitopen`, rather than removing every restriction.

For Windows administrator accounts, also verify the actual public-key file and ACL. The default may be `%ProgramData%\ssh\administrators_authorized_keys` rather than the user’s `.ssh/authorized_keys`; see Microsoft’s guide above.

## Features not required for a forwarding-only jump

Shell, PTY, SFTP, X11, agent forwarding and root login are unnecessary on a forwarding-only jump. Destination private keys need not be copied there. MyTerm’s detailed jump configuration disables agent/X11 forwarding; local OpenSSH handles each endpoint’s authentication.

`MaxSessions 0` may still allow forwarding, so it alone does not disqualify a jump. Destinations providing terminals or SFTP need the corresponding sessions enabled. [OpenSSH MaxSessions](https://man.openbsd.org/sshd_config.5#MaxSessions)

## When a successful test is not enough

MyTerm’s Test Connection verifies SSH reachability/authentication to the tested node, through preceding hops when a route is selected. **It does not test that node’s forwarding to the next hop.** Also connect to the final destination.

| Symptom | Start with |
| --- | --- |
| Login succeeds, then `administratively prohibited` | Forwarding, destination and key restrictions on the failing forwarding hop, not just the first jump. |
| `Connection refused` | The reported endpoint’s address, port, listener and rejecting firewall rules. |
| Timeout, no route or DNS error | Routing, DNS, firewall and addressing for that connection segment. |
| `Permission denied` | That endpoint’s user, credentials, account status and authentication policy. |
| Disconnect during authentication or intermittent refusal | Authentication deadlines, connection-rate/concurrency limits and server logs. |

These are starting points, not unique diagnoses. Enable SSH debugging in MyTerm to locate the failing node and correlate server logs with the administrator. Client proxy/password changes cannot override server forwarding policy.
