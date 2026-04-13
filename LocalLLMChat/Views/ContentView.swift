import SwiftUI

struct ContentView: View {
    @EnvironmentObject var modelManager: ModelManager
    @StateObject private var chatViewModel: ChatViewModel
    @State private var showModelPicker = false
    @State private var selectedTab = 0
    
    init() {
        // Will be replaced by environmentObject injection workaround
        _chatViewModel = StateObject(wrappedValue: ChatViewModel(modelManager: ModelManager()))
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            ChatView(viewModel: chatViewModel, showModelPicker: $showModelPicker)
                .tabItem {
                    Label("Chat", systemImage: "bubble.left.and.bubble.right")
                }
                .tag(0)
            
            ModelLibraryView()
                .tabItem {
                    Label("Models", systemImage: "cpu")
                }
                .tag(1)
        }
        .sheet(isPresented: $showModelPicker) {
            ModelPickerSheet()
                .environmentObject(modelManager)
        }
    }
}

// MARK: - ContentView with proper env injection
struct ContentViewWrapper: View {
    @EnvironmentObject var modelManager: ModelManager
    
    var body: some View {
        ContentViewInner(modelManager: modelManager)
    }
}

struct ContentViewInner: View {
    @ObservedObject var modelManager: ModelManager
    @StateObject private var chatViewModel: ChatViewModel
    @State private var showModelPicker = false
    @State private var selectedTab = 0
    
    init(modelManager: ModelManager) {
        self.modelManager = modelManager
        _chatViewModel = StateObject(wrappedValue: ChatViewModel(modelManager: modelManager))
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            ChatView(viewModel: chatViewModel, showModelPicker: $showModelPicker)
                .tabItem {
                    Label("Chat", systemImage: "bubble.left.and.bubble.right.fill")
                }
                .tag(0)
            
            ModelLibraryView()
                .tabItem {
                    Label("Models", systemImage: "cpu.fill")
                }
                .tag(1)
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(2)
        }
        .sheet(isPresented: $showModelPicker) {
            ModelPickerSheet()
                .environmentObject(modelManager)
        }
        .onChange(of: selectedTab) { _, _ in }
    }
}
