import SwiftUI

struct MainWindowView: View {
    @Environment(AppState.self) private var appState
    @EnvironmentObject private var helperClient: PrivilegedHelperClient
    @State private var selectedGroupID: UUID?

    var body: some View {
        @Bindable var state = appState

        NavigationSplitView {
            GroupListView(selectedGroupID: $selectedGroupID)
        } detail: {
            if let id = selectedGroupID,
               let idx = appState.groups.firstIndex(where: { $0.id == id }) {
                HostEntryListView(group: $state.groups[idx])
            } else {
                ContentUnavailableView("选择一个组", systemImage: "list.bullet", description: Text("从左侧选择或新建分组"))
            }
        }
        .sheet(isPresented: $state.showHelperInstallSheet) {
            HelperInstallSheet()
        }
        .overlay(alignment: .bottom) {
            if appState.applySuccess {
                StatusBanner(message: "已成功应用 hosts 配置", isError: false)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if let error = appState.applyError {
                StatusBanner(message: error, isError: true)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut, value: appState.applySuccess)
        .animation(.easeInOut, value: appState.applyError)
    }
}

struct StatusBanner: View {
    let message: String
    let isError: Bool

    var body: some View {
        Text(message)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(isError ? Color.red.opacity(0.9) : Color.green.opacity(0.9))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .padding(.bottom, 12)
    }
}
