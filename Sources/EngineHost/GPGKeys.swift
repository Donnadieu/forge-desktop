import Foundation

/// The person's own GPG keys for setup's "Me, with my own GPG key". A key that expired or was revoked still shows,
/// greyed out with why, so the person knows what happened to it instead of meeting gpg's "Unusable secret key".
extension GitHub {
    struct GPGKey: Sendable, Hashable, Identifiable {
        /// Why a key can't sign.
        enum Problem: Sendable, Hashable {
            /// Expired on that day (nil when gpg didn't say). `subkey` is the signing subkey's fingerprint when only
            /// that subkey expired.
            case expired(Date?, subkey: String?)
            case revoked
            case cantSign
        }

        let id: String
        let name: String
        let email: String
        var fingerprint = ""
        var problem: Problem? = nil

        var canSign: Bool { problem == nil }
        var label: String { "\(name) <\(email)>" }

        /// The few words beside a greyed-out key.
        var note: String? {
            switch problem {
            case nil: return nil
            case .expired(let d, _): return d.map { "expired on \(GPGKey.day($0))" } ?? "expired"
            case .revoked: return "revoked"
            case .cantSign: return "can't sign"
            }
        }

        /// gpg's own command that renews the key for a year, for the expired-key line.
        var renewCommand: String {
            let who = fingerprint.isEmpty ? id : fingerprint
            if case .expired(_, let sub?) = problem { return "gpg --quick-set-expire \(who) 1y \(sub)" }
            return "gpg --quick-set-expire \(who) 1y"
        }

        /// The plain line for a key that can't sign, and the way forward.
        var problemLine: String? {
            switch problem {
            case nil: return nil
            case .expired(let d, _):
                let when = d.map { " on \(GPGKey.day($0))" } ?? ""
                return "Your GPG key expired\(when). Renew it (\(renewCommand)), put the new public key on GitHub, and try again, "
                    + "or let Forge make a key."
            case .revoked: return "Your GPG key \(label) was revoked, so it can't sign. Pick another key, or let Forge make one."
            case .cantSign: return "gpg says your key \(label) can't sign. Pick another key, or let Forge make one."
            }
        }

        /// One way to write a day everywhere (the engine's pre-card check writes it the same way).
        static func day(_ d: Date) -> String {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = "MMMM d, yyyy"
            return f.string(from: d)
        }
    }

    /// The person's own GPG keys that sign or used to: the ones that can sign, and the ones that expired or were
    /// revoked (marked). `env` is for checks (a scratch `GNUPGHOME`).
    static func gpgKeys(env: [String: String] = [:]) async -> [GPGKey] {
        let r = await Tools.run("gpg", ["--list-secret-keys", "--with-colons"], env: env, timeout: 20)
        return parseGPGKeys(r.out)
    }

    /// Reads `gpg --list-secret-keys --with-colons`. Field 2 is the validity (e expired, r revoked), field 7 the expiry
    /// (seconds), field 12 the capabilities: a lower-case `s` means the key was made to sign, an upper-case `S` on the
    /// `sec` line means it (or one of its subkeys) can sign today.
    static func parseGPGKeys(_ colons: String) -> [GPGKey] {
        struct Block {
            var fields: [String]
            var fingerprint = ""
            var uid: String?
            var subkeys: [(fields: [String], fingerprint: String)] = []
        }
        var blocks: [Block] = []
        var lastWasSub = false
        for line in colons.split(separator: "\n") {
            let f = line.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            guard let kind = f.first, f.count > 11 || kind == "fpr" || kind == "uid" else { continue }
            switch kind {
            case "sec":
                blocks.append(Block(fields: f))
                lastWasSub = false
            case "ssb" where !blocks.isEmpty:
                blocks[blocks.count - 1].subkeys.append((f, ""))
                lastWasSub = true
            case "fpr" where !blocks.isEmpty && f.count > 9:
                if lastWasSub, let i = blocks[blocks.count - 1].subkeys.indices.last {
                    if blocks[blocks.count - 1].subkeys[i].fingerprint.isEmpty { blocks[blocks.count - 1].subkeys[i].fingerprint = f[9] }
                } else if blocks[blocks.count - 1].fingerprint.isEmpty {
                    blocks[blocks.count - 1].fingerprint = f[9]
                }
            case "uid" where !blocks.isEmpty && f.count > 9:
                if blocks[blocks.count - 1].uid == nil { blocks[blocks.count - 1].uid = f[9] }
            default: break
            }
        }
        return blocks.compactMap { b in
            let caps = b.fields[11]
            let signers = b.subkeys.filter { $0.fields.count > 11 && $0.fields[11].lowercased().contains("s") }
            guard caps.lowercased().contains("s") || !signers.isEmpty, let uid = b.uid else { return nil }
            let email = uid.split(separator: "<").last.map { String($0.dropLast()) } ?? ""
            let name = uid.split(separator: "<").first.map { $0.trimmingCharacters(in: .whitespaces) } ?? uid
            var key = GPGKey(id: b.fields[4], name: name, email: email, fingerprint: b.fingerprint)
            key.problem = problem(caps: caps, fields: b.fields, signers: signers)
            return key
        }
    }

    private static func problem(caps: String, fields: [String], signers: [(fields: [String], fingerprint: String)]) -> GPGKey.Problem? {
        if caps.contains("S") { return nil }
        let expiry = { (f: [String]) in TimeInterval(f.count > 6 ? f[6] : "").map { Date(timeIntervalSince1970: $0) } }
        switch fields[1] {
        case "r": return .revoked
        case "e": return .expired(expiry(fields), subkey: nil)
        default: break
        }
        if let s = signers.filter({ $0.fields[1] == "e" }).max(by: { (expiry($0.fields) ?? .distantPast) < (expiry($1.fields) ?? .distantPast) }) {
            return .expired(expiry(s.fields), subkey: s.fingerprint.isEmpty ? nil : s.fingerprint)
        }
        if signers.contains(where: { $0.fields[1] == "r" }) { return .revoked }
        return .cantSign
    }

    /// gpg's words when a key can't sign: expired, revoked, or unusable for some other reason.
    static func isUnusableKeyFailure(_ why: String) -> Bool {
        let w = why.lowercased()
        return w.contains("unusable secret key") || w.contains("keyexpired") || w.contains("expired")
            || w.contains("keyrevoked") || w.contains("revoked")
    }

    /// The line for a test commit that didn't sign with a GPG key: plain words when the key expired or was revoked
    /// (read again from gpg, so a key that expired since the list was read is caught too), else git's own words.
    static func gpgFailureLine(why: String, key: String, env: [String: String] = [:]) async -> String {
        let now = await gpgKeys(env: env).first { $0.id == key || $0.fingerprint == key }
        if let line = now?.problemLine { return line }
        if isUnusableKeyFailure(why) {
            let renew = "gpg --quick-set-expire \(now?.fingerprint ?? key) 1y"
            return "Your GPG key can't sign (gpg says: \(why)). If it expired, renew it (\(renew)), put the new public key on GitHub, "
                + "and try again, or let Forge make a key."
        }
        return "A test commit with your key didn't sign: \(why)"
    }
}
