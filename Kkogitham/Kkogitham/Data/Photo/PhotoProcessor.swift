//
//  PhotoProcessor.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/11/26.
//

import UIKit

enum PhotoProcessor {
    static let maxDimension: CGFloat = 2000
    static let jpegQueality: CGFloat = 0.8
    
    nonisolated static func process(_ data: Data) async -> Data? {
        await Task.detached(priority: .userInitiated) {
            PhotoProcessor.resizedJPEG(from: data)
        }.value
    }
    
    nonisolated static func resizedJPEG(from data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > 0 else { return nil }
        let ratio = longest > maxDimension ? maxDimension / longest : 1
        let target = CGSize(width: (size.width * ratio).rounded(), height: (size.height * ratio).rounded())
        
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: jpegQueality)
    }
}
