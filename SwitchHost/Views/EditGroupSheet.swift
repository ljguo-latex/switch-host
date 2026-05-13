import SwiftUI

struct EditGroupSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var groupName: String
    let onSave: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("新建分组")
                .font(.headline)

            TextField("分组名称（如：dev, staging）", text: $groupName)
                .textFieldStyle(.roundedBorder)
                .frame(width: 280)
                .onSubmit { save() }

            HStack {
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("确定") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(groupName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(24)
    }

    private func save() {
        onSave()
        dismiss()
    }
}

struct EditGroupSheetEditing: View {
    @Environment(\.dismiss) private var dismiss
    let group: HostGroup
    let onSave: (String) -> Void
    @State private var name: String

    init(group: HostGroup, onSave: @escaping (String) -> Void) {
        self.group = group
        self.onSave = onSave
        self._name = State(initialValue: group.name)
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("重命名分组")
                .font(.headline)

            TextField("分组名称", text: $name)
                .textFieldStyle(.roundedBorder)
                .frame(width: 280)
                .onSubmit { save() }

            HStack {
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("确定") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(24)
    }

    private func save() {
        onSave(name.trimmingCharacters(in: .whitespaces))
        dismiss()
    }
}
