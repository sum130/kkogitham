//
//  NoteMapView.swift
//  Kkogitham
//

import SwiftUI
import MapKit
import UIKit

struct NoteMapView: View {
    let notes: [Note]

    @State private var viewModel: NoteMapViewModel
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    @Environment(\.openURL) private var openURL

    init(notes: [Note], location: any LocationProviding) {
        self.notes = notes
        _viewModel = State(initialValue: NoteMapViewModel(location: location))
    }

    var body: some View {
        Map(position: $cameraPosition) {
            UserAnnotation { _ in userDot }

            ForEach(notes) { note in
                Annotation(
                    note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName,
                    coordinate: CLLocationCoordinate2D(latitude: note.latitude, longitude: note.longitude)
                ) {
                    CapsuleOrb(isUnlocked: note.isUnlocked)
                        .accessibilityLabel(note.isUnlocked ? "열린 쪽지" : "잠긴 쪽지")
                }
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .mapControls {
            MapUserLocationButton()
            MapCompass()
        }
        .tint(.capsulePurple)
        .safeAreaInset(edge: .top) { statusArea }
        .task { await viewModel.refreshLocation() }
    }

    private var userDot: some View {
        ZStack {
            Circle()
                .fill(Color.capsulePurple.opacity(0.18))
                .frame(width: 48, height: 48)
            Circle()
                .fill(Color.capsulePurple)
                .stroke(.white, lineWidth: 3)
                .frame(width: 18, height: 18)
        }
        .accessibilityLabel("내 위치")
    }

    // MARK: 상단 안내

    @ViewBuilder
    private var statusArea: some View {
        VStack(spacing: 10) {
            switch viewModel.locationStatus {
            case .idle, .measuring:
                HStack(spacing: 8) {
                    ProgressView()
                    Text("현재 위치를 확인하고 있어요")
                }
                .modifier(FloatingPill())

            case .measured:
                refreshButton(title: "새로고침")

            case .failed:
                errorBanner("위치를 확인하지 못했어요. 다시 시도해 주세요")
                refreshButton(title: "다시 시도")

            case .permissionDenied:
                errorBanner("위치 권한이 필요해요")
                Button("설정 열기") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .modifier(FloatingPill())
                refreshButton(title: "다시 시도")
            }
        }
        .font(.footnote.weight(.medium))
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func errorBanner(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.circle")
            .foregroundStyle(Color(red: 0.65, green: 0.15, blue: 0.13))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color(red: 0.98, green: 0.86, blue: 0.84), in: RoundedRectangle(cornerRadius: 12))
    }

    private func refreshButton(title: String) -> some View {
        Button {
            Task { await viewModel.refreshLocation() }
        } label: {
            HStack(spacing: 6) {
                Text(title)
                Image(systemName: "arrow.clockwise")
            }
        }
        .modifier(FloatingPill())
    }
}

/// 지도 위에 떠 있는 캡슐
private struct FloatingPill: ViewModifier {
    func body(content: Content) -> some View {
        content
            .foregroundStyle(.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(.systemBackground), in: Capsule())
            .shadow(color: .black.opacity(0.1), radius: 8, y: 3)
    }
}
