import UIKit

final class ViewController: UIViewController {
    private let avatar = AvatarView()
    private let textView = UITextView()
    private let talkButton = UIButton(type: .custom)
    private let listener = Listener()
    private let speaker = Speaker()
    private let brain = Brain()
    private var permissionsOK = false
    private var listening = false
    private var busy = false
    private var speaking = false

    override var preferredStatusBarStyle: UIStatusBarStyle { return .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.07, green: 0.09, blue: 0.16, alpha: 1)
        UIApplication.shared.isIdleTimerDisabled = true

        avatar.isUserInteractionEnabled = true
        avatar.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(avatarTapped)))
        avatar.addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(avatarHeld(_:))))
        view.addSubview(avatar)

        textView.isEditable = false
        textView.isSelectable = false
        textView.backgroundColor = .clear
        textView.textColor = .white
        textView.font = UIFont.systemFont(ofSize: 18)
        textView.textAlignment = .center
        view.addSubview(textView)

        talkButton.setTitle("Mantén para hablar", for: .normal)
        talkButton.setTitleColor(.white, for: .normal)
        talkButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)
        talkButton.backgroundColor = UIColor(red: 0.25, green: 0.45, blue: 0.95, alpha: 1)
        talkButton.layer.cornerRadius = 32
        talkButton.addTarget(self, action: #selector(pressDown), for: .touchDown)
        talkButton.addTarget(self, action: #selector(pressUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        view.addSubview(talkButton)

        listener.onPartial = { [weak self] t in self?.setText("Tú: " + t) }
        listener.onFinal = { [weak self] t in self?.handleHeard(t) }
        listener.onError = { [weak self] msg in
            guard let self = self else { return }
            self.listening = false
            self.busy = false
            self.avatar.setMood(.idle)
            self.setText(msg)
        }
        speaker.onFinish = { [weak self] in
            guard let self = self, self.speaking else { return }
            self.speaking = false
            self.busy = false
            self.avatar.setMood(.idle)
        }

        setText(brain.endpoint.isEmpty
                ? "Hola. Mantén pulsada mi cara para configurar mi cerebro."
                : "Hola. Mantén el botón y háblame.")
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        listener.requestPermissions { [weak self] ok in
            self?.permissionsOK = ok
            if !ok { self?.setText("Necesito permiso de micrófono y reconocimiento de voz. Actívalos en Ajustes.") }
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let b = view.bounds
        let top = view.safeAreaInsets.top
        let bottom = view.safeAreaInsets.bottom
        let btnH: CGFloat = 64
        talkButton.frame = CGRect(x: 24, y: b.height - bottom - btnH - 20, width: b.width - 48, height: btnH)
        let textH = b.height * 0.22
        textView.frame = CGRect(x: 16, y: talkButton.frame.minY - textH - 10, width: b.width - 32, height: textH)
        avatar.frame = CGRect(x: 0, y: top + 8, width: b.width, height: textView.frame.minY - top - 16)
    }

    private func setText(_ s: String) {
        textView.text = s
        textView.setContentOffset(.zero, animated: false)
    }

    @objc private func avatarTapped() { avatar.bounce() }

    @objc private func avatarHeld(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began else { return }
        let a = UIAlertController(title: "Cerebro", message: "Dirección del intermediario y clave de acceso", preferredStyle: .alert)
        a.addTextField { [weak self] f in
            f.placeholder = "https://tu-worker.workers.dev"
            f.text = self?.brain.endpoint
            f.autocapitalizationType = .none
            f.autocorrectionType = .no
            f.keyboardType = .URL
        }
        a.addTextField { [weak self] f in
            f.placeholder = "Clave de acceso"
            f.text = self?.brain.key
            f.autocapitalizationType = .none
            f.autocorrectionType = .no
        }
        a.addAction(UIAlertAction(title: "Cancelar", style: .cancel, handler: nil))
        a.addAction(UIAlertAction(title: "Guardar", style: .default) { [weak self, weak a] _ in
            self?.brain.endpoint = a?.textFields?[0].text ?? ""
            self?.brain.key = a?.textFields?[1].text ?? ""
            self?.setText("Listo. Mantén el botón y háblame.")
        })
        present(a, animated: true, completion: nil)
    }

    @objc private func pressDown() {
        if speaking {
            speaking = false
            speaker.stop()
            busy = false
            avatar.setMood(.idle)
        }
        if busy { return }
        guard permissionsOK else {
            listener.requestPermissions { [weak self] ok in
                self?.permissionsOK = ok
                self?.setText(ok ? "Listo. Vuelve a mantener el botón." : "Activa micrófono y reconocimiento de voz en Ajustes.")
            }
            return
        }
        listening = true
        avatar.setMood(.listening)
        setText("Te escucho…")
        listener.start()
    }

    @objc private func pressUp() {
        guard listening else { return }
        listening = false
        busy = true
        avatar.setMood(.thinking)
        listener.stop()
    }

    private func handleHeard(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty {
            busy = false
            avatar.setMood(.idle)
            setText("No te escuché. Mantén el botón y habla.")
            return
        }
        setText("Tú: " + t)
        brain.ask(t) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let reply):
                self.setText(reply)
                self.speaking = true
                self.avatar.setMood(.speaking)
                self.speaker.say(reply)
            case .failure(let e):
                self.busy = false
                self.avatar.setMood(.idle)
                self.setText(e.message)
            }
        }
    }
}
