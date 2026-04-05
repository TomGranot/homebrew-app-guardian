class AppGuardian < Formula
  desc "macOS menu-bar app that auto-closes idle apps using Apple Intelligence"
  homepage "https://tomgranot.github.io/app-guardian"
  url "https://github.com/TomGranot/app-guardian/archive/refs/tags/v1.0.0.tar.gz"
  sha256 "569e77a785c88cbafdddca7f11fcddb30a73a9549e766d46d35f5ef6e8a4dcf3"
  license "MIT"
  version "1.0.0"

  depends_on "python@3.12"
  depends_on :macos

  def install
    # Create a virtualenv and install Python dependencies
    venv = libexec/"venv"
    system "python3", "-m", "venv", venv
    system "#{venv}/bin/pip", "install", "--quiet", "--upgrade", "pip"
    system "#{venv}/bin/pip", "install", "--quiet",
      "rumps>=0.4.0",
      "pyobjc-framework-Cocoa>=9.0",
      "openai>=1.0.0",
      "pillow>=10.0.0"

    # Install the app files
    libexec.install "app_guardian.py", "create_icon.py", "requirements.txt"
    libexec.install Dir["icons"]

    # Generate icons if not present
    system "#{venv}/bin/python3", "#{libexec}/create_icon.py"

    # Write the launcher script
    (bin/"app-guardian").write <<~SH
      #!/bin/bash
      exec "#{venv}/bin/python3" "#{libexec}/app_guardian.py" "$@"
    SH
    chmod 0755, bin/"app-guardian"

    # Write a LaunchAgent plist into prefix for install-agent convenience
    plist_content = <<~PLIST
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
        "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
        <key>Label</key>
        <string>com.appguardian.menubar</string>
        <key>ProgramArguments</key>
        <array>
          <string>#{opt_bin}/app-guardian</string>
        </array>
        <key>RunAtLoad</key>
        <true/>
        <key>KeepAlive</key>
        <true/>
        <key>StandardOutPath</key>
        <string>#{var}/log/app-guardian.log</string>
        <key>StandardErrorPath</key>
        <string>#{var}/log/app-guardian-error.log</string>
      </dict>
      </plist>
    PLIST
    (prefix/"com.appguardian.menubar.plist").write plist_content
  end

  service do
    run [opt_bin/"app-guardian"]
    keep_alive true
    log_path var/"log/app-guardian.log"
    error_log_path var/"log/app-guardian-error.log"
  end

  def caveats
    <<~EOS
      App Guardian is a macOS menu-bar app. A ghost icon will appear in your
      menu bar when it is running.

      Start it now:
        brew services start app-guardian

      Or run once (foreground):
        app-guardian

      ─────────────────────────────────────────
      For Apple Intelligence features, install apfel:
        brew tap Arthur-Ficial/tap
        brew install apfel
        apfel --serve

      Requires macOS 26 (Tahoe) + Apple Silicon.
      If apfel is unavailable, disable "Use Apple Intelligence" in the menu.
      ─────────────────────────────────────────

      Settings:  ~/.config/app-guardian/config.json
      Log:       ~/.config/app-guardian/guardian.log
      History:   ~/.config/app-guardian/history.json
    EOS
  end

  test do
    assert_predicate bin/"app-guardian", :exist?
    assert_predicate bin/"app-guardian", :executable?
  end
end
