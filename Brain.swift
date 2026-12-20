import Foundation

enum BrainError: Error {
    case notConfigured
    case network
    case server(Int)
    case badReply

    var message: String {
        switch self {
        case .notConfigured: return "Mantén pulsada mi cara para configurar mi cerebro."
        case .network: return "No pude conectarme. Revisa el Wi-Fi."
        case .server(let code): return "Mi cerebro respondió con error (\(code))."
        case .badReply: return "No entendí la respuesta de mi cerebro."
        }
    }
}

final class Brain {
    private var history: [[String: String]] = []

    var endpoint: String {
        get { return UserDefaults.standard.string(forKey: "endpoint") ?? "" }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "endpoint") }
    }

    var key: String {
        get { return UserDefaults.standard.string(forKey: "key") ?? "" }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "key") }
    }

    func ask(_ text: String, completion: @escaping (Result<String, BrainError>) -> Void) {
        guard endpoint.hasPrefix("http"), let url = URL(string: endpoint) else {
            completion(.failure(.notConfigured))
            return
        }
        history.append(["role": "user", "content": text])
        if history.count > 12 { history.removeFirst(history.count - 12) }
        while let first = history.first, first["role"] != "user" { history.removeFirst() }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 30
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !key.isEmpty { req.setValue(key, forHTTPHeaderField: "x-charm-key") }
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["messages": history], options: [])

        URLSession.shared.dataTask(with: req) { [weak self] data, resp, err in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if err != nil || data == nil {
                    self.history.removeLast()
                    completion(.failure(.network))
                    return
                }
                if let http = resp as? HTTPURLResponse, http.statusCode != 200 {
                    self.history.removeLast()
                    completion(.failure(.server(http.statusCode)))
                    return
                }
                guard let obj = (try? JSONSerialization.jsonObject(with: data!, options: [])) as? [String: Any],
                      let reply = obj["reply"] as? String, !reply.isEmpty else {
                    self.history.removeLast()
                    completion(.failure(.badReply))
                    return
                }
                self.history.append(["role": "assistant", "content": reply])
                completion(.success(reply))
            }
        }.resume()
    }
}
