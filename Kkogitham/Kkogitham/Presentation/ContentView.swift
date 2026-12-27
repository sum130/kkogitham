//
//  ContentView.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/7/26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Note.createdAt, order: .reverse) private var notes: [Note]

    @State private var selectedTab: AppTab = .map
    @State private var isComposePresented = false
    @State private var unlockedNoteToPresent: Note?
    @State private var didSaveInCompose = false
    @State private var permissionPrompt: NearbyAlertPermissionViewModel?
    
    enum AppTab {
        case map
        case archive
        #if DEBUG
        case debug
        #endif
    }
    
    private var repository: SwiftDataNoteRepository {
        SwiftDataNoteRepository(modelContext: modelContext)
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // 메인 지도 탭 (Features/Map/MapView)
            NavigationStack {
                NoteMapView(notes: notes, location: LocationService.shared) { note in
                    unlockedNoteToPresent = note
                }
                    .safeAreaInset(edge: .bottom) {
                        Button {
                            isComposePresented = true
                        } label: {
                            Label("지금 여기에 쪽지 묻기", systemImage: "plus")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.brandMain)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                    }
                .toolbar(.hidden, for: .navigationBar)
            }
            .fullScreenCover(isPresented: $isComposePresented, onDismiss: presentPermissionPromptIfNeeded) {
                DropComposeView(
                    repository: repository,
                    location: LocationService.shared,
                    onSaved: { didSaveInCompose = true }
                )
            }
            .tabItem {
                Label("지도", systemImage: "map")
            }
            .tag(AppTab.map)
            
            
            // 보관함 탭 (Features/Archive/ArchiveView)
            NavigationStack {
                Group {
                    if notes.isEmpty {
                        ContentUnavailableView(
                            "아직 묻은 쪽지가 없어요",
                            systemImage: "envelope.open",
                            description: Text("지도 탭에서 첫 번째 비밀 쪽지를 남겨보세요")
                        )
                    } else {
                        List {
                            ForEach(notes) { note in
                                Button {
                                    unlockedNoteToPresent = note
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName)
                                                .font(.headline)
                                                .foregroundStyle(.primary)
                                            Text(note.isUnlocked ? note.content : "반경 \(Int(GeofencePolicy.provisional.unlockRadiusMeters))m 안에 도착하면 열려요")
                                                .font(.subheadline)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Text(note.isUnlocked ? "열림" : "잠김")
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(note.isUnlocked ? Color.green.opacity(0.15) : Color.orange.opacity(0.15))
                                            .foregroundStyle(note.isUnlocked ? .green : .orange)
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                            .onDelete(perform: deleteNotes)
                        }
                    }
                }
                .navigationTitle("보관함")
                .navigationBarTitleDisplayMode(.inline)
            }
            .tabItem {
                Label("보관함", systemImage: "archivebox")
            }
            .tag(AppTab.archive)
            
            #if DEBUG
            GeofenceDebugView()
                .tabItem { Label("실측", systemImage: "scope") }
                .tag(AppTab.debug)
            #endif
        }
        .sheet(item: $permissionPrompt) { viewModel in
            NearbyAlertPermissionSheet(viewModel: viewModel)
        }
        .fullScreenCover(item: $unlockedNoteToPresent) { note in
            NoteDetailView(note: note, repository: repository, location: LocationService.shared)
        }
    }
    
    /// 캡슐을 저장하고 작성 화면이 닫힌 뒤, 근처 알림 권한 안내를 (처음 한 번만) 보여 준다.
    private func presentPermissionPromptIfNeeded() {
        guard didSaveInCompose else { return }
        didSaveInCompose = false
        Task {
            let viewModel = NearbyAlertPermissionViewModel(permissions: SystemNearbyAlertPermissions())
            if await viewModel.shouldPresent() { permissionPrompt = viewModel }
        }
    }

    private func deleteNotes(at offsets: IndexSet) {
        for index in offsets {
            try? repository.delete(notes[index])
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(try! KkogithamModelContainer.create(isStoredInMemoryOnly: true))
}
