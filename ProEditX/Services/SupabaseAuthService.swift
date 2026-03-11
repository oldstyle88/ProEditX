//
//  SupabaseAuthService.swift
//  ProEditX
//
//  Supabase Swift SDK: user auth and project sync (JSON layers/presets).
//

import Foundation
import Combine

/// Supabase integration for auth and cloud project sync.
/// Add Supabase via SPM: https://github.com/supabase/supabase-swift
/// Then set SUPABASE_URL and SUPABASE_ANON_KEY in your config.
final class SupabaseAuthService: ObservableObject {
    static let shared = SupabaseAuthService()

    @Published var isSignedIn = false
    @Published var userId: String?
    @Published var errorMessage: String?

    private init() {
        // Initialize Supabase client when SDK is added:
        // supabase = SupabaseClient(supabaseURL: url, supabaseKey: key)
        // isSignedIn = supabase.auth.currentSession != nil
    }

    func signIn(email: String, password: String) async {
        errorMessage = nil
        // await supabase.auth.signIn(email: email, password: password)
        // isSignedIn = true; userId = session.user.id
        isSignedIn = true
        userId = "local-dev"
    }

    func signUp(email: String, password: String) async {
        errorMessage = nil
        // await supabase.auth.signUp(email: email, password: password)
        isSignedIn = true
        userId = "local-dev"
    }

    func signOut() {
        // try? supabase.auth.signOut()
        isSignedIn = false
        userId = nil
    }

    /// Save project (layers + preset refs) to Supabase as JSON.
    func saveProject(_ project: CloudProject) async throws {
        guard let uid = userId else { throw NSError(domain: "ProEditX", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not signed in"]) }
        let data = try JSONEncoder().encode(project)
        // await supabase.from("projects").upsert([["user_id": uid, "id": project.id, "data": data, "updated_at": ISO8601DateFormatter().string(from: Date())]])
    }

    /// List projects for current user.
    func listProjects() async throws -> [CloudProject] {
        guard userId != nil else { return [] }
        // let response = try await supabase.from("projects").select().execute()
        // return try JSONDecoder().decode([CloudProject].self, from: response.data)
        return []
    }

    /// Load a single project by id.
    func loadProject(id: String) async throws -> CloudProject? {
        // let response = try await supabase.from("projects").select().eq("id", value: id).single().execute()
        // return try JSONDecoder().decode(CloudProject.self, from: response.data)
        return nil
    }
}

/// Cloud-synced project: layers + metadata.
struct CloudProject: Codable, Identifiable {
    var id: String
    var name: String
    var layers: [EditLayer]
    var presetIds: [String]
    var mediaType: String
    var createdAt: Date
    var updatedAt: Date
}
