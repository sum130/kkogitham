//
//  FlippableCard.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/11/26.
//

import SwiftUI

import SwiftUI

struct FlippableCard<Front: View, Back: View>: View, Animatable {
    var angle: Double
    let front: Front
    let back: Back

    init(angle: Double, @ViewBuilder front: () -> Front, @ViewBuilder back: () -> Back) {
        self.angle = angle
        self.front = front()
        self.back = back()
    }

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        let showingFront = angle < 90
        ZStack {
            front
                .opacity(showingFront ? 1 : 0)
                .allowsHitTesting(showingFront)
                .accessibilityHidden(!showingFront)
            back
                .opacity(showingFront ? 0 : 1)
                .allowsHitTesting(!showingFront)
                .accessibilityHidden(showingFront)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
        }
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
    }
}
