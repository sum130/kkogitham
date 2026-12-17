//
//  NearbyAlertPermissionSheet.swift
//  Kkogitham
//

import SwiftUI

struct NearbyAlertPermissionSheet: View {
    @State var viewModel: NearbyAlertPermissionViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 20) {
            switch viewModel.phase {
            case .intro: intro
            case .result: result
            }
        }
        .padding(24)
        .presentationDetents(detents)
        .interactiveDismissDisabled(viewModel.phase == .intro)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, viewModel.phase == .result {
                Task { await viewModel.refresh() }
            }
        }
    }

    /// 안내 화면은 내용이 많아 중간 크기, 결과 화면은 내용만큼만 낮게 보여 준다
    private var detents: Set<PresentationDetent> {
        switch viewModel.phase {
        case .intro: return [.medium]
        case .result: return [.height(viewModel.needsSettings ? 380 : 280)]
        }
    }

    private var intro: some View {
        VStack(spacing: 16) {
            Image(systemName: "bell.badge")
                .font(.system(size: 44))
                .foregroundStyle(Color.capsulePurple)
            Text("근처에 캡슐이 있으면 알려 드릴까요?")
                .font(.title3.bold())
                .multilineTextAlignment(.center)
            Text("앱을 열어 두지 않아도, 캡슐을 남긴 장소 근처에 오면 \"근처에 열 수 있는 캡슐이 있어요\"라고 알려 드려요. 이를 위해 위치를 '항상 허용'하고 알림을 허용해 주세요.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Text("위치는 이 기기 안에서만 쓰고 서버로 보내지 않아요. 거부해도 앱은 그대로 쓸 수 있어요.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
            Button {
                Task { await viewModel.accept() }
            } label: {
                Text("허용하고 계속").frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(.capsulePurple)
            Button("나중에") {
                viewModel.skip()
                dismiss()
            }
            .foregroundStyle(.secondary)
        }
    }

    private var result: some View {
        VStack(spacing: 16) {
            Text(viewModel.needsSettings ? "일부 권한이 꺼져 있어요" : "준비됐어요")
                .font(.title3.bold())
            VStack(alignment: .leading, spacing: 12) {
                statusRow("알림", isOn: viewModel.isNotificationOn)
                statusRow("위치 '항상 허용'", isOn: viewModel.isLocationOn)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if viewModel.needsSettings {
                Text("꺼진 항목이 있으면 근처 알림만 오지 않아요. 설정 앱에서 언제든 켤 수 있어요.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            if viewModel.needsSettings {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                } label: {
                    Text("설정 열기").frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(.capsulePurple)
            }
            Button("닫기") { dismiss() }
                .foregroundStyle(.secondary)
        }
    }

    private func statusRow(_ title: String, isOn: Bool) -> some View {
        HStack {
            Image(systemName: isOn ? "checkmark.circle.fill" : "xmark.circle")
                .foregroundStyle(isOn ? Color.green : Color.secondary)
            Text(title)
            Spacer()
            Text(isOn ? "켜짐" : "꺼짐").foregroundStyle(.secondary)
        }
    }
}
