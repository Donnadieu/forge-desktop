import AppKit
import SwiftUI

/// Setup 3's "Me, with my own GPG key" with a key that expired: it used to be offered like any other, and the test
/// commit then said only "signing failed: Unusable secret key". The recorded lines are what gpg 2.4.8 printed for
/// scratch keys (`gpg --list-secret-keys --with-colons`), key ids in lower case for the identity lint. The real checks
/// make keys in a scratch GNUPGHOME, one that expires after 2 seconds, and never touch the person's own keys.
@MainActor
extension Checks {
    static func gpgKeyChecks(_ check: (String, Bool) -> Void) {
        gpgListChecks(check)
        gpgScreenChecks(check)
        gpgRealKeyChecks(check)
    }

    enum RecordedGPG {
        static let expired = """
            sec:e:255:22:5bbce9155788d370:1795980717:1795980719::u:::sc:::+::ed25519:::0:
            fpr:::::::::38ae902cba96e4c810e604d85bbce9155788d370:
            grp:::::::::efbc7ca2860c713fb834653abf3537521b8fbf9a:
            uid:e::::1795980717::d3f708fce72f90a345fdfbeb3def156dc36881db::Expired Tester <expired@example.test>::::::::::0:
            """
        static let valid = """
            sec:u:255:22:bb2259b37ae48f9d:1795980717:1827516717::u:::scSC:::+::ed25519:::0:
            fpr:::::::::0f7f5c24dd628cd608bc8868bb2259b37ae48f9d:
            grp:::::::::c7d146b358ee33a72ee9513fd8bb4474f940191a:
            uid:u::::1795980717::488af6c4874de26f3f09f0a6ad520e3e37a23ff6::Valid Tester <valid@example.test>::::::::::0:
            """
        /// The primary key only certifies; its signing subkey expired.
        static let subkeyExpired = """
            sec:u:255:22:d657a94c115b9d45:1795980787:1827516787::u:::cC:::+::ed25519:::0:
            fpr:::::::::2a1c7a927a9774c45538da41d657a94c115b9d45:
            uid:u::::1795980787::0da1f81605db42551a78d2cb8a4741c7f7291116::Sub Tester <sub@example.test>::::::::::0:
            ssb:e:255:22:41b1db8fa8febbf6:1795980787:1795980789:::::s:::+::ed25519::
            fpr:::::::::46068a82f637c9a245bcabd241b1db8fa8febbf6:
            """
        static let revoked = """
            sec:r:255:22:0be235c1cb3e225d:1795980790:1827516790::u:::sc:::+::ed25519:::0:
            fpr:::::::::9c4e0be235c1cb3e225d9c4e0be235c1cb3e225d:
            uid:r::::1795980790::0da1f81605db42551a78d2cb8a4741c7f7291117::Rev Tester <rev@example.test>::::::::::0:
            """
        /// Encrypts only: never on the list.
        static let encryptOnly = """
            sec:u:255:22:1111222233334444:1795980790:1827516790::u:::eE:::+::cv25519:::0:
            fpr:::::::::AAAABBBBCCCCDDDDEEEE1111222233334444:
            uid:u::::1795980790::0da1f81605db42551a78d2cb8a4741c7f7291118::Box Tester <box@example.test>::::::::::0:
            """
    }

    static func gpgListChecks(_ check: (String, Bool) -> Void) {
        let keys = GitHub.parseGPGKeys(
            [RecordedGPG.valid, RecordedGPG.expired, RecordedGPG.subkeyExpired, RecordedGPG.revoked, RecordedGPG.encryptOnly].joined(separator: "\n"))
        let byID = Dictionary(keys.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        check("a key that signs is offered", byID["bb2259b37ae48f9d"]?.canSign == true)
        let expired = byID["5bbce9155788d370"]
        let day = GitHub.GPGKey.day(Date(timeIntervalSince1970: 1_795_980_719))
        check("an expired key is listed, but can't be picked", expired != nil && expired?.canSign == false)
        check("and says the day it expired", expired?.note == "expired on \(day)")
        check(
            "its line says so plainly, with gpg's renew command and Forge's key",
            expired?.problemLine
                == "Your GPG key expired on \(day). Renew it (gpg --quick-set-expire 38ae902cba96e4c810e604d85bbce9155788d370 1y), "
                + "put the new public key on GitHub, and try again, or let Forge make a key.")
        let sub = byID["d657a94c115b9d45"]
        check("a key whose signing subkey expired is greyed out too", sub?.canSign == false && sub?.note?.hasPrefix("expired on") == true)
        check(
            "and its renew command names that subkey",
            sub?.renewCommand == "gpg --quick-set-expire 2a1c7a927a9774c45538da41d657a94c115b9d45 1y 46068a82f637c9a245bcabd241b1db8fa8febbf6")
        check("a revoked key is greyed out as revoked", byID["0be235c1cb3e225d"]?.note == "revoked")
        check("a key that only encrypts isn't listed", byID["1111222233334444"] == nil)
        check("gpg's 'Unusable secret key' reads as a key that can't sign", GitHub.isUnusableKeyFailure("gpg: signing failed: Unusable secret key"))
        check("so does KEYEXPIRED", GitHub.isUnusableKeyFailure("[GNUPG:] KEYEXPIRED 1795980719"))
        check("an own key's problem offers Forge's key", SigningProblem(text: "x", fix: .useForgeKey).fixTitle == "Make a key with Forge")
    }

    /// The screen a person sees with an expired key: greyed out with its day, the plain line, Forge's key and unsigned.
    static func gpgScreenChecks(_ check: (String, Bool) -> Void) {
        guard let shot = ScreenRender.shots().first(where: { $0.name == "3-github-gpg-expired" }) else {
            return check("the expired-key screen has a render", false)
        }
        let text = readScreen(RootView(model: ScreenRender.model(for: shot))).joined(separator: " ")
        let words = ["expired on", "Renew it", "Make a key with Forge", SigningProblem.unsignedTitle]
        let missing = words.filter { !text.contains($0) }
        check("the screen says the key expired and offers Forge's key and unsigned commits (missing \(missing))", missing.isEmpty)
    }

    /// Real gpg in a scratch GNUPGHOME: a key made to expire after 2 seconds, and one that lasts a year.
    static func gpgRealKeyChecks(_ check: (String, Bool) -> Void) {
        guard ArchiveCheck.wait(20, { await Tools.run("gpg", ["--version"], timeout: 10) })?.ok == true else {
            FileHandle.standardError.write(Data("gpg-key: gpg isn't on this Mac, the real-key checks were skipped\n".utf8))
            return
        }
        // gpg's agent listens on a socket inside GNUPGHOME, and a socket path is limited to 104 bytes.
        let home = "/tmp/forge-gpg-\(UUID().uuidString.prefix(8))"
        try? FileManager.default.createDirectory(atPath: home, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let env = ["GNUPGHOME": home]
        defer {
            _ = ArchiveCheck.wait(20) { await Tools.run("gpgconf", ["--kill", "gpg-agent"], env: env, timeout: 10) }
            try? FileManager.default.removeItem(atPath: home)
        }
        let gpg = { (args: [String]) in
            ArchiveCheck.wait(60) {
                await Tools.run("gpg", ["--batch", "--pinentry-mode", "loopback", "--passphrase", ""] + args, env: env, timeout: 30)
            }
        }
        let a = gpg(["--quick-gen-key", "Valid Tester <valid@example.test>", "ed25519", "sign", "1y"])
        let b = gpg(["--quick-gen-key", "Expired Tester <expired@example.test>", "ed25519", "sign", "seconds=2"])
        guard a?.ok == true, b?.ok == true else { return check("gpg makes scratch keys (\(b?.reason ?? "no answer"))", false) }
        Thread.sleep(forTimeInterval: 3)

        let keys = ArchiveCheck.wait(30) { await GitHub.gpgKeys(env: env) } ?? []
        let valid = keys.first { $0.email == "valid@example.test" }
        let expired = keys.first { $0.email == "expired@example.test" }
        check("a scratch key that signs is still offered", valid?.canSign == true)
        check("a scratch key that expired is greyed out with its day", expired?.canSign == false && expired?.note?.hasPrefix("expired on ") == true)
        guard let valid, let expired else { return }

        let signs = ArchiveCheck.wait(60) {
            await GitHub.signCheck(name: valid.name, email: valid.email, signing: .ownGPG, key: valid.id, env: env)
        }
        check("the key that signs makes a signed test commit", signs == .some(nil))
        let why = ArchiveCheck.wait(60) {
            await GitHub.signCheck(name: expired.name, email: expired.email, signing: .ownGPG, key: expired.id, env: env)
        }
        guard let failed = why ?? nil else { return check("the expired key's test commit fails", false) }
        check("gpg's words for it read as a key that can't sign (\(failed))", GitHub.isUnusableKeyFailure(failed))
        let line = ArchiveCheck.wait(30) { await GitHub.gpgFailureLine(why: failed, key: expired.id, env: env) } ?? ""
        check(
            "the person reads the day it expired and gpg's renew command, not gpg's words (\(line))",
            line.hasPrefix("Your GPG key expired on ") && line.contains("gpg --quick-set-expire \(expired.fingerprint) 1y")
                && !line.contains("Unusable"))

        // The command the line gives renews it, and the list offers it again.
        _ = gpg(["--quick-set-expire", expired.fingerprint, "1y"])
        let renewed = (ArchiveCheck.wait(30) { await GitHub.gpgKeys(env: env) } ?? []).first { $0.id == expired.id }
        check("after the renew command the key is offered again", renewed?.canSign == true)
    }
}
