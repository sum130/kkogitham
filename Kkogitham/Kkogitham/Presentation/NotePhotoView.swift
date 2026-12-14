//
//  NotePhotoView.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/11/26.
//

import SwiftUI
import UIKit

import SwiftUI
import UIKit

struct NotePhotoView: View {
    let data: Data
    var maxHeight: CGFloat = 240
    var fill = false
    
    @State private var image: UIImage?
    
    var body: some View {
        Group {
            if let image {
                if fill {
                    Color.clear
                        .overlay {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                        }
                        .clipped()
                } else {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: maxHeight)
                }
            } else if fill {
                Color(.secondarySystemFill)
            } else {
                Color(.secondarySystemFill)
                    .frame(height: 120)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: fill ? 0 : 12))
        .task(id: data.count) { image = UIImage(data: data) }
    }
}
