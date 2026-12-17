import Foundation

extension Power {
    // The unprivileged cat exits on EOF, including when Awake crashes.
    func stopLid() {
        token?.fileHandleForWriting.closeFile()
        token = nil
    }

    func startLid() {
        guard ac, !pending, !lid else { return }
        error = ""
        let pipe = Pipe(), sentinel = Process()
        sentinel.executableURL = URL(fileURLWithPath:"/bin/cat")
        sentinel.standardInput = pipe
        sentinel.standardOutput = FileHandle.nullDevice
        do { try sentinel.run() } catch { self.error = error.localizedDescription; return }
        token = pipe
        pending = true
        let pid = sentinel.processIdentifier
        let script = """
        set -e
        live() { /bin/kill -0 \(pid) 2>/dev/null && /bin/kill -0 \(getpid()) 2>/dev/null && /usr/bin/pmset -g batt | /usr/bin/grep -q 'AC Power'; }
        live || exit 2
        /usr/bin/pmset -g | /usr/bin/grep -Eq 'SleepDisabled[[:space:]]+0' || exit 3
        trap '/usr/bin/pmset -a disablesleep 0' EXIT
        trap 'exit 1' HUP TERM INT
        /usr/bin/pmset -a disablesleep 1
        while live; do /bin/sleep 2; done
        """
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath:"/usr/bin/osascript")
        proc.arguments = ["-e","do shell script \"" + script.replacingOccurrences(of:"\n",with:"\\n") + "\" with administrator privileges"]
        proc.terminationHandler = { p in
            Task { @MainActor in
                self.lid = false
                self.pending = false
                self.stopLid()
                self.refresh()
                if p.terminationStatus != 0 { self.error = "Check closed-lid permission and macOS sleep settings." }
                if self.afterLid { self.afterLid = false; self.command("sleepnow") }
            }
        }
        do { try proc.run() } catch {
            pending = false; stopLid(); self.error = error.localizedDescription; return
        }
        Task {
            while pending && proc.isRunning && token != nil {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard pending, token != nil else { break }
                let enabled = await Task.detached {
                    let check = Process(), out = Pipe()
                    check.executableURL = URL(fileURLWithPath:"/usr/bin/pmset")
                    check.arguments = ["-g"]
                    check.standardOutput = out
                    do { try check.run() } catch { return false }
                    let data = out.fileHandleForReading.readDataToEndOfFile()
                    return String(decoding:data,as:UTF8.self).range(of:"SleepDisabled\\s+1",options:.regularExpression) != nil
                }.value
                if enabled && pending && token != nil { lid = true; pending = false; refresh() }
            }
        }
    }
}
