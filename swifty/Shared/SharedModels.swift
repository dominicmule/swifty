//
//  SharedModels.swift
//  swifty
//
//  Created by Dominic Mule on 13/08/2025.
//

import Foundation
import AppKit

// MARK: - Error Types
enum ImageProcessingError: Error {
    case invalidImageFormat
    case backgroundRemovalFailed(String)
    case monochromeConversionFailed(String)
    case resizeFailed(String)
    case fileOperationFailed(String)
}

// MARK: - Async Semaphore Helper
actor AsyncSemaphore {
    private var count: Int
    private var waiters: [CheckedContinuation<Void, Never>] = []
    
    init(value: Int) {
        self.count = value
    }
    
    func wait() async {
        if count > 0 {
            count -= 1
        } else {
            await withCheckedContinuation { continuation in
                waiters.append(continuation)
            }
        }
    }
    
    func signal() async {
        if waiters.isEmpty {
            count += 1
        } else {
            let waiter = waiters.removeFirst()
            waiter.resume()
        }
    }
}

// MARK: - AsyncSemaphore Extension for Test Compatibility
extension AsyncSemaphore {
    func wait() {
        Task {
            await wait()
        }
    }
    
    func signal() {
        Task {
            await signal()
        }
    }
}
