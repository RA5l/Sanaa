//
//  UndoTaskTip.swift
//  Sanaa
//
//  Created by Raseel on 12/30/26.
//

import SwiftUI
import TipKit

/// Shown once, the first time a finished task can be given back.
struct UndoTaskTip: Tip {
    @Parameter static var hasFinishedTask: Bool = false

    var title: Text {
        Text("tip.undo.title")
    }

    var message: Text? {
        Text("tip.undo.message")
    }

    var image: Image? {
        Image(systemName: "hand.draw")
    }

    var rules: [Rule] {
        #Rule(Self.$hasFinishedTask) { $0 == true }
    }
}
