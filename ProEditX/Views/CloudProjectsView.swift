//
//  CloudProjectsView.swift
//  ProEditX
//
//  List/load cloud projects; Supabase sync; sign in/out.
//

import SwiftUI

struct CloudProjectsView: View {
    @EnvironmentObject var auth: SupabaseAuthService
    @State private var projects: [CloudProject] = []
    @State private var isLoading = false
    @State private var error: String?
    @State private var showSignIn = false

    var body: some View {
        NavigationStack {
            Group {
                if auth.isSignedIn {
                    List {
                        ForEach(projects) { project in
                            Button(project.name) {
                                loadProject(project)
                            }
                        }
                    }
                    .refreshable { await fetchProjects() }
                } else {
                    VStack(spacing: 16) {
                        Text("Sign in to sync projects across devices")
                            .multilineTextAlignment(.center)
                            .foregroundColor(.secondary)
                        Button("Sign in") { showSignIn = true }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationTitle("Cloud Projects")
            .toolbar {
                if auth.isSignedIn {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Sign out") { auth.signOut() }
                    }
                }
            }
            .overlay {
                if isLoading {
                    ProgressView()
                }
            }
            .alert("Error", isPresented: .constant(error != nil)) {
                Button("OK") { error = nil }
            } message: {
                if let e = error { Text(e) }
            }
            .sheet(isPresented: $showSignIn) {
                SignInSheet(onDismiss: { showSignIn = false })
            }
        }
        .task {
            if auth.isSignedIn { await fetchProjects() }
        }
    }

    private func fetchProjects() async {
        isLoading = true
        defer { isLoading = false }
        do {
            projects = try await auth.listProjects()
        } catch let e {
            error = e.localizedDescription
        }
    }

    private func loadProject(_ project: CloudProject) {
        // Navigate to photo/video editor with project.layers loaded
        // (e.g. pass to environment or a shared store)
    }
}

struct SignInSheet: View {
    @EnvironmentObject var auth: SupabaseAuthService
    let onDismiss: () -> Void
    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false

    var body: some View {
        NavigationStack {
            Form {
                TextField("Email", text: $email)
                    .textContentType(.emailAddress)
                    .autocapitalization(.none)
                SecureField("Password", text: $password)
                    .textContentType(isSignUp ? .newPassword : .password)
                Button(isSignUp ? "Sign up" : "Sign in") {
                    Task {
                        if isSignUp {
                            await auth.signUp(email: email, password: password)
                        } else {
                            await auth.signIn(email: email, password: password)
                        }
                        onDismiss()
                    }
                }
                .disabled(email.isEmpty || password.isEmpty)
                Button(isSignUp ? "Already have an account? Sign in" : "Create account") {
                    isSignUp.toggle()
                }
            }
            .navigationTitle("Account")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onDismiss() }
                }
            }
        }
    }
}

#Preview {
    CloudProjectsView()
        .environmentObject(SupabaseAuthService.shared)
}
