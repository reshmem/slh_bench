import UIKit
import Foundation
import Darwin

@_silgen_name("environ")
private var environ: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>!

private func errnoMessage() -> String {
    String(cString: strerror(errno))
}

private func isExited(_ status: Int32) -> Bool {
    return (status & 0x7f) == 0
}

private func exitCode(_ status: Int32) -> Int32 {
    return (status >> 8) & 0xff
}

private func isSignaled(_ status: Int32) -> Bool {
    let masked = status & 0x7f
    return masked != 0 && masked != 0x7f
}

private func termSignal(_ status: Int32) -> Int32 {
    return status & 0x7f
}

@main
class BenchAppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = BenchViewController()
        window?.makeKeyAndVisible()
        return true
    }
}

final class BenchViewController: UIViewController {
    private let benchExecutableName = "slh_bench"
    private let textView: UITextView = {
        let view = UITextView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.isEditable = false
        view.font = .monospacedSystemFont(ofSize: 14, weight: .regular)
        view.backgroundColor = UIColor.systemBackground
        return view
    }()

    private let runButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle("Run Benches", for: .normal)
        return button
    }()

    private let activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.hidesWhenStopped = true
        return indicator
    }()

    private var isRunning = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "slh_bench"

        runButton.addTarget(self, action: #selector(runButtonTapped), for: .touchUpInside)

        let controlsStack = UIStackView(arrangedSubviews: [runButton, activityIndicator])
        controlsStack.axis = .horizontal
        controlsStack.spacing = 8
        controlsStack.translatesAutoresizingMaskIntoConstraints = false
        controlsStack.alignment = .center

        view.addSubview(controlsStack)
        view.addSubview(textView)

        NSLayoutConstraint.activate([
            controlsStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            controlsStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            controlsStack.trailingAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            textView.topAnchor.constraint(equalTo: controlsStack.bottomAnchor, constant: 16),
            textView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            textView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            textView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16)
        ])

        runBenches()
    }

    @objc
    private func runButtonTapped() {
        runBenches()
    }

    private func runBenches() {
        guard !isRunning else { return }
        isRunning = true
        textView.text = "Running benches...\n"
        activityIndicator.startAnimating()
        runButton.isEnabled = false

        let binaryName = benchExecutableName

        DispatchQueue.global(qos: .userInitiated).async {
            let resultText: String

            if let binaryURL = Bundle.main.url(forResource: binaryName, withExtension: nil) {
                resultText = self.executeBenchmarks(at: binaryURL)
            } else {
                resultText = "Unable to locate \(binaryName) inside app bundle."
            }

            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.textView.text = resultText
                self.activityIndicator.stopAnimating()
                self.runButton.isEnabled = true
                self.isRunning = false
            }
        }
    }

    private func executeBenchmarks(at binaryURL: URL) -> String {
        guard let runnableURL = prepareExecutable(at: binaryURL) else {
            return "Failed to prepare executable copy in a writable directory."
        }

        var pipeFD: [Int32] = [0, 0]
        guard pipe(&pipeFD) == 0 else {
            return "pipe() failed: \(errnoMessage())"
        }

        var fileActions: posix_spawn_file_actions_t? = nil
        guard posix_spawn_file_actions_init(&fileActions) == 0 else {
            close(pipeFD[0])
            close(pipeFD[1])
            return "posix_spawn_file_actions_init failed"
        }
        defer { posix_spawn_file_actions_destroy(&fileActions) }

        posix_spawn_file_actions_adddup2(&fileActions, pipeFD[1], STDOUT_FILENO)
        posix_spawn_file_actions_adddup2(&fileActions, pipeFD[1], STDERR_FILENO)
        posix_spawn_file_actions_addclose(&fileActions, pipeFD[0])

        var pid: pid_t = 0
        let executablePath = runnableURL.path
        let arg0 = executablePath.withCString { ptr -> UnsafeMutablePointer<CChar>? in
            strdup(ptr)
        }
        guard let arg0 else {
            close(pipeFD[0])
            close(pipeFD[1])
            return "Unable to allocate argv memory."
        }

        var args: [UnsafeMutablePointer<CChar>?] = [arg0, nil]
        defer {
            args.forEach { ptr in
                if let ptr {
                    free(ptr)
                }
            }
        }

        let spawnResult = executablePath.withCString { cPath -> Int32 in
            args.withUnsafeMutableBufferPointer { buffer -> Int32 in
                guard let baseAddress = buffer.baseAddress else { return EINVAL }
                return posix_spawn(&pid, cPath, &fileActions, nil, baseAddress, environ)
            }
        }

        if spawnResult != 0 {
            close(pipeFD[0])
            close(pipeFD[1])
            return "posix_spawn failed: \(String(cString: strerror(spawnResult)))"
        }

        close(pipeFD[1])
        let handle = FileHandle(fileDescriptor: pipeFD[0], closeOnDealloc: true)
        var collectedData = Data()

        while true {
            let chunk = handle.readData(ofLength: 4096)
            if chunk.isEmpty {
                break
            }
            collectedData.append(chunk)
        }

        handle.closeFile()

        var status: Int32 = 0
        waitpid(pid, &status, 0)

        let output = String(data: collectedData, encoding: .utf8) ?? "(Unable to decode bench output)"
        let statusMessage: String
        if isExited(status) {
            statusMessage = "Process exited with code \(exitCode(status))."
        } else if isSignaled(status) {
            statusMessage = "Process terminated by signal \(termSignal(status))."
        } else {
            statusMessage = "Process finished with status \(status)."
        }

        if output.isEmpty {
            return "No output captured.\n\(statusMessage)"
        } else {
            return "\(output)\n\(statusMessage)"
        }
    }

    private func prepareExecutable(at originalURL: URL) -> URL? {
        let tempDir = FileManager.default.temporaryDirectory
        let destinationURL = tempDir.appendingPathComponent(originalURL.lastPathComponent)
        let fileManager = FileManager.default

        do {
            if fileManager.fileExists(atPath: destinationURL.path) {
                try fileManager.removeItem(at: destinationURL)
            }
            try fileManager.copyItem(at: originalURL, to: destinationURL)
            let permissions: NSNumber = 0o755
            try fileManager.setAttributes([.posixPermissions: permissions], ofItemAtPath: destinationURL.path)
            return destinationURL
        } catch {
            return nil
        }
    }
}
