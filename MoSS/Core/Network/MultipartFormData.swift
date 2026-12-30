import Foundation

/// multipart/form-data 요청 본문을 만든다. (사업자 인증 신청, 매장 사진 등록에 사용)
struct MultipartFormData {
    struct FilePart {
        let name: String
        let fileName: String
        let mimeType: String
        let data: Data
    }

    let boundary = "MoSS-\(UUID().uuidString)"
    var fields: [(name: String, value: String)] = []
    var files: [FilePart] = []

    var contentType: String {
        "multipart/form-data; boundary=\(boundary)"
    }

    func makeBody() -> Data {
        var body = Data()
        let lineBreak = "\r\n"

        for field in fields {
            body.appendString("--\(boundary)\(lineBreak)")
            body.appendString("Content-Disposition: form-data; name=\"\(field.name)\"\(lineBreak)\(lineBreak)")
            body.appendString("\(field.value)\(lineBreak)")
        }

        for file in files {
            body.appendString("--\(boundary)\(lineBreak)")
            body.appendString("Content-Disposition: form-data; name=\"\(file.name)\"; filename=\"\(file.fileName)\"\(lineBreak)")
            body.appendString("Content-Type: \(file.mimeType)\(lineBreak)\(lineBreak)")
            body.append(file.data)
            body.appendString(lineBreak)
        }

        body.appendString("--\(boundary)--\(lineBreak)")
        return body
    }

    /// 파일 확장자로 서버가 허용하는 MIME 타입을 고른다.
    static func mimeType(for fileName: String) -> String {
        switch (fileName as NSString).pathExtension.lowercased() {
        case "pdf": return "application/pdf"
        case "png": return "image/png"
        default: return "image/jpeg"
        }
    }
}

private extension Data {
    mutating func appendString(_ string: String) {
        if let data = string.data(using: .utf8) {
            append(data)
        }
    }
}
