//
//  PhotoProcessorTests.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/11/26.
//

import XCTest
import UIKit
@testable import Kkogitham

final class PhotoProcessorTests: XCTestCase {
    private func jpeg(width: CGFloat, height: CGFloat) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format)
        let image = renderer.image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
        return image.jpegData(compressionQuality: 1)!
    }

    func test_largeImage_isScaledToMaxDimension() throws {
        let output = try XCTUnwrap(PhotoProcessor.resizedJPEG(from: jpeg(width: 4000, height: 2000)))
        let result = try XCTUnwrap(UIImage(data: output))
        XCTAssertEqual(result.size.width, 2000, accuracy: 1)
        XCTAssertEqual(result.size.height, 1000, accuracy: 1)
    }

    func test_smallImage_keepsSize() throws {
        let output = try XCTUnwrap(PhotoProcessor.resizedJPEG(from: jpeg(width: 800, height: 600)))
        let result = try XCTUnwrap(UIImage(data: output))
        XCTAssertEqual(result.size.width, 800, accuracy: 1)
        XCTAssertEqual(result.size.height, 600, accuracy: 1)
    }

    func test_invalidData_returnsNil() {
        XCTAssertNil(PhotoProcessor.resizedJPEG(from: Data([0, 1, 2])))
    }
}
