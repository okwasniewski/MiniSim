//
//  NSScriptCommand+utils.swift
//  MiniSim
//
//  Created by Oskar Kwasniewski on 18/06/2023.
//

import Cocoa
import Foundation

extension NSScriptCommand {
    func property(forKey key: String) -> Any? {
        evaluatedArguments?[key]
    }

    func encode<T>(_ value: T) throws -> String? where T: Encodable {
        try String(decoding: JSONEncoder().encode(value), as: UTF8.self)
    }
}
