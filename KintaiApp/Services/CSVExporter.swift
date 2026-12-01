import Foundation
import CoreTransferable
import UniformTypeIdentifiers

/// 勤務記録の CSV 書き出し
@MainActor
enum CSVExporter {
    static func makeCSV(shifts: [Shift]) -> String {
        var lines = ["日付,勤務先,勤務区分,開始,終了,休憩(分),実働(分),額面(円),交通費(円),メモ"]
        for shift in shifts.sorted(by: { $0.start < $1.start }) {
            let pay = shift.estimatedPay
            let row: [String] = [
                JPDate.ymd(shift.start),
                shift.workplace?.name ?? "",
                shift.title,
                shift.isOff ? "" : JPDate.format(shift.start, "HH:mm"),
                shift.isOff ? "" : JPDate.format(shift.end, "yyyy/MM/dd HH:mm"),
                shift.isOff ? "" : String(shift.breakMinutes),
                shift.isOff ? "" : String(pay.workedMinutes),
                String(pay.gross),
                String(pay.transport),
                shift.memo
            ]
            lines.append(row.map(escape).joined(separator: ","))
        }
        return lines.joined(separator: "\r\n")
    }

    static func escape(_ value: String) -> String {
        guard value.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" || $0 == "\r" }) else { return value }
        return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}

/// ShareLink で共有できる CSV ファイル
struct CSVDocument: Transferable {
    let text: String
    let fileName: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { document in
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(document.fileName)
            // Excel で文字化けしないよう BOM 付き UTF-8
            let data = Data(("\u{FEFF}" + document.text).utf8)
            try data.write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }
}
