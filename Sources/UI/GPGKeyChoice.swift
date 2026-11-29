import SwiftUI

/// Setup 3's "Me, with my own GPG key": the keys that sign in a picker, and the ones that expired or were revoked
/// greyed out beside it with why, so a key that stopped working never looks like one that works.
struct GPGKeyChoice: View {
    let keys: [GitHub.GPGKey]
    @Binding var selection: String

    var body: some View {
        let usable = keys.filter(\.canSign)
        if keys.isEmpty {
            Text("No GPG key on this Mac can sign. Pick another option.")
        } else {
            VStack(alignment: .leading, spacing: 6) {
                if !usable.isEmpty {
                    Picker("Key", selection: $selection) {
                        if selection.isEmpty { Text("Choose…").tag("") }
                        ForEach(usable) { Text($0.label).tag($0.id) }
                    }
                    .fixedSize()
                }
                ForEach(keys.filter { !$0.canSign }) { k in
                    Text("\(k.label) · \(k.note ?? "")").foregroundStyle(Theme.textMuted)
                }
                if !usable.isEmpty {
                    Text("Your key must already be on your GitHub account for commits to show as Verified.")
                }
            }
        }
    }
}

/// Why signing isn't ready, its one fix, and the way on without signing.
struct SigningProblemBox: View {
    let problem: SigningProblem
    let fix: () -> Void
    let unsigned: () -> Void

    var body: some View {
        Notice(title: problem.text) {
            HStack(spacing: 16) {
                Button(problem.fixTitle, action: fix).buttonStyle(ForgeButton(kind: .fix))
                Button(SigningProblem.unsignedTitle, action: unsigned).buttonStyle(ForgeButton(kind: .plain))
            }
        }
        .frame(maxWidth: 640, alignment: .leading)
        .padding(.top, 14)
    }
}
