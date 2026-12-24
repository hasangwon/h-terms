//
//  FolderNameBuiltInFunction.swift
//  iTerm2SharedARC
//
//  iterm2.folder_name(path:) gives the last part of a path, so a tab can show
//  the folder it is in without the way there:
//
//    \(iterm2.folder_name(path: path?))
//
//  With path?, a session whose folder isn't known yet gives an empty string.
//

import Foundation

@objc(iTermFolderNameBuiltInFunction)
final class FolderNameBuiltInFunction: NSObject {
}

extension FolderNameBuiltInFunction: iTermBuiltInFunctionProtocol {
    static func register() {
        let pathArg = "path"
        let function = iTermBuiltInFunction(
            name: "folder_name",
            arguments: [pathArg: NSString.self],
            optionalArguments: [pathArg],
            defaultValues: [:],
            context: [],
            sideEffectsPlaceholder: nil) { parameters, completion in
                completion((parameters[pathArg] as? NSString)?.lastPathComponent ?? "", nil)
            }
        iTermBuiltInFunctions.sharedInstance().register(function, namespace: "iterm2")
    }
}
