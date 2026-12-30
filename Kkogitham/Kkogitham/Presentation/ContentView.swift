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
    /// 작성 화면을 열 요청. 미리 채울 장소 이름을 화면과 한 묶음으로 넘긴다. (따로 두면 화면이 뜰 때 이전 값이 쓰일 수 있다)
    @State private var composeRequest: ComposeRequest?
    @State private var unlockedNoteToPresent: Note?
    @State private var didSaveInCompose = false
    @State private var permissionPrompt: NearbyAlertPermissionViewModel?
    /// 하단 묶음(캡슐 남기기 버튼 + 탭바)의 높이. 지도 카드가 그 위로 올라가도록 알려 준다.
    @State private var bottomBarFrame: CGRect = .zero
    #if DEBUG
    @State private var isDebugPresented = false
    #endif
    
    enum AppTab {
        case map
        case archive
    }

    private let regionResolver = GeocoderRegionNameResolver()
    private let placeSuggester = MapKitPlaceSuggester()

    /// 탭바 컴포넌트(`FloatingTabBar`)와 이 화면의 선택 탭을 이어 준다.
    private var floatingTab: Binding<FloatingTabBar.Tab> {
        Binding(
            get: { selectedTab == .archive ? .archive : .map },
            set: { selectedTab = $0 == .archive ? .archive : .map }
        )
    }
    
    private static let tabBarBottomMargin: CGFloat = 40

    /// 화면 맨 아래에서 탭바 위쪽까지의 높이. (탭바 높이 + 화면 아래 여백)
    private var tabBarTopFromScreenBottom: CGFloat {
        bottomBarFrame.height + Self.tabBarBottomMargin
    }

    /// 보관함 목록이 비워 둘 하단 높이. 안전 영역은 이미 비어 있으므로 그만큼 뺀다.
    private var archiveBottomInset: CGFloat {
        max(0, tabBarTopFromScreenBottom - Self.bottomSafeInset)
    }

    /// 하단 안전 영역 높이. 홈 표시줄이 있는 기기는 약 34, 없는 기기는 0
    private static var bottomSafeInset: CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.keyWindow?.safeAreaInsets.bottom ?? 0
    }

    private var repository: SwiftDataNoteRepository {
        SwiftDataNoteRepository(modelContext: modelContext)
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // 메인 지도 탭 (Features/Map/MapView)
            NavigationStack {
                NoteMapView(
                    notes: notes,
                    location: LocationService.shared,
                    regionResolver: regionResolver,
                    placeSuggester: placeSuggester,
                    onRecord: { place in
                        composeRequest = ComposeRequest(placeName: place?.name ?? "")
                    }
                ) { note in
                    unlockedNoteToPresent = note
                }
                .toolbar(.hidden, for: .navigationBar)
            }
            // 시스템 탭바 숨김은 TabView가 아니라 각 탭의 내용에 걸어야 적용된다.
            .toolbar(.hidden, for: .tabBar)
            .fullScreenCover(item: $composeRequest, onDismiss: presentPermissionPromptIfNeeded) { request in
                DropComposeView(
                    repository: repository,
                    location: LocationService.shared,
                    initialPlaceName: request.placeName,
                    onSaved: { didSaveInCompose = true }
                )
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
            .toolbar(.hidden, for: .tabBar)
            .safeAreaPadding(.bottom, archiveBottomInset)
            .tag(AppTab.archive)
            
        }
        .overlay(alignment: .bottom) {
            VStack(spacing: 12) {
                FloatingTabBar(selection: floatingTab)
                    .padding(.horizontal, 96)
            }
            .background(GeometryReader { proxy in
                Color.clear.preference(key: BottomBarFrameKey.self, value: proxy.frame(in: .global))
            })
            .padding(.bottom, Self.tabBarBottomMargin)
            .ignoresSafeArea(.container, edges: .bottom)
        }
        .onPreferenceChange(BottomBarFrameKey.self) { bottomBarFrame = $0 }
        #if DEBUG
        .overlay(alignment: .topLeading) {
            Button("실측") { isDebugPresented = true }
                .typography(.body3_m_14)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.brandLighten100, in: Capsule())
                .padding(.leading, 16)
                .padding(.top, 8)
        }
        .sheet(isPresented: $isDebugPresented) { GeofenceDebugView() }
        #endif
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

/// 작성 화면을 여는 요청. 주변 가게 카드에서 고른 상호(직접 입력이면 빈 값)를 함께 담는다.
private struct ComposeRequest: Identifiable {
    let id = UUID()
    let placeName: String
}

private struct BottomBarFrameKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = nextValue() }
}
