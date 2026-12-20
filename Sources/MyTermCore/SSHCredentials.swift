import Foundation
import CryptoKit

public protocol PasswordStore {
    func migrateScope(from: String, to: String) throws
    func migrateAccount(from: String, to: String) throws
    func read(_ account: String) throws -> String?
    func save(_ password: String, account: String) throws
    func save(_ password: String, account: String, label: String) throws
    func delete(_ account: String) throws
    func invalidateCachedPassword(_ account: String) throws
}
public extension PasswordStore {
    func migrateScope(from: String, to: String) throws {}
    func migrateAccount(from old: String, to new: String) throws {
        if let value = try read(old) {
            if try read(new) == nil { try save(value, account: new) }
            try delete(old)
        }
    }
    func save(_ password: String, account: String, label: String) throws { try save(password, account: account) }
    func invalidateCachedPassword(_ account: String) throws { try delete(account) }
}
/// Only OpenSSH's ordinary password prompt is reusable. OTPs, key passphrases,
/// host-key confirmations and password-change challenges remain interactive.
public final class SSHPasswordMemory {
    private let scope: String
    private let server: Server
    private let store: PasswordStore
    private let serverName: String
    private let destinationAccount: String?
    private var labels: [String: String] = [:]
    private var attempted = Set<String>()
    private var resolvedAccounts: [String: String] = [:]
    private var pending: [String: String] = [:]
    /// Connection identity only: presentation, forwarding and authentication-method
    /// edits must not orphan a saved password. Keep endpoints/routes isolated.
    public static func scopeIdentifier(for server: Server) throws -> String {
        var identity = Server(id: server.id, host: server.host, user: server.user, port: server.port, jumpHost: server.jumpHost)
        identity.jumpServers = server.jumpServers?.map {
            SSHJumpServer(id: $0.id, host: $0.host, port: $0.port, user: $0.user)
        }
        return try legacyScopeIdentifier(for: identity)
    }
    public static func legacyScopeIdentifier(for server: Server) throws -> String {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        var legacy = server
        legacy.jumpServers = legacy.jumpServers?.map { var hop = $0; hop.profileID = nil; hop.name = nil; return hop }
        return SHA256.hash(data: try encoder.encode(legacy)).map { String(format: "%02x", $0) }.joined()
    }
    public static func migrateLegacy(for server: Server, store: PasswordStore = SQLitePasswordStore()) throws {
        try store.migrateScope(from: legacyScopeIdentifier(for: server), to: scopeIdentifier(for: server))
    }
    public static func destinationAccount(for server: Server) throws -> String {
        guard !server.user.isEmpty else { throw ConfigurationError.invalid("保存 SSH 密码前请填写用户名。") }
        return try scopeIdentifier(for: server) + ":password"
    }
    public init(server: Server, credentialServer: Server? = nil, destinationPasswordAccount: String? = nil, store: PasswordStore = SQLitePasswordStore()) throws {
        try Self.migrateLegacy(for: server, store: store)
        scope = try Self.scopeIdentifier(for: server)
        self.store = store
        self.server = server
        serverName = server.displayName
        destinationAccount = destinationPasswordAccount ?? (try? Self.destinationAccount(for: credentialServer ?? server))
        try migrateJumpPasswords()
        if let destinationAccount {
            for prompt in destinationPrompts where matchesDestination(prompt) {
                try store.migrateAccount(from: scopedAccount(prompt), to: destinationAccount)
            }
        }
    }
    private func migrateJumpPasswords() throws {
        for (index, hop) in (server.jumpServers ?? []).enumerated() {
            guard hop.authentication != .key, !hop.user.isEmpty else { continue }
            for host in [hop.host, "myterm-hop-\(server.id.uuidString.lowercased())-\(index + 1)"] {
                for prompt in ["\(hop.user)@\(host)'s password:", "(\(hop.user)@\(host)) Password:"] {
                    guard SSHJumpCredentials.matchingIndex(prompt: prompt, server: server) == index else { continue }
                    let old = scopedAccount(prompt), shared = try SSHJumpCredentials.account(server: server, index: index)
                    try store.migrateAccount(from: old, to: shared)
                }
            }
        }
    }
    public static func isPassword(_ prompt: String) -> Bool {
        let value = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.range(of: #"^[^\r\n]+@[^\r\n]+'s [Pp]assword:$"#, options: .regularExpression) != nil
            || value.range(of: #"^\([^\r\n]+@[^\r\n]+\) [Pp]assword:$"#, options: .regularExpression) != nil
    }
    private var destinationPrompts: [String] {
        ["\(server.user)@\(server.host)'s password:", "\(server.user)@\(server.host)'s Password:",
         "(\(server.user)@\(server.host)) Password:", "(\(server.user)@\(server.host)) password:"]
    }
    private func matchesDestination(_ prompt: String) -> Bool {
        // Prompts omit ports; never offer a destination secret to an ambiguous hop.
        guard !server.user.isEmpty, server.authentication != .key,
              !(server.jumpServers ?? []).contains(where: { $0.user == server.user && $0.host == server.host }) else { return false }
        return destinationPrompts.contains(prompt.trimmingCharacters(in: .whitespacesAndNewlines))
    }
    // For a direct connection whose username comes from OpenSSH, the actual
    // user must stay in the credential identity even if the prompt style changes.
    private func inferredUserPrompts(_ prompt: String) -> [String] {
        guard server.user.isEmpty, server.effectiveJumpHost == nil, server.authentication != .key else { return [] }
        let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let endpoint: String
        if text.hasSuffix("'s password:") || text.hasSuffix("'s Password:") {
            endpoint = String(text.dropLast("'s password:".count))
        } else if text.hasPrefix("("), text.hasSuffix(") Password:") || text.hasSuffix(") password:") {
            endpoint = String(text.dropFirst().dropLast(") Password:".count))
        } else { return [] }
        guard endpoint.hasSuffix("@" + server.host), endpoint.count > server.host.count + 1 else { return [] }
        return [endpoint + "'s password:", endpoint + "'s Password:", "(" + endpoint + ") Password:", "(" + endpoint + ") password:"]
    }

    private func account(_ prompt: String) -> String {
        if let key = resolvedAccounts[prompt.trimmingCharacters(in: .whitespacesAndNewlines)] { return key }
        if let index = SSHJumpCredentials.matchingIndex(prompt: prompt, server: server),
           let shared = try? SSHJumpCredentials.account(server: server, index: index) { return shared }
        if matchesDestination(prompt), let destinationAccount { return destinationAccount }
        return scopedAccount(prompt)
    }
    private func scopedAccount(_ prompt: String) -> String {
        scope + ":" + SHA256.hash(data: Data(prompt.trimmingCharacters(in: .whitespacesAndNewlines).utf8)).map { String(format: "%02x", $0) }.joined()
    }
    public func wasAttempted(_ prompt: String) -> Bool { attempted.contains(account(prompt)) }
    public func cached(_ prompt: String) throws -> String? {
        guard Self.isPassword(prompt) else { return nil }
        let variants = inferredUserPrompts(prompt)
        if let canonical = variants.first, resolvedAccounts[canonical] == nil {
            // Reuse an existing record in place, including its custom name.
            var selected = scopedAccount(canonical)
            for variant in variants {
                let existing = scopedAccount(variant)
                if try store.read(existing) != nil { selected = existing; break }
            }
            for variant in variants { resolvedAccounts[variant] = selected }
        }
        let key = account(prompt)
        pending[key] = nil // A repeated challenge rejects the last candidate.
        // A second prompt can also be a method change. Retire the candidate
        // for this connection only. A cancelled login must not destroy it.
        guard attempted.insert(key).inserted else { return nil }
        return try store.read(key)
    }
    public func submitted(_ password: String, prompt: String, remember: Bool) {
        guard Self.isPassword(prompt) else { return }
        let key = account(prompt); attempted.insert(key)
        if let index = SSHJumpCredentials.matchingIndex(prompt: prompt, server: server), let hop = server.jumpServers?[index] {
            labels[key] = SSHJumpCredentials.label(hop)
        } else {
            labels[key] = serverName + " · " + prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        pending[key] = remember ? password : nil
    }
    public func authenticated() throws {
        let values = pending; pending.removeAll()
        for (account, value) in values { try store.save(value, account: account, label: labels[account] ?? serverName) }
    }
    public func discard() { pending.removeAll() }
}
