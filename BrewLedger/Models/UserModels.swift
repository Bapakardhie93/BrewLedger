import Foundation

struct UserResponse: Codable, Identifiable {
    let id: Int
    let fullName: String
    let username: String
    let phoneNumber: String?
    let active: Bool
    let mustChangePassword: Bool
    let lastLogin: String?
    let lastActivity: String?
    let isOnline: Bool?
    let role: RoleResponse

    var normalizedRole: String {
        role.name.normalizedRoleName
    }

    var canActAsManagement: Bool {
        ["MANAGEMENT", "ADMIN"].contains(normalizedRole)
    }
}

struct RoleResponse: Codable, Identifiable {
    let id: Int
    let name: String
    let description: String?
}

struct CreateUserRequest: Codable {
    let fullName: String
    let username: String
    let password: String
    let roleId: Int
    let phoneNumber: String
}

struct UpdateUserRequest: Codable {
    let fullName: String
    let username: String
    let password: String?
    let roleId: Int
    let phoneNumber: String
}
