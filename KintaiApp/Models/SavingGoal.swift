import Foundation
import SwiftData

/// 貯金目標・欲しいもの
@Model
final class SavingGoal {
    var name: String = ""
    var targetAmount: Int = 0
    var savedAmount: Int = 0
    var deadline: Date?
    var monthlyTarget: Int = 0
    var memo: String = ""
    var symbolName: String = "gift.fill"
    @Attribute(.externalStorage) var imageData: Data?
    var createdAt: Date = Date()
    /// 「サンプルデータで試す」で入れたものか（消すときの目印）
    var isSample: Bool = false

    init(name: String,
         targetAmount: Int,
         savedAmount: Int = 0,
         deadline: Date? = nil,
         monthlyTarget: Int = 0,
         symbolName: String = "gift.fill") {
        self.name = name
        self.targetAmount = targetAmount
        self.savedAmount = savedAmount
        self.deadline = deadline
        self.monthlyTarget = monthlyTarget
        self.symbolName = symbolName
        self.createdAt = Date()
    }

    var remaining: Int { max(0, targetAmount - savedAmount) }

    var progress: Double {
        guard targetAmount > 0 else { return 0 }
        return min(1, Double(savedAmount) / Double(targetAmount))
    }

    var isAchieved: Bool { targetAmount > 0 && savedAmount >= targetAmount }
}
