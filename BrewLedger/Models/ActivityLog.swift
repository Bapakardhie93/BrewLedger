import Foundation

struct ActivityLog: Decodable, Identifiable {
    let id: Int
    let createdAt: String
    let updatedAt: String
    let username: String
    let action: String
    let details: String

    enum CodingKeys: String, CodingKey {
        case id, logId
        case createdAt, timestamp, activityTime, eventTime, occurredAt
        case updatedAt
        case username, userName, createdBy, actorUsername, performedBy
        case action, activity, event, eventType, actionType
        case details, detail, description, message, payload, payloadJson
        case entityType, entityId, tableName, recordId
        case user, actor
    }

    enum UserCodingKeys: String, CodingKey {
        case username, userName, fullName, name
    }

    init(
        id: Int,
        createdAt: String,
        updatedAt: String = "",
        username: String,
        action: String,
        details: String
    ) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.username = username
        self.action = action
        self.details = details
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = container.decodeFlexibleInt(forKeys: [.id, .logId]) ?? 0
        createdAt = container.decodeFirstString(
            forKeys: [.createdAt, .timestamp, .activityTime, .eventTime, .occurredAt]
        ) ?? ""
        updatedAt = container.decodeFirstString(forKeys: [.updatedAt]) ?? createdAt
        username = container.decodeFirstString(
            forKeys: [.username, .userName, .createdBy, .actorUsername, .performedBy]
        ) ?? container.decodeNestedUserName(forKeys: [.user, .actor]) ?? "Sistem"
        action = container.decodeFirstString(
            forKeys: [.action, .activity, .event, .eventType, .actionType]
        ) ?? "ACTIVITY"

        if let details = container.decodeFirstString(
            forKeys: [.details, .detail, .description, .message, .payload, .payloadJson]
        ) {
            self.details = details
        } else {
            self.details = [
                container.decodeFirstString(forKeys: [.entityType, .tableName]),
                container.decodeFirstString(forKeys: [.entityId, .recordId])
            ]
            .compactMap { $0 }
            .joined(separator: " #")
        }
    }
}

struct ActivityLogListResponse: Decodable {
    let logs: [ActivityLog]

    enum CodingKeys: String, CodingKey {
        case data, content, activityLogs, logs, items, results
    }

    init(from decoder: Decoder) throws {
        if let container = try? decoder.singleValueContainer(),
           let logs = try? container.decode([ActivityLog].self) {
            self.logs = logs
            return
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        for key in CodingKeys.allCases {
            if let logs = try? container.decode([ActivityLog].self, forKey: key) {
                self.logs = logs
                return
            }
        }

        throw DecodingError.dataCorrupted(
            .init(
                codingPath: decoder.codingPath,
                debugDescription: "Response log audit tidak berisi array activity logs."
            )
        )
    }
}

private extension ActivityLogListResponse.CodingKeys {
    static var allCases: [Self] {
        [.data, .content, .activityLogs, .logs, .items, .results]
    }
}

private extension KeyedDecodingContainer where K == ActivityLog.CodingKeys {
    func decodeFirstString(forKeys keys: [K]) -> String? {
        for key in keys {
            if let value = try? decodeIfPresent(String.self, forKey: key),
               !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return value
            }
            if let value = try? decodeIfPresent(Int.self, forKey: key) {
                return String(value)
            }
            if let value = try? decodeIfPresent(Double.self, forKey: key) {
                return String(value)
            }
        }
        return nil
    }

    func decodeFlexibleInt(forKeys keys: [K]) -> Int? {
        for key in keys {
            if let value = try? decodeIfPresent(Int.self, forKey: key) {
                return value
            }
            if let value = try? decodeIfPresent(String.self, forKey: key),
               let intValue = Int(value) {
                return intValue
            }
        }
        return nil
    }

    func decodeNestedUserName(forKeys keys: [K]) -> String? {
        for key in keys {
            guard let user = try? nestedContainer(
                keyedBy: ActivityLog.UserCodingKeys.self,
                forKey: key
            ) else { continue }

            for userKey in ActivityLog.UserCodingKeys.allCases {
                if let value = try? user.decodeIfPresent(String.self, forKey: userKey),
                   !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    return value
                }
            }
        }
        return nil
    }
}

private extension ActivityLog.UserCodingKeys {
    static var allCases: [Self] {
        [.username, .userName, .fullName, .name]
    }
}
