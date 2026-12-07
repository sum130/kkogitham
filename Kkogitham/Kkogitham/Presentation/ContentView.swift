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
    @State private var isDropSheetPresented = false
    @State private var unlockedNoteToPresent: Note?
    
    enum AppTab {
        case map
        case archive
    }
    
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // 메인 지도 탭 (Features/Map/MapView)
            NavigationStack {
                ZStack(alignment: .bottom) {
                    Color(.systemGroupedBackground)
                        .ignoresSafeArea()
                    
                    VStack(spacing: 12) {
                        Image(systemName: "map.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text("지도 화면 준비 중 (저장된 쪽지: \(notes.count)개)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxHeight: .infinity)
                    
                    Button {
                        isDropSheetPresented = true
                    } label: {
                        Label("지금 여기에 쪽지 묻기", systemImage: "plus")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                }
                .navigationTitle("꼬깃함")
                .navigationBarTitleDisplayMode(.inline)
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
                        List(notes) { note in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName)
                                    .font(.headline)
                                Text(note.isUnlocked ? note.content : "반경 50m 안에 도착하면 열려요")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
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
        }
        
        .sheet(isPresented: $isDropSheetPresented) {
            Text("쪽지 작성 시트 (DropSheet)")
                .presentationDetents([.medium, .large])
        }
        .fullScreenCover(item: $unlockedNoteToPresent) { note in
            Text("봉인 해제 모달: \(note.placeName)")
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Note.self, inMemory: true)
}

